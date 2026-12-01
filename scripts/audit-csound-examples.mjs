// Audit the ported Csound example presets (csound-examples/) by rendering every
// one and measuring the result — a much stricter check than the porter's
// "compiles and isn't silent".
//
//   node scripts/audit-csound-examples.mjs [outDir] [--only <substring>]
//
// Generators render 6 s at 44.1 kHz. Effects process audio/speech.wav, and are
// rendered a second time on silence of the same length to see whether they
// listen to their input at all. For each render it records level, activity
// over time, clipping, input correlation and Csound's warnings, then flags:
//   silent / very quiet / clips / short burst / starts late / dies early /
//   passthrough (effect ≈ its dry input) / ignores input (same with silence) /
//   warnings in the Csound log
// Output (default .cache/csound-audit/): every render as a WAV, report.json,
// report.html (players + waveforms, flagged first) and contact-*.png (a
// waveform thumbnail grid per collection, for a quick visual scan).

import { readFileSync, writeFileSync, mkdirSync, existsSync, readdirSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { Worker, isMainThread, parentPort } from 'node:worker_threads';
import { cpus } from 'node:os';
import zlib from 'node:zlib';

const here = fileURLToPath(import.meta.url);
const root = join(dirname(here), '..');
const SR = 44100;
const GEN_DUR = 6;

// ---- worker: render one preset -------------------------------------------------------
if (!isMainThread) {
  const vm = await import('node:vm');
  const { decodeWav, encodeWav } = await import('cdp-wasm');
  const { bootCsound, probeCsound, renderCsoundSync } = await import('../src/dsp/csound-render.js');
  const { compileCsoundWith, renderCsoundWith } = await import('../src/dsp/csound.js');
  const Module = await bootCsound(readFileSync(join(root, 'vendor/csound-wasm/CsoundAudioProcessor.js'), 'utf8'), (c) => vm.runInThisContext(c));
  let logs = [];
  const backend = {
    probe: async (code) => probeCsound(Module, code),
    render: async (o) => renderCsoundSync(Module, { ...o, logSink: logs }),
  };
  const speech = readFileSync(join(root, 'audio', 'speech.wav'));
  const sp = decodeWav(speech);
  const silence = encodeWav({ sampleRate: sp.sampleRate, channelData: [new Float32Array(sp.length)] });
  parentPort.on('message', async ({ code, params: paramMode }) => {
    if (paramMode) {
      // Parameter sensitivity: does moving each parameter change the sound?
      try {
        const spec = await compileCsoundWith(backend, code);
        const inputWavs = Array(spec.nSources).fill(speech);
        const render = async (values) => decodeWav(await renderCsoundWith(backend, { code, dur: 3, sampleRate: SR, values, inputWavs })).channelData;
        const base = await render({});
        const out = [];
        const trap = (e) => /memory access out of bounds|unreachable|table index|Aborted/i.test(String(e?.message || e));
        for (const p of spec.params) {
          const span = p.max - p.min;
          const alt = Math.abs(p.default - p.min) > span / 2 ? p.min + span * 0.1 : p.min + span * 0.9;
          let changed = false;
          try {
            const r = await render({ [p.name]: p.step >= 1 ? Math.round(alt) : alt });
            let diff = 0, ref = 1e-12;
            for (let c = 0; c < Math.min(base.length, r.length); c++) for (let i = 0; i < base[c].length; i++) { diff += (base[c][i] - r[c][i]) ** 2; ref += base[c][i] ** 2; }
            changed = base.length !== r.length || diff / ref > 1e-4;
          } catch (e) {
            if (trap(e)) {   // the engine is now unusable: report and let the pool replace this worker
              out.push({ name: p.name, label: p.label, changed: true, crash: `${p.name}=${alt}: ${String(e.message).slice(0, 60)}` });
              parentPort.postMessage({ ok: true, params: out, fatal: true, partial: true });
              return;
            }
            changed = true;   // an error is a change too (the param is read)
          }
          out.push({ name: p.name, label: p.label, changed });
        }
        parentPort.postMessage({ ok: true, params: out });
      } catch (e) { parentPort.postMessage({ ok: false, error: String(e.message || e) }); }
      return;
    }
    try {
      const spec = await compileCsoundWith(backend, code);
      logs = [];
      const fx = spec.nSources > 0;
      const wav = await renderCsoundWith(backend, { code, dur: GEN_DUR, sampleRate: SR, inputWavs: Array(spec.nSources).fill(speech) });
      const log = logs.join('');
      let silentWav = null;
      if (fx) { logs = []; silentWav = await renderCsoundWith(backend, { code, inputWavs: Array(spec.nSources).fill(silence) }); }
      const d = decodeWav(wav);
      parentPort.postMessage({ ok: true, wav, silentWav, log, spec: { nSources: spec.nSources, nOut: spec.nOut, params: spec.params.length }, frames: d.length });
    } catch (e) {
      parentPort.postMessage({ ok: false, error: String(e.message || e).split('\n').slice(0, 4).join(' | ') });
    }
  });
}

// ---- analysis --------------------------------------------------------------------------
const db = (x) => (x > 0 ? 20 * Math.log10(x) : -Infinity);

function analyse(chans, sr) {
  const n = chans[0]?.length || 0;
  let peak = 0, sum = 0, clip = 0, nan = 0, dc = 0;
  for (const ch of chans) for (let i = 0; i < n; i++) {
    const v = ch[i];
    if (!Number.isFinite(v)) { nan++; continue; }
    const a = Math.abs(v);
    if (a > peak) peak = a;
    if (a > 1) clip++;
    sum += v * v; dc += v;
  }
  const rms = Math.sqrt(sum / Math.max(1, n * chans.length));
  // 50 ms window RMS envelope (channel-summed).
  const win = Math.round(sr * 0.05);
  const env = [];
  for (let i = 0; i < n; i += win) {
    let s = 0, c = 0;
    for (const ch of chans) for (let j = i; j < Math.min(n, i + win); j++) { s += ch[j] * ch[j]; c++; }
    env.push(Math.sqrt(s / Math.max(1, c)));
  }
  const thr = 10 ** (-50 / 20);
  const active = env.map((e) => e > thr);
  const first = active.indexOf(true), last = active.lastIndexOf(true);
  return {
    peak, rmsDb: db(rms), clipFrac: clip / Math.max(1, n * chans.length), nan, dc: dc / Math.max(1, n * chans.length),
    activeFrac: active.filter(Boolean).length / Math.max(1, active.length),
    firstActive: first < 0 ? null : first * 0.05, lastActive: last < 0 ? null : (last + 1) * 0.05,
    env, dur: n / sr,
  };
}

// Best normalised correlation of a mono view of the output with the input,
// over small lags (an effect may add a little latency).
function inputCorrelation(out, inp) {
  const n = Math.min(out[0].length, inp.length);
  const mono = new Float32Array(n);
  for (const ch of out) for (let i = 0; i < n; i++) mono[i] += ch[i] / out.length;
  let best = 0, bestGain = 0;
  for (const lag of [0, 1, 2, 4, 8, 16, 32, 64, 128, 256, 512, 1024]) {
    let xy = 0, xx = 0, yy = 0;
    for (let i = 0; i + lag < n; i += 2) { const x = inp[i], y = mono[i + lag]; xy += x * y; xx += x * x; yy += y * y; }
    const c = xx && yy ? xy / Math.sqrt(xx * yy) : 0;
    if (Math.abs(c) > Math.abs(best)) { best = c; bestGain = xx ? Math.sqrt(yy / xx) : 0; }
  }
  return { corr: best, gainDb: db(bestGain) };
}

function similarity(a, b) {
  const n = Math.min(a[0].length, b[0].length);
  let xy = 0, xx = 0, yy = 0;
  for (let c = 0; c < Math.min(a.length, b.length); c++) for (let i = 0; i < n; i += 2) { xy += a[c][i] * b[c][i]; xx += a[c][i] ** 2; yy += b[c][i] ** 2; }
  return { corr: xx && yy ? xy / Math.sqrt(xx * yy) : 0, ratioDb: db(Math.sqrt(yy / Math.max(1e-30, xx))) };
}

const NOISE_WARN = /renamed|deprecated|^\s*$|Macro definition|displays suppressed|graphics suppressed/i;
function warnings(log) {
  return [...new Set(log.split('\n').map((l) => l.trim())
    .filter((l) => /warning|not found|invalid|does not exist|unknown|out of range|overflow|samples out of range/i.test(l) && !NOISE_WARN.test(l)))]
    .slice(0, 6);
}

// ---- tiny PNG writer (8-bit greyscale) -------------------------------------------------
function png(w, h, pix) {
  const crcT = Array.from({ length: 256 }, (_, n) => { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; return c >>> 0; });
  const crc = (buf) => { let c = 0xffffffff; for (const b of buf) c = crcT[(c ^ b) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };
  const chunk = (type, data) => {
    const len = Buffer.alloc(4); len.writeUInt32BE(data.length);
    const td = Buffer.concat([Buffer.from(type), data]);
    const c = Buffer.alloc(4); c.writeUInt32BE(crc(td));
    return Buffer.concat([len, td, c]);
  };
  const raw = Buffer.alloc((w + 1) * h);
  for (let y = 0; y < h; y++) { raw[y * (w + 1)] = 0; pix.copy(raw, y * (w + 1) + 1, y * w, y * w + w); }
  const ihdr = Buffer.alloc(13); ihdr.writeUInt32BE(w, 0); ihdr.writeUInt32BE(h, 4); ihdr[8] = 8; ihdr[9] = 0;
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', ihdr), chunk('IDAT', zlib.deflateSync(raw)), chunk('IEND', Buffer.alloc(0))]);
}

// 5x7 bitmap font for labels (digits, A–Z, a few marks).
const FONT = (() => {
  const g = {
    A: '01110100011000111111100011000110001', B: '11110100011000111110100011000111110', C: '01110100011000010000100001000101110',
    D: '11110100011000110001100011000111110', E: '11111100001000011110100001000011111', F: '11111100001000011110100001000010000',
    G: '01110100011000010111100011000101111', H: '10001100011000111111100011000110001', I: '01110001000010000100001000010001110',
    J: '00111000100001000010000101001001100', K: '10001100101010011000101001001010001', L: '10000100001000010000100001000011111',
    M: '10001110111010110101100011000110001', N: '10001110011010110011100011000110001', O: '01110100011000110001100011000101110',
    P: '11110100011000111110100001000010000', Q: '01110100011000110001101011001001101', R: '11110100011000111110101001001010001',
    S: '01111100001000001110000010000111110', T: '11111001000010000100001000010000100', U: '10001100011000110001100011000101110',
    V: '10001100011000110001100010101000100', W: '10001100011000110101101011010101010', X: '10001100010101000100010101000110001',
    Y: '10001100010101000100001000010000100', Z: '11111000010001000100010001000011111',
    0: '01110100011001110101110011000101110', 1: '00100011000010000100001000010001110', 2: '01110100010000100010001000100011111',
    3: '11111000100010000010000011000101110', 4: '00010001100101010010111110001000010', 5: '11111100001111000001000011000101110',
    6: '00110010001000011110100011000101110', 7: '11111000010001000100010000100001000', 8: '01110100011000101110100011000101110',
    9: '01110100011000101111000010001001100', '-': '00000000000000011111000000000000000', '!': '00100001000010000100001000000000100',
  };
  return g;
})();
function text(pix, W, x0, y0, s, val) {
  for (const ch of s.toUpperCase()) {
    const g = FONT[ch];
    if (g) for (let r = 0; r < 7; r++) for (let c = 0; c < 5; c++) if (g[r * 5 + c] === '1') { const x = x0 + c, y = y0 + r; if (x < W) pix[y * W + x] = val; }
    x0 += 6;
  }
}

function contactSheet(items, file) {
  const cw = 200, ch = 64, cols = 6, rows = Math.ceil(items.length / cols);
  const W = cols * cw, H = rows * ch;
  const pix = Buffer.alloc(W * H, 255);
  items.forEach((it, k) => {
    const ox = (k % cols) * cw, oy = Math.floor(k / cols) * ch;
    for (let x = 0; x < cw; x++) { pix[oy * W + ox + x] = 180; }
    for (let y = 0; y < ch; y++) { pix[(oy + y) * W + ox] = 180; }
    text(pix, W, ox + 3, oy + 3, (it.flags.length ? '!' : '') + it.label.replace(/[^A-Za-z0-9 -]/g, '').slice(0, 31), 0);
    const env = it.a?.env || [];
    const top = oy + 14, hh = ch - 18, mid = top + hh / 2;
    for (let x = 0; x < cw - 4; x++) {
      const e = env[Math.floor((x / (cw - 4)) * env.length)] || 0;
      // log-ish scale so quiet material still shows
      const v = e > 0 ? Math.max(0, (db(e) + 60) / 60) : 0;
      const h = Math.round(v * hh / 2);
      for (let y = mid - h; y <= mid + h; y++) pix[Math.round(y) * W + ox + 2 + x] = it.flags.length ? 90 : 40;
    }
  });
  writeFileSync(file, png(W, H, pix));
}

// ---- driver -------------------------------------------------------------------------------
function pool(jobs, n) {
  const results = new Array(jobs.length);
  let next = 0;
  const run = () => new Promise((resolveAll) => {
    let w = new Worker(here), timer = null;
    const step = () => {
      if (next >= jobs.length) { w.terminate(); resolveAll(); return; }
      const i = next++;
      let done = false;
      const finish = (r) => {
        if (done) return; done = true; clearTimeout(timer); w.removeAllListeners('message'); w.removeAllListeners('error');
        results[i] = r; process.stdout.write(r.ok ? (r.fatal ? '!' : '.') : 'x');
        if (r.fatal || /memory access out of bounds|unreachable/.test(r.error || '')) { w.terminate(); w = new Worker(here); }   // trapped engine
        step();
      };
      timer = setTimeout(() => { w.terminate(); w = new Worker(here); finish({ ok: false, error: 'timed out (60 s)' }); }, 60000);
      w.once('message', finish);
      w.once('error', (e) => { w = new Worker(here); finish({ ok: false, error: 'engine crashed: ' + e.message }); });
      w.postMessage({ code: jobs[i].code, params: !!jobs[i].paramMode });
    };
    step();
  });
  return Promise.all(Array.from({ length: n }, run)).then(() => results);
}

async function main() {
  const { decodeWav } = await import('cdp-wasm');
  const args = process.argv.slice(2).filter((a) => a !== '--params');
  const onlyAt = args.indexOf('--only');
  const only = onlyAt >= 0 ? args.splice(onlyAt, 2)[1] : null;
  const out = args[0] || join(root, '.cache', 'csound-audit');
  mkdirSync(out, { recursive: true });
  const speech = decodeWav(readFileSync(join(root, 'audio', 'speech.wav')));
  const libRoot = join(root, 'csound-examples');
  const jobs = [];
  for (const col of readdirSync(libRoot)) {
    const idxFile = join(libRoot, col, 'index.json');
    if (!existsSync(idxFile)) continue;
    for (const p of JSON.parse(readFileSync(idxFile, 'utf8')).presets) {
      if (only && !p.id.includes(only)) continue;
      jobs.push({ col, ...p, code: readFileSync(join(libRoot, col, p.file), 'utf8') });
    }
  }
  if (process.argv.includes('--params')) {
    console.log(`parameter sensitivity: ${jobs.length} presets…`);
    const res = await pool(jobs.map((j) => ({ ...j, paramMode: true })), Math.max(1, Math.min(6, cpus().length - 1)));
    console.log();
    const rows = [];
    jobs.forEach((j, i) => {
      const r = res[i];
      if (!r.ok) { rows.push({ id: j.id, error: r.error }); return; }
      const dead = r.params.filter((p) => !p.changed);
      rows.push({ id: j.id, total: r.params.length, dead: dead.map((p) => p.name), crash: r.params.find((p) => p.crash)?.crash, partial: r.partial });
    });
    writeFileSync(join(out, 'params.json'), JSON.stringify(rows, null, 1));
    const allDead = rows.filter((r) => r.total && r.dead.length === r.total);
    const mostDead = rows.filter((r) => r.total && r.dead.length / r.total > 0.5 && r.dead.length < r.total);
    const tot = rows.reduce((a, r) => a + (r.total || 0), 0), dd = rows.reduce((a, r) => a + (r.dead?.length || 0), 0);
    console.log(`${tot} parameters, ${dd} with no audible effect from their default (${(100 * dd / tot).toFixed(0)}%)`);
    console.log(`\nALL parameters inert (${allDead.length}):`); for (const r of allDead) console.log(`  ✗ ${r.id} (${r.total})`);
    console.log(`\nmore than half inert (${mostDead.length}):`); for (const r of mostDead) console.log(`  ~ ${r.id}: ${r.dead.length}/${r.total} — ${r.dead.slice(0, 10).join(', ')}`);
    for (const r of rows.filter((x) => x.error)) console.log(`  ! ${r.id}: ${r.error}`);
    const crashes = rows.filter((x) => x.crash);
    console.log(`\nengine crashes (${crashes.length}):`); for (const r of crashes) console.log(`  💥 ${r.id}: ${r.crash}`);
    process.exit(0);
  }
  console.log(`rendering ${jobs.length} presets…`);
  const results = await pool(jobs, Math.max(1, Math.min(6, cpus().length - 1)));
  console.log();

  const report = [];
  jobs.forEach((j, i) => {
    const r = results[i];
    const item = { id: j.id, label: j.label, group: j.group, kind: j.kind, col: j.col, source: j.source, flags: [] };
    if (!r.ok) { item.flags.push('error: ' + r.error); report.push(item); return; }
    const name = j.id.replace('/', '__');
    mkdirSync(join(out, j.col), { recursive: true });
    writeFileSync(join(out, j.col, name + '.wav'), Buffer.from(r.wav));
    item.wav = `${j.col}/${name}.wav`;
    const d = decodeWav(r.wav);
    const a = analyse(d.channelData, d.sampleRate);
    item.a = a; item.channels = d.channelData.length; item.warnings = warnings(r.log);
    const f = item.flags;
    if (a.nan) f.push('NaN/Inf samples');
    if (a.peak < 1e-4) f.push('silent');
    else if (a.rmsDb < -45) f.push(`very quiet (${a.rmsDb.toFixed(0)} dBFS rms)`);
    if (a.clipFrac > 1e-4) f.push(`clips (${(a.clipFrac * 100).toFixed(2)}% > 0 dBFS, peak ${a.peak.toFixed(2)})`);
    if (a.peak >= 1e-4 && a.activeFrac < 0.12) f.push(`short burst only (${(a.activeFrac * a.dur).toFixed(2)} s active)`);
    if (a.firstActive != null && a.firstActive > 1.5) f.push(`starts late (${a.firstActive.toFixed(1)} s)`);
    if (a.lastActive != null && a.lastActive < a.dur * 0.35 && a.activeFrac >= 0.12) f.push(`dies early (${a.lastActive.toFixed(1)} s of ${a.dur.toFixed(1)})`);
    if (Math.abs(a.dc) > 0.05) f.push(`DC offset ${a.dc.toFixed(2)}`);
    if (j.kind === 'effect') {
      const ic = inputCorrelation(d.channelData, speech.channelData[0]);
      item.inputCorr = ic;
      if (ic.corr > 0.97 && Math.abs(ic.gainDb) < 3) f.push(`passthrough? (corr ${ic.corr.toFixed(3)}, ${ic.gainDb.toFixed(1)} dB)`);
      if (r.silentWav) {
        const ds = decodeWav(r.silentWav);
        const as = analyse(ds.channelData, ds.sampleRate);
        item.onSilence = { rmsDb: as.rmsDb };
        const sim = similarity(d.channelData, ds.channelData);
        if (as.rmsDb > -45 && (sim.corr > 0.9 || as.rmsDb > a.rmsDb - 3)) f.push(`ignores input? (on silence: ${as.rmsDb.toFixed(0)} dBFS vs ${a.rmsDb.toFixed(0)})`);
      }
    }
    if (item.warnings.length) f.push('log: ' + item.warnings[0].slice(0, 90));
    report.push(item);
  });

  const flagged = report.filter((r) => r.flags.length);
  writeFileSync(join(out, 'report.json'), JSON.stringify(report.map(({ a, ...r }) => ({ ...r, a: a && { ...a, env: undefined } })), null, 1));
  for (const col of new Set(report.map((r) => r.col))) contactSheet(report.filter((r) => r.col === col), join(out, `contact-${col}.png`));

  // HTML audition page — flagged first, then the rest, by collection/category.
  const svg = (env) => {
    if (!env?.length) return '';
    const pts = env.map((e, i) => { const v = e > 0 ? Math.max(0, (db(e) + 60) / 60) : 0; return `${(i / env.length * 300).toFixed(1)},${(20 - v * 18).toFixed(1)}`; });
    const back = env.map((e, i) => { const v = e > 0 ? Math.max(0, (db(e) + 60) / 60) : 0; return `${(i / env.length * 300).toFixed(1)},${(20 + v * 18).toFixed(1)}`; }).reverse();
    return `<svg width="300" height="40"><polygon points="${pts.concat(back).join(' ')}" fill="#333"/></svg>`;
  };
  const esc = (s) => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;');
  const row = (r) => `<tr class="${r.flags.length ? 'bad' : ''}"><td><b>${esc(r.label)}</b><br><small>${esc(r.id)} · ${r.kind} · ${esc(r.group)}</small></td>
<td>${r.wav ? `<audio controls preload="none" src="${r.wav}"></audio>` : ''}</td><td>${svg(r.a?.env)}</td>
<td><small>${r.a ? `peak ${r.a.peak.toFixed(2)} · rms ${r.a.rmsDb.toFixed(0)} dB · ${r.channels}ch${r.inputCorr ? ` · in-corr ${r.inputCorr.corr.toFixed(2)}` : ''}` : ''}</small><br>${r.flags.map((f) => `<span class="f">${esc(f)}</span>`).join('<br>')}</td></tr>`;
  const html = `<!doctype html><meta charset="utf-8"><title>Csound preset audit</title>
<style>body{font:14px system-ui;margin:20px}table{border-collapse:collapse;width:100%}td{border-bottom:1px solid #ddd;padding:6px;vertical-align:top}tr.bad{background:#fff3f0}.f{color:#b00}</style>
<h1>Csound preset audit</h1><p>${report.length} presets · ${flagged.length} flagged. Generators: ${GEN_DUR} s. Effects: speech.wav in.</p>
<h2>Flagged (${flagged.length})</h2><table>${flagged.map(row).join('')}</table>
<h2>Not flagged (${report.length - flagged.length})</h2><table>${report.filter((r) => !r.flags.length).map(row).join('')}</table>`;
  writeFileSync(join(out, 'report.html'), html);

  const tally = {};
  for (const r of flagged) for (const f of r.flags) { const k = f.replace(/\s*\(.*$/, '').replace(/:.*$/, ''); tally[k] = (tally[k] || 0) + 1; }
  console.log(`${report.length} rendered · ${flagged.length} flagged → ${join(out, 'report.html')}`);
  for (const [k, v] of Object.entries(tally).sort((a, b) => b[1] - a[1])) console.log(`  ${String(v).padStart(3)}  ${k}`);
  for (const r of flagged) console.log(`  ✗ ${r.id}: ${r.flags.join(' · ')}`);
  process.exit(0);
}

if (isMainThread) await main();
