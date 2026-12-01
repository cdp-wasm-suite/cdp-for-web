// Csound device tests: boot the vendored engine (csound-wasm) in Node and run
// every preset through the same compile/render orchestration the browser uses
// (src/dsp/csound.js), plus the source-analysis helpers and error paths.
//
//   node scripts/test-csound.mjs
//
// Needs vendor/csound-wasm (run `node scripts/vendor-csound.mjs` once).

import assert from 'node:assert/strict';
import { readFileSync, existsSync, readdirSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import vm from 'node:vm';
import { decodeWav, encodeWav } from 'cdp-wasm';
import { bootCsound, probeCsound, renderCsoundSync, parseCsoundParams, csoundSources, toCsd, parseNotes, notesToSmf } from '../src/dsp/csound-render.js';
import { CSOUND_PRESETS, compileCsoundWith, renderCsoundWith, loadCsoundLibraries } from '../src/dsp/csound.js';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const enginePath = join(root, 'vendor', 'csound-wasm', 'CsoundAudioProcessor.js');
if (!existsSync(enginePath)) {
  console.error('✗ vendor/csound-wasm is missing — run `node scripts/vendor-csound.mjs`');
  process.exit(1);
}

const t0 = Date.now();
const Module = await bootCsound(readFileSync(enginePath, 'utf8'), (code) => vm.runInThisContext(code, { filename: 'CsoundAudioProcessor.js' }));
console.log(`engine booted in ${Date.now() - t0} ms`);
const backend = {
  async probe(code) { return probeCsound(Module, code); },
  async render(opts) { return renderCsoundSync(Module, opts); },
};

let pass = 0;
const test = async (name, fn) => {
  try { await fn(); pass++; console.log(`✓ ${name}`); }
  catch (e) { console.error(`✗ ${name}\n  ${e.stack || e.message}`); process.exitCode = 1; }
};
const peak = (ch) => ch.reduce((m, v) => Math.max(m, Math.abs(v)), 0);
const rms = (ch) => Math.sqrt(ch.reduce((s, v) => s + v * v, 0) / (ch.length || 1));

// A 1 s stereo test input: different sines left and right.
const SR = 44100;
const L = Float32Array.from({ length: SR }, (_, i) => 0.5 * Math.sin(2 * Math.PI * 330 * i / SR));
const R = Float32Array.from({ length: SR }, (_, i) => 0.25 * Math.sin(2 * Math.PI * 550 * i / SR));
const stereoIn = encodeWav({ sampleRate: SR, channelData: [L, R] });
const monoIn = encodeWav({ sampleRate: SR, channelData: [L] });

// ---- source analysis ----
await test('parseCsoundParams reads chn_k ranges, labels and integer steps', () => {
  const ps = parseCsoundParams(`
chn_k "freq", 1, 2, 220, 20, 8000   ; Frequency (Hz)
chn_k "n", 3, 1, 4, 1, 16
chn_k "out", 2                       ; output only — skipped
chn_k "bare", 1
; chn_k "commented", 1, 2, 1, 0, 2
chn_k("fn", 1, 2, 0.5, 0, 1)`);
  assert.deepEqual(ps.map((p) => p.name), ['freq', 'n', 'bare', 'fn']);
  assert.equal(ps[0].label, 'Frequency (Hz)');
  assert.deepEqual([ps[0].min, ps[0].max, ps[0].default], [20, 8000, 220]);
  assert.equal(ps[1].step, 1);
  assert.deepEqual([ps[2].min, ps[2].max], [0, 1]);
  assert.equal(ps[3].default, 0.5);
});

await test('; @group lines put the chn_k declarations after them in a section', () => {
  const ps = parseCsoundParams('chn_k "a", 1, 2, 0, 0, 1\n; @group Filter\nchn_k "cut", 1, 2, 9, 1, 99\nchn_k "res", 1, 2, 0, 0, 1\n; @group Out\nchn_k "lev", 1, 2, 1, 0, 1');
  assert.deepEqual(ps.map((p) => [p.name, p.group]), [['a', undefined], ['cut', 'Filter'], ['res', 'Filter'], ['lev', 'Out']]);
});

await test('csoundSources: generators 0, input opcodes 1, inN.wav N', () => {
  assert.equal(csoundSources('instr 1\n a1 poscil 1, 440\n out a1\nendin'), 0);
  assert.equal(csoundSources('instr 1\n ain in\n out ain\nendin'), 1);
  assert.equal(csoundSources('instr 1\n aL, aR ins\n outs aL, aR\nendin'), 1);
  assert.equal(csoundSources('instr 1\n a1 inch 2\n out a1\nendin'), 1);
  assert.equal(csoundSources('instr 1\n ; ain in\n a1 poscil 1, 440\n out a1\nendin'), 0);
  assert.equal(csoundSources('instr 1\n a1 in\n a3[] diskin2 "in3.wav"\n out a1\nendin'), 3);
  assert.equal(csoundSources('instr 1\n kin = 1\n a1 poscil kin, 440\n out a1\nendin'), 0);
  assert.equal(csoundSources('instr 1\n k1 chn_k "in", 1\n a1 poscil k1, 440\n out a1\nendin'), 0);
  assert.equal(csoundSources('instr 1\n a1 diskin2 "in.wav"\n out a1\nendin'), 1);
});

await test('toCsd wraps a bare orchestra with a $DUR score', () => {
  assert.match(toCsd('instr 1\nendin'), /<CsScore>\ni1 0 \$DUR/);
  const full = CSOUND_PRESETS.generator[0].code;
  assert.equal(toCsd(full), full);
});

// ---- every preset ----
for (const p of CSOUND_PRESETS.generator) {
  await test(`generator preset '${p.id}' renders 1.5 s`, async () => {
    const spec = await compileCsoundWith(backend, p.code);
    assert.equal(spec.nSources, 0, 'a generator reads no input');
    assert.ok(spec.params.length > 0, 'exposes chn_k params');
    const wav = await renderCsoundWith(backend, { code: p.code, dur: 1.5, sampleRate: 48000 });
    const d = decodeWav(wav);
    assert.equal(d.sampleRate, 48000, 'session rate overrides sr');
    assert.equal(d.length, 72000, 'exactly dur seconds');
    assert.equal(d.channelData.length, spec.nOut);
    const pk = Math.max(...d.channelData.map(peak));
    assert.ok(pk > 0.01 && pk <= 1.0001, `peak ${pk}`);
  });
}
const twoCable = new Set(['ringext', 'xfade']);
for (const p of CSOUND_PRESETS.effect) {
  await test(`effect preset '${p.id}' processes a stereo file`, async () => {
    const spec = await compileCsoundWith(backend, p.code);
    assert.equal(spec.nSources, twoCable.has(p.id) ? 2 : 1);
    const inputWavs = twoCable.has(p.id) ? [stereoIn, monoIn] : [stereoIn];
    const d = decodeWav(await renderCsoundWith(backend, { code: p.code, inputWavs }));
    assert.equal(d.sampleRate, SR);
    assert.equal(d.length, SR, 'effect keeps the input length');
    assert.equal(d.channelData.length, 2, 'stereo in → stereo out');
    for (const ch of d.channelData) assert.ok(rms(ch) > 0.005, `channel rms ${rms(ch)}`);
  });
}

// ---- behaviour ----
await test('a mono effect processes each channel independently', async () => {
  const code = CSOUND_PRESETS.effect.find((p) => p.id === 'drive').code;
  const d = decodeWav(await renderCsoundWith(backend, { code, inputWavs: [stereoIn], values: { drive: 1, level: 1 } }));
  const expectL = Math.tanh(0.5), expectR = Math.tanh(0.25);
  assert.ok(Math.abs(peak(d.channelData[0]) - expectL) < 1e-3, `L ${peak(d.channelData[0])}`);
  assert.ok(Math.abs(peak(d.channelData[1]) - expectR) < 1e-3, `R ${peak(d.channelData[1])}`);
});

await test('static values and per-block envelopes drive chn_k channels', async () => {
  const code = toCsd('nchnls=1\n0dbfs=1\nchn_k "amp", 1, 2, 0.5, 0, 1\ninstr 1\n kamp chnget "amp"\n out poscil(kamp, 440)\nendin');
  let d = decodeWav(await renderCsoundWith(backend, { code, dur: 0.5, values: { amp: 0.25 } }));
  assert.ok(Math.abs(peak(d.channelData[0]) - 0.25) < 1e-3);
  d = decodeWav(await renderCsoundWith(backend, { code, dur: 2, mod: { amp: [[0, 0.1], [0.999, 0.1], [1, 0.9], [2, 0.9]] } }));
  const ch = d.channelData[0];
  assert.ok(Math.abs(peak(ch.subarray(0, 40000)) - 0.1) < 1e-3, 'first second at 0.1');
  assert.ok(Math.abs(peak(ch.subarray(50000)) - 0.9) < 1e-3, 'second second at 0.9');
});

await test('$DUR follows the render length; a short score is padded with silence', async () => {
  const code = toCsd('nchnls=1\n0dbfs=1\ninstr 1\n out poscil(0.5, 440)\nendin').replace('i1 0 $DUR', 'i1 0 0.5');
  const d = decodeWav(await renderCsoundWith(backend, { code, dur: 1 }));
  assert.equal(d.length, SR);
  assert.ok(peak(d.channelData[0].subarray(0, 20000)) > 0.4);
  assert.equal(peak(d.channelData[0].subarray(23000)), 0);
});

await test('I/O flags in <CsOptions> are ignored, other options kept', async () => {
  const code = CSOUND_PRESETS.generator[0].code.replace('<CsOptions>\n', '<CsOptions>\n-odac -iadc -r 8000 --ksmps=64 -m0\n');
  const spec = await compileCsoundWith(backend, code);
  assert.equal(spec.ksmps, 64);
  const d = decodeWav(await renderCsoundWith(backend, { code, dur: 0.5 }));
  assert.equal(d.sampleRate, SR);
  assert.ok(peak(d.channelData[0]) > 0.1);
});

await test('compile errors carry the CSD line number', async () => {
  const code = CSOUND_PRESETS.generator[0].code.replace('poscil', 'poscilz');
  const line = code.split('\n').findIndex((l) => l.includes('poscilz')) + 1;
  await assert.rejects(compileCsoundWith(backend, code), (e) => {
    assert.match(e.message, new RegExp(`line ${line}\\b`));
    return true;
  });
  // and the engine still works afterwards
  const d = decodeWav(await renderCsoundWith(backend, { code: CSOUND_PRESETS.generator[0].code, dur: 0.2 }));
  assert.ok(peak(d.channelData[0]) > 0.1);
});

await test('init errors fail the render instead of returning silence', async () => {
  const code = toCsd('nchnls=1\n0dbfs=1\ninstr 1\n a1 diskin2 "nosuchfile.wav"\n out a1\nendin');
  await assert.rejects(renderCsoundWith(backend, { code, dur: 0.2 }), /ERROR|not found|cannot|could not/i);
});

await test('an effect with nothing connected says so', async () => {
  await assert.rejects(renderCsoundWith(backend, { code: CSOUND_PRESETS.effect[0].code, inputWavs: [] }), /connect an audio source/);
});

await test("edited values win over the orchestra's own chnset (preset loaders)", async () => {
  // instr 2 plays the role of a preset loader: it overwrites "amp" at time 0.
  const code = toCsd('nchnls=1\n0dbfs=1\nchn_k "amp", 1, 2, 0.5, 0, 1\ninstr 2\n chnset 0.1, "amp"\n turnoff\nendin\ninstr 1\n out poscil(chnget:k("amp"), 440)\nendin')
    .replace('i1 0 $DUR', 'i2 0 0.01\ni1 0 $DUR');
  let d = decodeWav(await renderCsoundWith(backend, { code, dur: 0.5 }));
  assert.ok(Math.abs(peak(d.channelData[0]) - 0.1) < 1e-3, 'untouched: the orchestra\'s value');
  d = decodeWav(await renderCsoundWith(backend, { code, dur: 0.5, values: { amp: 0.9 } }));
  assert.ok(Math.abs(peak(d.channelData[0].subarray(2000)) - 0.9) < 1e-3, 'edited: the node\'s value');
});

// ---- MIDI notes ----
await test(';@note lines play a MIDI-keyboard instrument', async () => {
  assert.deepEqual(parseNotes(';@note 0 0.5 60 100\n  ;@note 1 0.25 72\n;@note bad\n;@note 0 0 60'), [[0, 0.5, 60, 100, 1], [1, 0.25, 72, 100, 1]]);
  const smf = notesToSmf([[0, 1, 60, 100, 1]]);
  assert.equal(String.fromCharCode(...smf.subarray(0, 4)), 'MThd');
  const code = toCsd('nchnls=1\n0dbfs=1\ninstr 1\n icps cpsmidi\n iamp ampmidi 0.5\n out poscil(iamp * madsr(0.001, 0, 1, 0.01), icps)\nendin')
    .replace('i1 0 $DUR', 'f0 $DUR') + '\n;@note 0.0 0.5 69 127\n;@note 1.0 0.5 81 127\n';
  const d = decodeWav(await renderCsoundWith(backend, { code, dur: 2 }));
  const ch = d.channelData[0];
  assert.ok(peak(ch.subarray(0, 20000)) > 0.4, 'first note sounds');
  assert.ok(peak(ch.subarray(26000, 42000)) < 0.01, 'silent between notes');
  assert.ok(peak(ch.subarray(44100, 64000)) > 0.4, 'second note sounds');
});

// ---- ported example libraries (scripts/port-csound-examples.mjs) ----
await test('library presets each load their own file (not the first one loaded)', async () => {
  const realFetch = globalThis.fetch;
  globalThis.fetch = async (url) => {   // Node can't fetch file: URLs — serve them from disk
    const path = fileURLToPath(String(url));
    return existsSync(path) ? new Response(readFileSync(path)) : new Response('', { status: 404 });
  };
  try {
    const libs = await loadCsoundLibraries();
    for (const lib of libs) {
      const [a, b] = lib.presets;
      const [ca, cb] = [await a.load(), await b.load()];
      assert.notEqual(ca, cb, `${lib.id}: ${a.id} and ${b.id} returned the same source`);
      assert.ok(ca.includes(a.label) && cb.includes(b.label), `${lib.id}: each source is its own preset's`);
    }
  } finally { globalThis.fetch = realFetch; }
});

const libRoot = join(root, 'csound-examples');
for (const col of existsSync(libRoot) ? readdirSync(libRoot) : []) {
  const dir = join(libRoot, col);
  if (!existsSync(join(dir, 'index.json'))) continue;
  const idx = JSON.parse(readFileSync(join(dir, 'index.json'), 'utf8'));
  await test(`example library '${col}': index, files and licence are consistent`, () => {
    assert.ok(existsSync(join(dir, 'LICENSE.md')), 'LICENSE.md present');
    const ids = new Set();
    for (const p of idx.presets) {
      assert.ok(!ids.has(p.id), `duplicate id ${p.id}`); ids.add(p.id);
      assert.ok(['generator', 'effect'].includes(p.kind), `${p.id} kind`);
      assert.ok(existsSync(join(dir, p.file)), `${p.file} exists`);
      assert.match(readFileSync(join(dir, p.file), 'utf8'), /Licence:/, `${p.file} carries its licence header`);
    }
  });
  // One render per category keeps `npm test` quick; the porter renders them all.
  const sample = [...new Map(idx.presets.map((p) => [p.group, p])).values()];
  await test(`example library '${col}': ${sample.length} category samples render`, async () => {
    for (const p of sample) {
      const code = readFileSync(join(dir, p.file), 'utf8');
      const spec = await compileCsoundWith(backend, code);
      const d = decodeWav(await renderCsoundWith(backend, { code, dur: 2, inputWavs: Array(spec.nSources).fill(stereoIn) }));
      assert.ok(Math.max(...d.channelData.map(peak)) > 1e-4, `${p.id} is silent`);
    }
  });
}

console.log(`\n${pass} Csound tests passed${process.exitCode ? ' — with failures' : ''}`);
