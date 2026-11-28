// Headless before/after benchmark for the full-screen waveform editor.
//
//   node scripts/bench-waveform.mjs                 dpr 1,2,3 × {gpu, canvas2d}
//   node scripts/bench-waveform.mjs --dpr 2         one scale factor
//   node scripts/bench-waveform.mjs --secs 30       shorter audio, faster run
//   node scripts/bench-waveform.mjs --json out.json machine-readable
//
// Zero dependencies: it drives Chromium over a CDP pipe (scripts/cdp-pipe.mjs)
// and serves the app with the repo's own serve.mjs.
//
// A caveat to read before quoting any absolute number from this: in a container
// there is no GPU, so WebGL2 runs on SwiftShader — a software rasteriser. The
// GPU column measured here is therefore a WORST case and is not comparable to a
// real graphics card. What does survive is the `blocking` column (long-animation
// -frame blockingDuration): that is main-thread work, it is what makes zooming
// feel bad, and removing it is the entire point of the change. For real numbers,
// run the same URLs in a browser on the machine that feels slow.

import { writeFileSync } from 'node:fs';
import { launch, startServer, findChromium } from './cdp-pipe.mjs';

const argv = process.argv.slice(2);
const arg = (name, dflt) => {
  const i = argv.indexOf('--' + name);
  return i === -1 ? dflt : argv[i + 1];
};

const dprs = String(arg('dpr', '1,2,3')).split(',').map(Number);
const secs = +arg('secs', 90);
const channels = +arg('ch', 2);
const steps = +arg('steps', 40);
const jsonOut = arg('json', null);

async function runOne({ url, deviceScaleFactor, gpu }) {
  const browser = await launch({
    deviceScaleFactor,
    // No GPU in CI/containers; without this WebGL2 is simply unavailable and the
    // "gpu" row would silently measure the CPU path instead.
    flags: ['--enable-unsafe-swiftshader'],
  });
  try {
    const params = new URLSearchParams({
      wfxbench: '1',
      wfxbenchsecs: String(secs),
      wfxbenchch: String(channels),
      wfxbenchsteps: String(steps),
    });
    if (gpu) params.set('wfxgpusoft', '1');   // allow SwiftShader, which we'd normally refuse
    else params.set('wfxgpu', '0');
    await browser.page.goto(url + '?' + params);
    const report = await browser.page.eval(`
      new Promise((ok, bad) => {
        const t0 = Date.now();
        const iv = setInterval(() => {
          if (window.__wfxBench) { clearInterval(iv); ok(window.__wfxBench); }
          else if (window.__wfxBenchError) { clearInterval(iv); bad(new Error(window.__wfxBenchError)); }
          else if (Date.now() - t0 > 540000) { clearInterval(iv); bad(new Error('bench timed out')); }
        }, 250);
      })
    `);
    return report;
  } finally {
    await browser.close();
  }
}

// Fixed-width columns, printed a row at a time. The CPU path at dpr 3 spends
// seconds on every frame, so a run can take the better part of an hour —
// printing only at the end would mean losing everything to one impatient ^C.
const COLS = [
  ['dpr', 3], ['path', 8], ['mode', 12], ['phase', 9],
  ['median', 7], ['p95', 7], ['max', 8], ['>16ms', 6], ['block p95', 9],
];
const row = (v) => v.map((x, i) => String(x ?? '-').padEnd(COLS[i][1])).join('  ');
const header = () => {
  console.log(row(COLS.map((c) => c[0])));
  console.log(COLS.map((c) => '-'.repeat(c[1])).join('  '));
};
const printRow = (r) => console.log(row([r.dpr, r.path, r.mode, r.phase, r.median, r.p95, r.max, r.over16, r.blockP95]));

const bin = findChromium();
if (!bin) {
  console.error('No Chromium found. Set CHROMIUM_BIN to a Chrome/Chromium binary.');
  process.exit(1);
}
console.log(`chromium: ${bin}`);

const server = await startServer();
const raw = [];
let count = 0;
header();
try {
  for (const dpr of dprs) {
    for (const gpu of [false, true]) {
      const label = gpu ? 'gpu' : 'canvas2d';
      process.stderr.write(`running dpr=${dpr} ${label}…\n`);
      let report;
      try {
        report = await runOne({ url: server.url, deviceScaleFactor: dpr, gpu });
      } catch (e) {
        console.error(`  ${label} @dpr${dpr} failed: ${e.message}`);
        continue;
      }
      raw.push({ dpr, path: label, report });
      if (gpu) process.stderr.write(`  renderer: ${report.renderer || '(unknown)'}\n`);
      if (!gpu && report.cpuWork) {
        const w = report.cpuWork;
        console.log(`# dpr ${dpr}: ${w.deviceW}x${w.deviceH} device px — JS per frame: `
          + `spectrogram loop ${w.spectrogramFrame.median} ms (what the GPU path deletes), `
          + `peak scan ${w.peakScan.median} ms (what it does instead)`);
      }
      for (const r of report.results) {
        count++;
        printRow({
          dpr, path: r.backend || label, mode: r.mode, phase: r.phase,
          median: r.median, p95: r.p95, max: r.max, over16: r.over16,
          blockP95: r.blocking ? r.blocking.p95 : null,
        });
      }
      if (jsonOut) writeFileSync(jsonOut, JSON.stringify(raw, null, 2));
    }
  }
} finally {
  server.stop();
}

if (!count) {
  console.error('no results');
  process.exit(1);
}
if (jsonOut) console.log(`\nwrote ${jsonOut}`);
