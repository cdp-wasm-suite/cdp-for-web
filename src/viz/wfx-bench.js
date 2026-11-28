// Zoom/pan benchmark for the full-screen waveform editor.
//
// Loaded only when the URL carries ?wfxbench=1, so it costs nothing in normal
// use. It exists because "the editor feels slow on a high-DPI screen" is not a
// number, and the GPU renderer's whole justification is that it makes the
// per-frame cost independent of dpr — which is a claim you can either measure or
// argue about.
//
// It opens the editor on synthesised audio (deterministic, and long enough to
// produce the tens of thousands of STFT frames a real file does — a two-second
// demo WAV would flatter every renderer), then scripts a fixed sequence of zoom
// and pan steps, one per animation frame, and records how long each frame took.
//
// The headline metric is the FRAME INTERVAL, not the time spent inside paint():
// GPU work is asynchronous, so a paint() that returns in 0.1 ms can still be
// waiting on a compositor that hasn't finished the previous frame. Where the
// browser offers it, long-animation-frame entries give the honest main-thread
// blocking figure alongside.
//
//   http://localhost:8000/?wfxbench=1               interactive, prints a table
//   http://localhost:8000/?wfxbench=1&wfxgpu=0      the CPU renderer, for A/B
//   http://localhost:8000/?wfxbench=1&wfxbenchsecs=60&wfxbenchch=1
//
// scripts/bench-waveform.mjs drives this headlessly across dpr 1/2/3.

import { encodeWav } from 'cdp-wasm/wav';
import { openWaveformEditor } from './waveform-editor.js';
import { zoomAt, panByPixels, fit } from '../ui/viewport.js';
import { createPlayer } from '../dsp/player.js';
import { buildSpectrogram, renderSpectrogramLane } from './spectrogram.js';
import { buildPyramid, peaksForViewport } from './peaks.js';

const q = (k, dflt) => {
  const v = new URLSearchParams(location.search).get(k);
  return v == null ? dflt : v;
};

// Broadband, transient-rich and non-repeating, so neither renderer can benefit
// from a lucky viewport: a log sweep, a fixed partial stack, clicks on a prime
// interval and a noise bed.
export function synthesise(seconds, channels, sampleRate) {
  const n = Math.round(seconds * sampleRate);
  const out = [];
  let seed = 0x9e3779b9;
  const rnd = () => (((seed = (seed * 1664525 + 1013904223) >>> 0) / 4294967296) * 2 - 1);
  for (let c = 0; c < channels; c++) {
    const ch = new Float32Array(n);
    const f0 = 40 * (c + 1), f1 = sampleRate * 0.45;
    let phase = 0;
    for (let i = 0; i < n; i++) {
      const t = i / n;
      const f = f0 * Math.pow(f1 / f0, t);
      phase += (2 * Math.PI * f) / sampleRate;
      let v = 0.35 * Math.sin(phase);
      v += 0.12 * Math.sin(phase * 3) + 0.06 * Math.sin(phase * 5);
      v += 0.05 * rnd();
      if (i % 7919 === 0) v += 0.9;                     // clicks, on a prime stride
      ch[i] = Math.max(-1, Math.min(1, v));
    }
    out.push(ch);
  }
  return { channelData: out, sampleRate, length: n, numChannels: channels };
}

// One phase = a scripted camera move, one step per animation frame.
function phases(length, cssW, steps) {
  return [
    { name: 'zoom-in', steps, apply: (vp) => zoomAt(vp, vp.startSample + (vp.endSample - vp.startSample) * 0.35, 1.06, length) },
    { name: 'zoom-out', steps, apply: (vp) => zoomAt(vp, vp.startSample + (vp.endSample - vp.startSample) * 0.35, 1 / 1.06, length) },
    { name: 'pan-mid', steps, reset: (vp) => zoomToSpan(vp, length, Math.round(length / 40)), apply: (vp) => panByPixels(vp, 9, cssW, length) },
    { name: 'pan-deep', steps, reset: (vp) => zoomToSpan(vp, length, Math.max(64, Math.round(length / 4000))), apply: (vp) => panByPixels(vp, 5, cssW, length) },
    // Alternating in/out defeats any accidental frame-to-frame reuse.
    { name: 'thrash', steps, reset: (vp) => fit(vp, length), apply: (vp, i) => zoomAt(vp, length * 0.5, i % 2 ? 1 / 1.35 : 1.35, length) },
  ];
  function zoomToSpan(vp, total, span) {
    const start = Math.max(0, Math.round(total / 2 - span / 2));
    return { startSample: start, endSample: start + span, sampleRate: vp.sampleRate, totalSamples: total };
  }
}

const pct = (sorted, p) => sorted.length ? sorted[Math.min(sorted.length - 1, Math.floor(sorted.length * p))] : 0;
const round2 = (v) => Math.round(v * 100) / 100;

function summarise(samples) {
  const s = [...samples].sort((a, b) => a - b);
  return {
    frames: s.length,
    median: round2(pct(s, 0.5)),
    p95: round2(pct(s, 0.95)),
    max: round2(s[s.length - 1] || 0),
    over16: s.filter((v) => v > 16.7).length,
    over33: s.filter((v) => v > 33.4).length,
  };
}

// Time from "the view changed" to "those pixels are on screen".
//
// This is the number that matches the complaint. Frame INTERVAL does not: the
// Canvas2D renderer runs in a worker, so the main thread never stalls during a
// zoom — it keeps hitting 60 fps while displaying an older frame stretched to
// fit, and the picture crawls along behind the gesture. So jump the viewport,
// then wait until the canvas actually depicts it.
function runLatency(editor, length, steps) {
  return new Promise((done) => {
    const B = editor.__bench;
    const samples = [];
    let i = 0;
    const next = () => {
      if (i >= steps) return done(summarise(samples));
      // A fresh span each time, spiralling from the whole file down to ~1 ms, so
      // no step can be answered by the frame the previous one produced.
      const frac = Math.pow(0.72, i % 24);
      const span = Math.max(64, Math.round(length * frac));
      const start = Math.round((length - span) * (0.5 + 0.3 * Math.sin(i)));
      const want = { startSample: Math.max(0, start), endSample: Math.max(0, start) + span };
      const t0 = performance.now();
      B.setViewport({ ...want, totalSamples: length });
      i++;
      const poll = () => {
        const shown = B.shownViewport();
        const hit = shown
          && Math.abs(shown.startSample - want.startSample) < 1
          && Math.abs(shown.endSample - want.endSample) < 1;
        if (hit || performance.now() - t0 > 8000) {
          samples.push(performance.now() - t0);
          next();
        } else requestAnimationFrame(poll);
      };
      requestAnimationFrame(poll);
    };
    next();
  });
}

// Run one phase, applying a step per rAF and timing the gaps between them.
function runPhase(editor, phase, cssW) {
  return new Promise((done) => {
    if (phase.reset) editor.__bench.setViewport(phase.reset(editor.__bench.getViewport()));
    const gaps = [];
    let i = 0, last = 0;
    // Two warm-up frames: the first paint after a mode or viewport jump does
    // one-off work (texture allocation, a shader's first use) that would
    // otherwise land in the median of a short run.
    let warm = 2;
    const step = (t) => {
      if (warm > 0) { warm--; last = t; requestAnimationFrame(step); return; }
      if (last) gaps.push(t - last);
      last = t;
      if (i >= phase.steps) return done(summarise(gaps));
      editor.__bench.setViewport(phase.apply(editor.__bench.getViewport(), i, cssW));
      i++;
      requestAnimationFrame(step);
    };
    requestAnimationFrame(step);
  });
}

// The per-frame CPU work each renderer does, timed directly.
//
// This is the one figure that transfers between machines. Everything else here
// depends on the rasteriser: on a box with no GPU the WebGL2 path runs its
// fragment shader on the CPU through SwiftShader and can be no faster than the
// JavaScript it replaced, which makes a headless GPU-vs-CPU frame-time
// comparison meaningless. What does not depend on the rasteriser is how much
// work lands in a script per frame — the old path's per-device-pixel
// spectrogram loop versus the new path's per-CSS-column peak scan — and that is
// the quantity the change removes.
function measureCpuWork(audio, deviceW, deviceH, reps = 5) {
  const nyquist = audio.sampleRate / 2;
  const vp = {
    startSample: Math.round(audio.length * 0.2),
    endSample: Math.round(audio.length * 0.5),
    sampleRate: audio.sampleRate, totalSamples: audio.length,
  };
  const time = (fn) => {
    fn();                                            // warm up
    const t = [];
    for (let i = 0; i < reps; i++) { const t0 = performance.now(); fn(); t.push(performance.now() - t0); }
    return summarise(t);
  };

  // Old path, per spectrogram frame: an RGBA buffer the size of the drawing
  // buffer, then one pass over every device pixel.
  const spec = buildSpectrogram(audio.channelData[0]);
  const img = new ImageData(deviceW, deviceH);
  const laneH = Math.round(deviceH / audio.numChannels);
  const spectrogramFrame = time(() => {
    new Uint32Array(img.data.buffer).fill(0xffffffff);
    for (let c = 0; c < audio.numChannels; c++) {
      renderSpectrogramLane(img.data, deviceW, c * laneH, (c + 1) * laneH, spec, vp, nyquist, 'log');
    }
  });

  // New path, per frame of either mode: a peak scan over CSS columns, uploaded
  // as a few tens of kilobytes. The pixels are the GPU's problem.
  const pyr = buildPyramid(audio.channelData[0]);
  const cssW = Math.round(deviceW / (devicePixelRatio || 1));
  const peakScan = time(() => {
    for (let c = 0; c < audio.numChannels; c++) peaksForViewport(audio.channelData[0], pyr, vp, cssW);
  });

  return { deviceW, deviceH, cssW, spectrogramFrame, peakScan };
}

// Main-thread blocking, where the browser reports it. This is the metric that
// survives being run on a software rasteriser: it measures the work the CPU had
// to do, which is exactly what moving the pixel loop to the GPU removes.
function observeLoaf() {
  const entries = [];
  let obs = null;
  try {
    obs = new PerformanceObserver((list) => { for (const e of list.getEntries()) entries.push(e.blockingDuration ?? 0); });
    obs.observe({ type: 'long-animation-frame', buffered: false });
  } catch { return { stop: () => null }; }
  return { stop: () => { obs.disconnect(); return entries.length ? summarise(entries) : null; } };
}

export async function runBench() {
  const seconds = +q('wfxbenchsecs', 90);
  const channels = +q('wfxbenchch', 2);
  const sampleRate = +q('wfxbenchsr', 48000);
  const modes = String(q('wfxbenchmodes', 'waveform,spectrogram')).split(',');
  // Frames per phase. The default is deliberately modest: the CPU path at dpr 3
  // spends the better part of a second on each spectrogram frame, so a long run
  // measures patience rather than anything new.
  const steps = +q('wfxbenchsteps', 40);

  const audio = synthesise(seconds, channels, sampleRate);
  const wav = encodeWav({ sampleRate: audio.sampleRate, channelData: audio.channelData });
  const audioCtx = new (window.AudioContext || window.webkitAudioContext)();
  const editor = openWaveformEditor({
    wav, audioCtx, name: 'wfxbench', player: createPlayer(audioCtx),
  });

  // Let the editor lay out, spawn its worker and receive the peak pyramid.
  await new Promise((ok) => setTimeout(ok, 400));
  const cssW = editor.__bench.cssW();
  const results = [];

  for (const mode of modes) {
    editor.__bench.setRenderMode(mode);
    // The STFT is a multi-second scan on a long file, and it is one-off work in
    // both renderers — waiting it out keeps it out of the frame timings.
    const deadline = performance.now() + 120_000;
    while (!editor.__bench.ready(mode) && performance.now() < deadline) {
      await new Promise((ok) => setTimeout(ok, 100));
    }
    {
      const loaf = observeLoaf();
      const lat = await runLatency(editor, audio.length, steps);
      results.push({ mode, phase: 'latency', backend: editor.__bench.backend(), ...lat, blocking: loaf.stop() });
    }
    for (const phase of phases(audio.length, cssW, steps)) {
      const loaf = observeLoaf();
      const frame = await runPhase(editor, phase, cssW);
      results.push({ mode, phase: phase.name, backend: editor.__bench.backend(), ...frame, blocking: loaf.stop() });
    }
  }

  const canvas = document.querySelector('canvas.wfx-wave');
  const report = {
    config: { seconds, channels, sampleRate, cssW, dpr: devicePixelRatio },
    backend: editor.__bench.backend(),
    renderer: editor.__bench.renderer(),
    ua: navigator.userAgent,
    cpuWork: canvas ? measureCpuWork(audio, canvas.width, canvas.height) : null,
    results,
  };
  window.__wfxBench = report;
  try { console.table(results); } catch {}
  console.log('[wfxbench]' + JSON.stringify(report));
  return report;
}

// Auto-run unless the driver wants to start it itself (?wfxbench=manual).
// This module is dynamically imported, so `load` has usually already fired by
// the time it evaluates — waiting for it would mean waiting forever.
if (q('wfxbench') !== 'manual') {
  const go = () => runBench().catch((e) => {
    window.__wfxBenchError = String((e && e.stack) || e);
    console.error(e);
  });
  if (document.readyState === 'complete') go();
  else addEventListener('load', go, { once: true });
}
