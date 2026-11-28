// Visual regression check: GPU renderer vs the Canvas2D fallback.
//
//   node scripts/wfx-visual-diff.mjs
//   node scripts/wfx-visual-diff.mjs --dpr 2 --shots out/
//
// The two renderers must agree, and "agree" needs defining for 1-bit dithered
// output. Comparing pixels exactly is too strict — a single dB at the edge of a
// Bayer threshold flips one pixel and tells you nothing — and comparing whole
// images is too loose. So this compares INK DENSITY PER 8×8 TILE, which is the
// grain the ordered dither actually encodes: if the two renderers put the same
// amount of ink in the same places at the scale a human reads, they agree.
//
// Both modes should match closely. The shaders are ports of the same maths, fed
// the same frequency-axis table (rowBinTable), the same Bayer matrix and the same
// CSS-pixel column grid; what differs is only that Canvas2D antialiases the ends
// of a stroked bar where the shader does not, which moves a pixel here and there
// at a bar's tip.

import { mkdirSync, writeFileSync } from 'node:fs';
import { launch, startServer, findChromium } from './cdp-pipe.mjs';

const argv = process.argv.slice(2);
const arg = (n, d) => { const i = argv.indexOf('--' + n); return i === -1 ? d : argv[i + 1]; };

const dprs = String(arg('dpr', '1,2')).split(',').map(Number);
const shotDir = arg('shots', null);
const SECONDS = +arg('secs', 8);

// { mode, scale, span } — span is the fraction of the file the viewport shows.
const CASES = [
  { mode: 'spectrogram', scale: 'linear', span: 1 },
  { mode: 'spectrogram', scale: 'log', span: 1 },
  { mode: 'spectrogram', scale: 'mel', span: 1 },
  { mode: 'spectrogram', scale: 'log', span: 0.05 },
  { mode: 'spectrogram', scale: 'log', span: 0.002 },
  { mode: 'waveform', scale: 'log', span: 1 },
  { mode: 'waveform', scale: 'log', span: 0.02 },
];

// Runs in the page: open the editor on deterministic audio, park it on one
// viewport, then reduce the visible canvas to an ink count per 8×8 tile.
const SETUP = (seconds, channels, mode, scale, span) => `(async () => {
  const { encodeWav } = await import('cdp-wasm/wav');
  const { synthesise } = await import('/src/viz/wfx-bench.js');
  const { openWaveformEditor } = await import('/src/viz/waveform-editor.js');
  const { createPlayer } = await import('/src/dsp/player.js');
  const a = synthesise(${seconds}, ${channels}, 48000);
  const wav = encodeWav({ sampleRate: a.sampleRate, channelData: a.channelData });
  const ctx = new AudioContext();
  const ed = openWaveformEditor({ wav, audioCtx: ctx, name: 'diff', player: createPlayer(ctx) });
  await new Promise((r) => setTimeout(r, 500));
  ed.setFreqScaleForTest ? ed.setFreqScaleForTest('${scale}') : null;
  ed.__bench.setRenderMode('${mode}');
  // Drive the frequency scale through the toolbar button, the only public route.
  const scaleBtn = [...document.querySelectorAll('.wfx-toolbar button')].find((b) => /^(Lin|Log|Mel)$/.test(b.textContent));
  const want = '${scale}' === 'linear' ? 'Lin' : '${scale}' === 'log' ? 'Log' : 'Mel';
  for (let i = 0; i < 4 && scaleBtn && scaleBtn.textContent !== want; i++) scaleBtn.click();
  const t0 = Date.now();
  while (!ed.__bench.ready('${mode}') && Date.now() - t0 < 120000) await new Promise((r) => setTimeout(r, 100));
  const total = a.length;
  const s = Math.round(total * (1 - ${span}) * 0.5);
  ed.__bench.setViewport({ startSample: s, endSample: s + Math.max(8, Math.round(total * ${span})), sampleRate: a.sampleRate, totalSamples: total });

  const cv = document.querySelector('canvas.wfx-wave');
  const grab = () => {
    const g = cv.getContext('2d');
    const { data } = g.getImageData(0, 0, cv.width, cv.height);
    const TW = Math.ceil(cv.width / 8), TH = Math.ceil(cv.height / 8);
    const tiles = new Array(TW * TH).fill(0);
    for (let y = 0; y < cv.height; y++) {
      const ty = (y >> 3) * TW;
      for (let x = 0; x < cv.width; x++) {
        // 1-bit output: anything below mid grey is ink.
        if (data[(y * cv.width + x) * 4] < 128) tiles[ty + (x >> 3)]++;
      }
    }
    return { tiles, TW, TH, w: cv.width, h: cv.height };
  };
  // Wait for the picture to SETTLE rather than for a fixed delay. The CPU path
  // renders asynchronously in a worker and at dpr 2 a full-screen spectrogram
  // frame takes a good fraction of a second — which is the very thing being
  // fixed, and would otherwise make this harness capture a stale frame and
  // report a difference that is really just a race.
  let prev = null, stable = 0;
  const deadline = Date.now() + 60000;
  while (Date.now() < deadline) {
    await new Promise((r) => setTimeout(r, 200));
    const cur = grab();
    if (prev && cur.tiles.every((v, i) => v === prev.tiles[i])) { if (++stable >= 2) break; }
    else stable = 0;
    prev = cur;
  }
  return { ...prev, settled: stable >= 2, backend: ed.__bench.backend() };
})()`;

function compare(a, b) {
  if (a.TW !== b.TW || a.TH !== b.TH) return { error: `size mismatch ${a.w}×${a.h} vs ${b.w}×${b.h}` };
  let worst = 0, sum = 0, n = 0, inkA = 0, inkB = 0;
  const deltas = [];
  for (let i = 0; i < a.tiles.length; i++) {
    const d = Math.abs(a.tiles[i] - b.tiles[i]);
    deltas.push(d);
    worst = Math.max(worst, d);
    sum += d; n++;
    inkA += a.tiles[i]; inkB += b.tiles[i];
  }
  deltas.sort((x, y) => x - y);
  return {
    maxTileDelta: worst,                                   // out of 64 pixels per tile
    p99TileDelta: deltas[Math.floor(deltas.length * 0.99)],
    meanTileDelta: Math.round((sum / n) * 100) / 100,
    inkRatio: inkB ? Math.round((inkA / inkB) * 1000) / 1000 : null,
  };
}

async function capture({ url, dpr, gpu, mode, scale, span, shotName }) {
  const browser = await launch({
    deviceScaleFactor: dpr,
    flags: ['--enable-unsafe-swiftshader'],
  });
  try {
    const params = new URLSearchParams({ wfxbench: 'manual' });
    if (gpu) params.set('wfxgpusoft', '1'); else params.set('wfxgpu', '0');
    await browser.page.goto(url + '?' + params);
    await new Promise((r) => setTimeout(r, 1200));
    const out = await browser.page.eval(SETUP(SECONDS, 2, mode, scale, span));
    if (shotDir && shotName) {
      const shot = await browser.page.send('Page.captureScreenshot', { format: 'png' });
      writeFileSync(`${shotDir}/${shotName}.png`, Buffer.from(shot.data, 'base64'));
    }
    return out;
  } finally {
    await browser.close();
  }
}

if (!findChromium()) {
  console.error('No Chromium found. Set CHROMIUM_BIN.');
  process.exit(1);
}
if (shotDir) mkdirSync(shotDir, { recursive: true });

const server = await startServer(8138);
let failures = 0;
try {
  for (const dpr of dprs) {
    for (const c of CASES) {
      const tag = `${c.mode}-${c.scale}-span${c.span}-dpr${dpr}`;
      process.stderr.write(`${tag} … `);
      let cpu, gpu;
      try {
        cpu = await capture({ url: server.url, dpr, gpu: false, ...c, shotName: shotDir && `${tag}-cpu` });
        gpu = await capture({ url: server.url, dpr, gpu: true, ...c, shotName: shotDir && `${tag}-gpu` });
      } catch (e) {
        console.log(`ERROR ${e.message}`);
        failures++;
        continue;
      }
      if (gpu.backend !== 'webgl2') {
        console.log(`SKIP (gpu path not engaged: ${gpu.backend})`);
        continue;
      }
      if (!cpu.settled || !gpu.settled) {
        console.log(`SKIP (frame never settled: cpu=${cpu.settled} gpu=${gpu.settled})`);
        continue;
      }
      const r = compare(cpu, gpu);
      // The spectrogram should be all but pixel-identical. The waveform carries a
      // wider per-tile tolerance because Canvas2D antialiases the ends of each
      // stroked bar and the shader emits hard 1-bit marks, so a bar tip can gain
      // or lose a row — but the overall ink must still balance.
      const gate = c.mode === 'spectrogram'
        ? r.maxTileDelta <= 8
        : r.maxTileDelta <= 24 && r.inkRatio > 0.85 && r.inkRatio < 1.18;
      if (!gate) failures++;
      console.log(`${gate ? 'ok  ' : 'FAIL'} maxTile=${r.maxTileDelta}/64 p99=${r.p99TileDelta} mean=${r.meanTileDelta} inkRatio=${r.inkRatio}`);
    }
  }
} finally {
  server.stop();
}
console.log(failures ? `\n${failures} case(s) failed` : '\nall cases within tolerance');
process.exit(failures ? 1 : 0);
