// WebGL2 backend for the full-screen waveform / spectrum editor.
//
// Why this exists: the CPU renderer computes one device pixel at a time in
// JavaScript, so its cost scales with dpr² — on a 4K panel at dpr 2 a single
// spectrogram frame is ~15M iterations plus a ~59 MB buffer fill, which is why
// zooming crawls on high-DPI screens. Everything such a frame needs (the min/max
// peak pyramid, the STFT magnitudes) is viewport-independent and already cached;
// only *which slice is shown* changes. So the data is uploaded once as textures
// and a zoom/pan frame becomes a few uniforms plus a fullscreen triangle.
//
// The canvas is deliberately NEVER added to the DOM. waveform-editor.js draws it
// onto its existing 2D canvas with drawImage — a GPU-side copy — which preserves
// that file's single-visible-canvas arrangement (see the note at its head about
// stacked canvases painting blank during bring-up) and leaves the HUD, ruler and
// 3D waterfall paths exactly as they were.
//
// Nothing here re-derives geometry the CPU renderer already knows how to compute:
// per-column peaks come from peaks.js and the frequency-axis row table from
// spectrogram.js, both shared verbatim with the fallback path.

import { peaksInto, sincInto } from '../peaks.js';
import { rowBinTable } from '../spectrogram.js';
import { samplesPerPixel } from '../../ui/viewport.js';
import { VERT, WAVE_FRAG, SPEC_FRAG } from './shaders.js';

// Frames per array-texture layer, before clamping to the GPU's texture limit
// (see `chunk` below). A power of two so the shader's divide is a shift; 4096
// keeps the layer count inside MAX_ARRAY_TEXTURE_LAYERS (≥256, so ≥1M frames)
// for any file the editor will open.
const CHUNK_MAX_SHIFT = 12;

// Matches SAMPLE_MODE_SPP in waveform-worker.js: below this many samples per
// pixel, draw the band-limited reconstruction rather than min/max bars.
const SAMPLE_MODE_SPP = 1;

// Software rasterisers would run this fragment shader over every device pixel on
// the CPU anyway — slower than the ImageData path it replaces, with none of the
// worker's off-main-thread benefit. Better to decline and keep the old renderer.
const SOFTWARE_RENDERER = /swiftshader|llvmpipe|softpipe|software|basic render/i;

// 8×8 Bayer thresholds, identical to BAYER8 in spectrogram.js.
const BAYER = (() => {
  const m = [
    [0, 32, 8, 40, 2, 34, 10, 42], [48, 16, 56, 24, 50, 18, 58, 26],
    [12, 44, 4, 36, 14, 46, 6, 38], [60, 28, 52, 20, 62, 30, 54, 22],
    [3, 35, 11, 43, 1, 33, 9, 41], [51, 19, 59, 27, 49, 17, 57, 25],
    [15, 47, 7, 39, 13, 45, 5, 37], [63, 31, 55, 23, 61, 29, 53, 21],
  ];
  const f = new Float32Array(64);
  for (let y = 0; y < 8; y++) for (let x = 0; x < 8; x++) f[y * 8 + x] = (m[y][x] + 0.5) / 64;
  return f;
})();

function hexToVec3(h) {
  h = (h || '').trim().replace('#', '');
  if (h.length === 3) h = h[0] + h[0] + h[1] + h[1] + h[2] + h[2];
  const n = parseInt(h, 16);
  if (Number.isNaN(n)) return new Float32Array([0, 0, 0]);
  return new Float32Array([((n >> 16) & 255) / 255, ((n >> 8) & 255) / 255, (n & 255) / 255]);
}

function compile(gl, type, src) {
  const sh = gl.createShader(type);
  gl.shaderSource(sh, src);
  gl.compileShader(sh);
  if (!gl.getShaderParameter(sh, gl.COMPILE_STATUS)) {
    const log = gl.getShaderInfoLog(sh);
    gl.deleteShader(sh);
    throw new Error(`shader compile failed: ${log}`);
  }
  return sh;
}

// Link a program and collect every active uniform location up front, so draw()
// never touches the synchronous getUniformLocation path.
function program(gl, fragSrc) {
  const vs = compile(gl, gl.VERTEX_SHADER, VERT);
  const fs = compile(gl, gl.FRAGMENT_SHADER, fragSrc);
  const p = gl.createProgram();
  gl.attachShader(p, vs); gl.attachShader(p, fs);
  gl.linkProgram(p);
  gl.deleteShader(vs); gl.deleteShader(fs);
  if (!gl.getProgramParameter(p, gl.LINK_STATUS)) {
    const log = gl.getProgramInfoLog(p);
    gl.deleteProgram(p);
    throw new Error(`program link failed: ${log}`);
  }
  const u = {};
  const n = gl.getProgramParameter(p, gl.ACTIVE_UNIFORMS);
  for (let i = 0; i < n; i++) {
    const name = gl.getActiveUniform(p, i).name.replace(/\[0\]$/, '');
    u[name] = gl.getUniformLocation(p, name);
  }
  return { p, u };
}

function rendererName(gl) {
  try {
    const ext = gl.getExtension('WEBGL_debug_renderer_info');
    if (ext) return String(gl.getParameter(ext.UNMASKED_RENDERER_WEBGL) || '');
  } catch {}
  return String(gl.getParameter(gl.RENDERER) || '');
}

export function createWebGL2Renderer({ ink = '#000', paper = '#fff', allowSoftware = false } = {}) {
  const canvas = document.createElement('canvas');
  const attrs = {
    alpha: false,
    antialias: false,
    depth: false,
    stencil: false,
    premultipliedAlpha: false,
    // The editor blits this canvas with drawImage in the same task as the draw;
    // preserving the buffer takes the compositor's timing out of the equation.
    preserveDrawingBuffer: true,
    powerPreference: 'high-performance',
    failIfMajorPerformanceCaveat: true,
  };
  let gl = canvas.getContext('webgl2', attrs);
  if (!gl) gl = canvas.getContext('webgl2', { ...attrs, failIfMajorPerformanceCaveat: false });
  if (!gl) return null;

  const renderer = rendererName(gl);
  if (!allowSoftware && SOFTWARE_RENDERER.test(renderer)) return null;

  let wave, spec;
  try {
    wave = program(gl, WAVE_FRAG);
    spec = program(gl, SPEC_FRAG);
  } catch (e) {
    console.warn('[wfx] WebGL2 unavailable:', e.message);
    return null;
  }

  const maxTex = gl.getParameter(gl.MAX_TEXTURE_SIZE);
  const maxLayers = gl.getParameter(gl.MAX_ARRAY_TEXTURE_LAYERS);
  const vao = gl.createVertexArray();   // empty: the quad comes from gl_VertexID

  // A layer of the STFT array texture is `chunk` frames tall, and its height is
  // bound by MAX_TEXTURE_SIZE like any other texture dimension. WebGL2 only
  // guarantees 2048, so a fixed 4096 would fail allocation outright on a
  // conformant low-end implementation. Clamp to the largest power of two the
  // GPU will take; the shader reads both the size and its log2 as uniforms, so
  // nothing else has to know.
  let chunkShift = CHUNK_MAX_SHIFT;
  while (chunkShift > 0 && (1 << chunkShift) > maxTex) chunkShift--;
  const chunk = 1 << chunkShift;

  // ---- state ---------------------------------------------------------------
  let W = 1, H = 1, dpr = 1, cssW = 1;
  let inkV = hexToVec3(ink), paperV = hexToVec3(paper);
  let numChannels = 1, sampleRate = 44100;
  let samples = [];        // Float32Array per channel (borrowed from the AudioBuffer)
  let pyramids = [];       // peak pyramid per channel
  let mode = 'waveform', freqScale = 'linear', dynRange = 80;
  let lost = false, oversized = false;

  let peakTex = null, peakW = 0, peakCh = 0, peakData = null;
  let colMin = null, colMax = null, colRecon = null;   // reused per-frame scratch

  let specTexs = [];       // one 2D-array texture per channel
  let specMeta = null;     // { nFrames, nBins, hop }
  let specLanes = [];      // per channel: { maxDb, quantFloor, quantSpan }
  let rowTex = null, rowKey = '';

  canvas.addEventListener('webglcontextlost', (e) => {
    e.preventDefault();    // stop the browser retrying a context we will not restore
    lost = true;
    console.warn('[wfx] WebGL2 context lost — reverting to the CPU renderer');
  });

  // ---- waveform ------------------------------------------------------------
  function ensurePeakTex() {
    if (peakTex && peakW === cssW && peakCh === numChannels) return;
    if (peakTex) gl.deleteTexture(peakTex);
    peakTex = gl.createTexture();
    gl.bindTexture(gl.TEXTURE_2D, peakTex);
    gl.texStorage2D(gl.TEXTURE_2D, 1, gl.RG32F, cssW, numChannels);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.NEAREST);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.NEAREST);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
    peakW = cssW; peakCh = numChannels;
    peakData = new Float32Array(cssW * numChannels * 2);
    colMin = new Float32Array(cssW); colMax = new Float32Array(cssW); colRecon = new Float32Array(cssW);
  }

  // Per-column min/max for the current viewport, from the same pyramid (or the
  // same sinc reconstruction) the CPU renderer uses, on the same CSS-pixel column
  // grid — see the note on WAVE_FRAG for why the grid stays at CSS resolution.
  // A few thousand columns against the pyramid is a fraction of a millisecond;
  // what used to cost real time was drawing them, which is now one triangle.
  function uploadPeaks(vp) {
    ensurePeakTex();
    const spp = samplesPerPixel(vp, cssW);
    for (let c = 0; c < numChannels; c++) {
      const ch = samples[c];
      const base = c * cssW * 2;
      if (!ch) { peakData.fill(0, base, base + cssW * 2); continue; }
      if (spp > SAMPLE_MODE_SPP) {
        peaksInto(ch, pyramids[c], vp, cssW, colMin, colMax);
        for (let x = 0; x < cssW; x++) { peakData[base + x * 2] = colMin[x]; peakData[base + x * 2 + 1] = colMax[x]; }
      } else {
        // Zoomed in past a sample per pixel: span each column between its own
        // reconstructed value and the previous one, which rasterises to the same
        // shape the 2D path stroked between neighbouring columns.
        sincInto(ch, vp, cssW, colRecon);
        let prev = colRecon[0];
        for (let x = 0; x < cssW; x++) {
          const cur = colRecon[x];
          peakData[base + x * 2] = Math.min(cur, prev);
          peakData[base + x * 2 + 1] = Math.max(cur, prev);
          prev = cur;
        }
      }
    }
    gl.bindTexture(gl.TEXTURE_2D, peakTex);
    gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, 0, cssW, numChannels, gl.RG, gl.FLOAT, peakData);
  }

  function drawWave(vp) {
    uploadPeaks(vp);
    gl.useProgram(wave.p);
    gl.uniform2f(wave.u.uSize, W, H);
    gl.uniform1f(wave.u.uDpr, dpr);
    gl.uniform1i(wave.u.uCols, cssW);
    gl.uniform1i(wave.u.uNumCh, numChannels);
    gl.uniform3fv(wave.u.uInk, inkV);
    gl.uniform3fv(wave.u.uPaper, paperV);
    gl.activeTexture(gl.TEXTURE0);
    gl.bindTexture(gl.TEXTURE_2D, peakTex);
    gl.uniform1i(wave.u.uPeaks, 0);
    gl.drawArrays(gl.TRIANGLES, 0, 3);
  }

  // ---- spectrogram ---------------------------------------------------------
  const laneTop = (c) => Math.round((c * H) / numChannels);

  // One (lo, hi) bin span per lane row per channel, straight from the JS the CPU
  // renderer uses. Rebuilt only when something it depends on moves — not per
  // frame, and never per pixel.
  function ensureRowTable() {
    if (!specMeta) return false;
    const key = `${H}/${numChannels}/${freqScale}/${sampleRate}/${specMeta.nBins}`;
    if (rowTex && rowKey === key) return true;
    if (rowTex) gl.deleteTexture(rowTex);
    const nyquist = sampleRate / 2;
    const binHz = nyquist / specMeta.nBins;
    let maxLaneH = 1;
    for (let c = 0; c < numChannels; c++) maxLaneH = Math.max(maxLaneH, laneTop(c + 1) - laneTop(c));
    const data = new Int32Array(maxLaneH * numChannels * 2);
    for (let c = 0; c < numChannels; c++) {
      const laneH = Math.max(1, laneTop(c + 1) - laneTop(c));
      const { loB, hiB } = rowBinTable(freqScale, laneH, nyquist, binHz, specMeta.nBins);
      const base = c * maxLaneH * 2;
      for (let r = 0; r < laneH; r++) { data[base + r * 2] = loB[r]; data[base + r * 2 + 1] = hiB[r]; }
    }
    rowTex = gl.createTexture();
    gl.bindTexture(gl.TEXTURE_2D, rowTex);
    gl.texStorage2D(gl.TEXTURE_2D, 1, gl.RG32I, maxLaneH, numChannels);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.NEAREST);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.NEAREST);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
    gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, 0, maxLaneH, numChannels, gl.RG_INTEGER, gl.INT, data);
    rowKey = key;
    return true;
  }

  function drawSpec(vp) {
    if (!ensureRowTable()) return;
    const m = specMeta;
    gl.useProgram(spec.p);
    gl.uniform2f(spec.u.uSize, W, H);
    gl.uniform3fv(spec.u.uInk, inkV);
    gl.uniform3fv(spec.u.uPaper, paperV);
    gl.uniform1i(spec.u.uNFrames, m.nFrames);
    gl.uniform1i(spec.u.uChunk, chunk);
    gl.uniform1i(spec.u.uChunkShift, chunkShift);
    // Frame space, not sample space: a long file's sample indices run past the
    // 24-bit range a float32 uniform holds exactly, and the resulting drift would
    // show up as columns sliding under the cursor while zooming.
    gl.uniform1f(spec.u.uVpStartF, vp.startSample / m.hop);
    gl.uniform1f(spec.u.uVpSpanF, (vp.endSample - vp.startSample) / m.hop);
    gl.uniform1f(spec.u.uDynRange, dynRange);
    gl.uniform1fv(spec.u.uBayer, BAYER);
    gl.activeTexture(gl.TEXTURE1);
    gl.bindTexture(gl.TEXTURE_2D, rowTex);
    gl.uniform1i(spec.u.uRowBins, 1);

    // One draw per lane, scissored to that lane's device rows, so the shader
    // needs no lane search and each channel binds its own STFT texture and its
    // own peak level.
    gl.enable(gl.SCISSOR_TEST);
    for (let c = 0; c < numChannels; c++) {
      const dTop = laneTop(c), dBot = laneTop(c + 1);
      const lane = specLanes[c];
      gl.activeTexture(gl.TEXTURE0);
      gl.bindTexture(gl.TEXTURE_2D_ARRAY, specTexs[c]);
      gl.uniform1i(spec.u.uMags, 0);
      gl.uniform1i(spec.u.uTop, dTop);
      gl.uniform1i(spec.u.uLane, c);
      gl.uniform1f(spec.u.uQuantFloor, lane.quantFloor);
      gl.uniform1f(spec.u.uQuantSpan, lane.quantSpan);
      gl.uniform1f(spec.u.uMaxDb, lane.maxDb);
      gl.scissor(0, H - dBot, W, dBot - dTop);   // scissor y counts up from the bottom
      gl.drawArrays(gl.TRIANGLES, 0, 3);
    }
    gl.disable(gl.SCISSOR_TEST);
    // Lane separators: a solid 1-device-px ink rule above lanes 1+, matching the
    // fillRects drawSpectrogram() lays over its ImageData.
    for (let c = 1; c < numChannels; c++) {
      gl.scissor(0, H - laneTop(c) - 1, W, 1);
      gl.enable(gl.SCISSOR_TEST);
      gl.clearColor(inkV[0], inkV[1], inkV[2], 1);
      gl.clear(gl.COLOR_BUFFER_BIT);
      gl.disable(gl.SCISSOR_TEST);
    }
  }

  const api = {
    kind: 'webgl2',
    canvas,
    renderer,
    get lost() { return lost; },

    resize(nextCssW, cssH, ratio) {
      dpr = ratio || 1;
      const w = Math.max(1, Math.round(nextCssW * dpr));
      const h = Math.max(1, Math.round(cssH * dpr));
      oversized = w > maxTex || h > maxTex;
      if (oversized) return false;
      cssW = Math.max(1, Math.round(nextCssW));
      if (w === W && h === H) return true;
      W = w; H = h;
      canvas.width = W; canvas.height = H;
      gl.viewport(0, 0, W, H);
      return true;
    },

    setTheme(nextInk, nextPaper) {
      if (nextInk) inkV = hexToVec3(nextInk);
      if (nextPaper) paperV = hexToVec3(nextPaper);
    },

    setChannels(info) {
      numChannels = info.numChannels;
      sampleRate = info.sampleRate;
      samples = info.samples || [];
      pyramids = info.pyramids || [];
      rowKey = '';   // lane heights depend on the channel count
    },

    // Until the pyramid arrives the waveform would draw as a flat line, so the
    // editor keeps showing the worker's frames.
    get hasAudio() { return pyramids.length === numChannels && samples.length === numChannels; },
    get hasSpectrogram() { return !!specMeta && specTexs.length === numChannels; },

    // `lanes` is one { quant: Uint16Array } per channel — half-float magnitudes
    // normalised into [0,1] across `quantSpan` dB below `maxDb`, from
    // quantiseSpectrogram(). Returns false if the GPU cannot hold it, in which
    // case the editor keeps the CPU path for spectrogram mode only.
    setSpectrogram(meta, lanes) {
      api.clearSpectrogram();
      const layers = Math.ceil(meta.nFrames / chunk);
      if (meta.nBins > maxTex || layers > maxLayers) {
        console.warn('[wfx] STFT too large for this GPU — spectrogram stays on the CPU path');
        return false;
      }
      try {
        gl.pixelStorei(gl.UNPACK_ALIGNMENT, 1);
        while (gl.getError() !== gl.NO_ERROR);   // start from a clean slate
        for (let c = 0; c < lanes.length; c++) {
          const tex = gl.createTexture();
          gl.bindTexture(gl.TEXTURE_2D_ARRAY, tex);
          gl.texStorage3D(gl.TEXTURE_2D_ARRAY, 1, gl.R16F, meta.nBins, chunk, layers);
          gl.texParameteri(gl.TEXTURE_2D_ARRAY, gl.TEXTURE_MIN_FILTER, gl.NEAREST);
          gl.texParameteri(gl.TEXTURE_2D_ARRAY, gl.TEXTURE_MAG_FILTER, gl.NEAREST);
          gl.texParameteri(gl.TEXTURE_2D_ARRAY, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE);
          gl.texParameteri(gl.TEXTURE_2D_ARRAY, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
          specTexs.push(tex);
          const q = lanes[c].quant;
          for (let l = 0; l < layers; l++) {
            const rows = Math.min(chunk, meta.nFrames - l * chunk);
            const off = l * chunk * meta.nBins;
            gl.texSubImage3D(
              gl.TEXTURE_2D_ARRAY, 0, 0, 0, l, meta.nBins, rows, 1,
              gl.RED, gl.HALF_FLOAT, q.subarray(off, off + rows * meta.nBins),
            );
          }
        }
        // ANY error means these textures do not hold what the shader will read.
        // Accepting anything but NO_ERROR here is worse than declining: the
        // editor would suspend the CPU renderer and show a blank spectrogram.
        const err = gl.getError();
        if (err !== gl.NO_ERROR) throw new Error(`gl error 0x${err.toString(16)}`);
        specMeta = meta;
        specLanes = lanes.map((l) => ({ maxDb: l.maxDb, quantFloor: l.quantFloor, quantSpan: l.quantSpan }));
        rowKey = '';
        return true;
      } catch (e) {
        console.warn('[wfx] STFT upload failed — spectrogram stays on the CPU path:', e.message);
        api.clearSpectrogram();
        return false;
      }
    },

    clearSpectrogram() {
      for (const t of specTexs) gl.deleteTexture(t);
      specTexs = [];
      specMeta = null;
      specLanes = [];
      if (rowTex) { gl.deleteTexture(rowTex); rowTex = null; }
      rowKey = '';
    },

    setMode(m) { mode = m; },
    setFreqScale(s) { freqScale = s; rowKey = ''; },
    setDynRange(db) { dynRange = db; },

    // Whether this backend can render the current mode right now. The editor asks
    // per frame and falls back to the worker's ImageBitmap when the answer is no,
    // so there is no second copy of this state to keep in sync.
    canDraw() {
      if (lost || oversized || !api.hasAudio) return false;
      if (mode === 'waterfall') return false;          // stays on the CPU vector path
      if (mode === 'spectrogram') return api.hasSpectrogram;
      return true;
    },

    draw(vp) {
      if (!api.canDraw()) return false;
      gl.bindVertexArray(vao);
      gl.disable(gl.BLEND);
      gl.disable(gl.DEPTH_TEST);
      if (mode === 'spectrogram') drawSpec(vp); else drawWave(vp);
      gl.bindVertexArray(null);
      return true;
    },

    dispose() {
      api.clearSpectrogram();
      if (peakTex) gl.deleteTexture(peakTex);
      peakTex = null; peakData = null; colMin = colMax = colRecon = null;
      gl.deleteProgram(wave.p);
      gl.deleteProgram(spec.p);
      gl.deleteVertexArray(vao);
      samples = []; pyramids = [];
      // Hand the VRAM back now rather than waiting for the context to be collected.
      const ext = gl.getExtension('WEBGL_lose_context');
      if (ext) ext.loseContext();
    },
  };
  return api;
}
