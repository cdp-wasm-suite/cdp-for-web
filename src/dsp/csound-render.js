// The offline Csound render core — pure code with no DOM dependencies, shared
// by csound-worker.js (the normal path), csound.js (main-thread fallback) and
// the Node test (scripts/test-csound.mjs).
//
// The engine is csound-wasm's CsoundAudioProcessor.js (Csound 7, Michael
// Gogins' build: https://github.com/gogins/csound-wasm). It is a classic,
// non-modular emscripten script with the wasm inlined (SINGLE_FILE), written
// to be loaded into an AudioWorkletGlobalScope: its tail declares a class
// extending AudioWorkletProcessor and calls registerProcessor(). We never run
// it in a worklet — offline rendering wants to go as fast as the CPU allows,
// not at the audio clock — so bootCsound() stubs those two globals, evaluates
// the script as a classic script (so its `var Module` lands on the global
// object) and drives Module.CsoundEmbind directly.
//
// Audio goes through Csound's own soundfile I/O on the in-memory filesystem:
// the main input cable is written to /in.wav and opened with -i (so the in /
// ins / inch opcodes read it), any further cables are /in2.wav, /in3.wav … for
// diskin2 / soundin, and the render is written with -o /out.wav as 32-bit
// float WAV. (Csound 7's host-implemented audio I/O overwrites spin from its
// own internal input buffer every k-cycle, so spin can't be fed directly.)
// The performance is stepped one k-cycle at a time with PerformKsmps(), which
// is what lets parameter envelopes be applied per block: each automatable
// parameter is a control channel (declared with chn_k) that gets
// SetControlChannel() before every k-cycle — the Csound twin of Faust's
// setParamValue() per render block.

import { sampleAt } from './faust-render.js';

// Path of the engine script, relative to this module. The app's node_modules/
// tree resolves to ./vendor in dev (serve.mjs) and is ./vendor copied in the
// built site; bundle.mjs rewrites node_modules/ to its engine dir.
export const CSOUND_ENGINE_URL = new URL('../../node_modules/csound-wasm/CsoundAudioProcessor.js', import.meta.url).href;

// ---- engine bootstrap ---------------------------------------------------------

// Evaluate the engine script with `evaluate(sourceText)` — which must run it as
// a CLASSIC script at global scope (indirect eval in a browser, vm in Node) —
// and resolve with the emscripten Module once its runtime is up.
export function bootCsound(sourceText, evaluate) {
  const g = globalThis;
  if (g.__cdpCsound) return g.__cdpCsound;
  // The processor class at the end of the script extends AudioWorkletProcessor
  // and registers itself; give it inert stand-ins outside a worklet scope.
  if (typeof g.AudioWorkletProcessor === 'undefined') {
    g.AudioWorkletProcessor = class { constructor() { this.port = { postMessage() {}, onmessage: null }; } };
  }
  if (typeof g.registerProcessor === 'undefined') g.registerProcessor = () => {};
  g.__cdpCsound = new Promise((resolve, reject) => {
    const mod = {
      // Csound talks through SetMessageCallback; keep emscripten's own stdout quiet.
      print() {}, printErr() {},
      onRuntimeInitialized: () => resolve(g.Module),
      onAbort: (what) => reject(new Error('Csound engine aborted: ' + what)),
    };
    g.Module = mod;
    try { evaluate(sourceText); }
    catch (e) { reject(e); }
  }).catch((e) => { g.__cdpCsound = null; throw e; });
  return g.__cdpCsound;
}

// ---- source analysis ------------------------------------------------------------

// Strip Csound comments (; … , // … and /* … */) so the scanners below don't
// pick up commented-out code. String literals are left alone ("in2.wav").
function stripComments(code) {
  return code
    .replace(/\/\*[\s\S]*?\*\//g, ' ')
    .split('\n')
    .map((line) => {
      let inStr = false;
      for (let i = 0; i < line.length; i++) {
        const c = line[i];
        if (c === '"') inStr = !inStr;
        else if (!inStr && (c === ';' || (c === '/' && line[i + 1] === '/'))) return line.slice(0, i);
      }
      return line;
    })
    .join('\n');
}

// The <CsInstruments> section of a .csd — or the whole text when there are no
// CSD tags (a bare orchestra is wrapped into a CSD by toCsd()).
function orchestraOf(code) {
  const m = code.match(/<CsInstruments>([\s\S]*?)<\/CsInstruments>/i);
  return m ? m[1] : code;
}

// Automatable parameters are the control channels the orchestra declares with
// chn_k (Csound 7 also spells it chnk) for input (imode 1 or 3), using its
// optional range arguments:
//   chn_k "cutoff", 1, 2, 1200, 40, 18000   ; Cutoff (Hz)
//         name    imode itype idflt imin imax  ; label (optional comment)
// itype 1 (integer) gives an integer-stepped slider. A channel declared
// without a range gets 0…1. Read the value with chnget:k("cutoff"). Csound 7
// doesn't apply chn_k's default itself, so the renderer sends every
// parameter's value (or this default) before the first k-cycle.
// A `; @group Name` comment line (apeCsound's convention) starts a group: the
// chn_k declarations after it form a collapsible section in the node.
export function parseCsoundParams(code) {
  const params = [];
  const seen = new Set();
  const orc = orchestraOf(code);
  let group;
  for (const raw of orc.split('\n')) {
    const g = raw.match(/^\s*(?:;|\/\/)\s*@group\s+(.+?)\s*$/);
    if (g) { group = g[1]; continue; }
    const m = raw.match(/^\s*chn_?k\s*\(?\s*"([^"]+)"\s*,([^;]*?)\)?\s*(?:(?:;|\/\/)\s*(.*))?$/);
    if (!m) continue;
    const name = m[1];
    if (seen.has(name)) continue;
    const args = m[2].split(',').map((s) => Number(s.trim()));
    const [imode, itype = 0, idflt, imin, imax] = args;
    if (!(imode & 1)) continue;                       // output-only channel
    const hasRange = Number.isFinite(imin) && Number.isFinite(imax) && imax > imin && itype !== 0;
    const min = hasRange ? imin : 0;
    const max = hasRange ? imax : 1;
    const def = Number.isFinite(idflt) ? Math.min(max, Math.max(min, idflt)) : min;
    const step = itype === 1 ? 1 : niceStep((max - min) / 1000);
    const label = (m[3] || '').trim() || name;
    params.push({ name, label, min, max, default: def, step, env: true, ...(group ? { group } : {}) });
    seen.add(name);
  }
  return params;
}

function niceStep(x) {
  if (!(x > 0)) return 0.001;
  const p = Math.pow(10, Math.floor(Math.log10(x)));
  return +(p).toPrecision(1);
}

// How many separate audio input cables the code reads: 0 for a generator.
// Cable 1 is Csound's audio input (in / ins / inch … read /in.wav through -i,
// which diskin2/soundin may also open by name as "in.wav"); cable N≥2 is the
// file "inN.wav". Whether the code is an effect at all is decided by its use of
// an input opcode or of one of those files.
// (Functional calls count too: inch:a(1), in() — but not identifiers like kin.)
const INPUT_OPCODES = /(^|[^\w.$])(in|ins|inq|inh|ino|inx|in32|inch|inall)(?![\w.])/m;
export function csoundSources(code) {
  const orc = stripComments(orchestraOf(code));
  // Opcode names inside strings (chn_k "in", 1) aren't reads; the filename
  // scans below still look inside strings for "in.wav" / "inN.wav".
  const bare = orc.replace(/"(?:[^"\\\n]|\\.)*"/g, '""');
  let n = INPUT_OPCODES.test(bare) || /"in\.wav"/.test(orc) ? 1 : 0;
  for (const m of orc.matchAll(/"in(\d+)\.wav"/g)) n = Math.max(n, parseInt(m[1], 10));
  return n;
}

// A bare orchestra (no <CsoundSynthesizer> tags) becomes a CSD whose score runs
// instr 1 for the render length — the minimum that makes sound.
export function toCsd(code) {
  if (/<CsoundSynthesizer>/i.test(code)) return code;
  return `<CsoundSynthesizer>\n<CsInstruments>\n${code}\n</CsInstruments>\n<CsScore>\ni1 0 $DUR\n</CsScore>\n</CsoundSynthesizer>\n`;
}

// The device owns I/O, rate and file format, so those flags are dropped from a
// CSD's <CsOptions>; everything else there (e.g. --ksmps=, -m, -z) still applies.
// Flags that take their value as the next token drop that token too.
const DROP_FLAG = /^(-o|-i|--output|--input|-r|--sample-rate|-n|--nosound|-W|--wave|-A|--aiff|-J|--ircam|-h|--noheader|-f|--float-samples|-3|--24bit|-s|--short|-l|--long|-8|--format|-\+rtaudio|-\+rtmidi|-M|--midi-device|-F|--midifile|-B|-b|--hardwarebufsamps|--iobufsamps|-k|--control-rate|-d|--nodisplays)(=|$)/;
const TAKES_VALUE = new Set(['-o', '-i', '-r', '-k', '-M', '-F', '-B', '-b']);
function userOptions(csd) {
  const m = csd.match(/<CsOptions>([\s\S]*?)<\/CsOptions>/i);
  if (!m) return [];
  const toks = stripComments(m[1]).match(/"[^"]*"|\S+/g) || [];
  const keep = [];
  for (let i = 0; i < toks.length; i++) {
    const t = toks[i];
    const flag = t.replace(/^(-[a-zA-Z0-9+]).+$/, '$1');   // -odac → -o, -r48000 → -r
    if (DROP_FLAG.test(t) || DROP_FLAG.test(flag) || /^-[oirkMFBb]./.test(t)) {
      if (TAKES_VALUE.has(t)) i++;
      continue;
    }
    keep.push(t);
  }
  return keep;
}
function withoutOptions(csd) {
  return csd.replace(/<CsOptions>[\s\S]*?<\/CsOptions>/i, '<CsOptions>\n</CsOptions>');
}

// ---- MIDI notes ------------------------------------------------------------------
// Instruments written to be played from a MIDI keyboard (cpsmidi, notnum,
// ampmidi, madsr …) are silent offline — so the code may carry its own notes,
// one comment line each, which the renderer plays into Csound as a MIDI file
// (-F). Times in seconds; the channel is optional (default 1):
//   ;@note  start  dur  key  vel  [chan]
//   ;@note  0      0.5  60   100
export function parseNotes(code) {
  const notes = [];
  for (const m of code.matchAll(/^\s*;\s*@note\s+([^\n;]*)/gm)) {
    const [t, d, key, vel = 100, ch = 1] = m[1].trim().split(/[\s,]+/).map(Number);
    if (![t, d, key].every(Number.isFinite) || d <= 0) continue;
    notes.push([Math.max(0, t), d, clampInt(key, 0, 127), clampInt(vel, 1, 127), clampInt(ch, 1, 16)]);
  }
  return notes;
}
const clampInt = (v, lo, hi) => Math.max(lo, Math.min(hi, Math.round(Number.isFinite(v) ? v : lo)));

// A type-0 standard MIDI file at 120 bpm / 480 ppq (so 960 ticks a second).
export function notesToSmf(notes) {
  const TPS = 960;
  const ev = [];
  for (const [t, d, key, vel, ch] of notes) {
    ev.push([Math.round(t * TPS), 1, [0x90 | (ch - 1), key, vel]]);
    ev.push([Math.round((t + d) * TPS), 0, [0x80 | (ch - 1), key, 0]]);
  }
  ev.sort((a, b) => a[0] - b[0] || a[1] - b[1]);   // note-offs before note-ons at a tie
  const vlq = (x) => { const b = [x & 0x7f]; while ((x >>= 7)) b.unshift((x & 0x7f) | 0x80); return b; };
  const trk = [0x00, 0xff, 0x51, 0x03, 0x07, 0xa1, 0x20];   // tempo: 500000 µs per quarter
  let last = 0;
  for (const [tick, , msg] of ev) { trk.push(...vlq(tick - last), ...msg); last = tick; }
  trk.push(0x00, 0xff, 0x2f, 0x00);
  const u32 = (x) => [x >>> 24, (x >> 16) & 255, (x >> 8) & 255, x & 255];
  return Uint8Array.from([
    0x4d, 0x54, 0x68, 0x64, ...u32(6), 0, 0, 0, 1, 0x01, 0xe0,
    0x4d, 0x54, 0x72, 0x6b, ...u32(trk.length), ...trk,
  ]);
}

// ---- compile + render ----------------------------------------------------------

// Csound reports through its message callback; keep the lines that explain a
// failure. Falls back to the log's tail when no line looks like an error.
function errorText(log) {
  const lines = log.join('').split('\n').map((l) => l.trimEnd()).filter(Boolean);
  const bad = lines.filter((l) => /error|unable to|failed|not found|undefined|unexpected|illegal|invalid|cannot|could not/i.test(l)
    && !/^\s*\d+ errors? in performance/i.test(l) && !/^\s*0 errors/i.test(l));
  return (bad.length ? bad : lines.slice(-8)).join('\n') || 'Csound error';
}

function newInstance(Module, log) {
  const cs = new Module.CsoundEmbind();
  cs.SetMessageCallback((s) => { log.push(String(s)); });
  return cs;
}

function dispose(cs) {
  try { cs.Cleanup(); } catch {}
  try { cs.Reset(); } catch {}
  try { cs.delete(); } catch {}
}

function compileInto(cs, code, opts, log) {
  const csd = toCsd(code);
  for (const o of [...userOptions(csd), ...opts]) cs.SetOption(o);
  const rc = cs.CompileCsdText(withoutOptions(csd));
  if (rc !== 0) throw Object.assign(new Error(errorText(log)), { compileError: true });
}

// Compile once without rendering, to learn the orchestra's channel counts
// (nchnls / nchnls_i are known once the header has been compiled).
export function probeCsound(Module, code) {
  const log = [];
  const cs = newInstance(Module, log);
  try {
    compileInto(cs, code, ['-n', '-d', '--omacro:DUR=1', '--smacro:DUR=1'], log);
    return { nOut: cs.GetNchnls(), nIn: cs.GetNchnlsInput(), ksmps: cs.GetKsmps() };
  } finally { dispose(cs); }
}

// Render `frames` samples at `sr`. inputs: WAV byte arrays, one per cable
// (inputs[0] → /in.wav, opened as Csound's audio input; inputs[k] → /in{k+1}.wav).
// values: {channel: number} static settings; mod: {channel: [[tSec, value], …]}
// envelopes, applied before every k-cycle. Returns the 32-bit float WAV bytes
// Csound wrote — at least `frames` long unless the score ended first (the
// caller pads/trims). $DUR (orchestra and score macro) is the render length.
// hold: names of `values` to re-send every k-cycle as well — the ones the user
// changed. Orchestras may chnset their own controls (a preset loader on the
// first k-cycle, a "random" button); a GUI keeps talking to the orchestra
// afterwards, a render doesn't, so edited values are held against that.
// logSink (optional array) receives Csound's message log — for diagnostics.
export function renderCsoundSync(Module, { code, sr, frames, inputs = [], values = {}, mod = {}, hold = [], logSink = null }) {
  const FS = Module.FS;
  const log = [];
  const files = [];
  const cs = newInstance(Module, log);
  try {
    inputs.forEach((bytes, i) => {
      const path = i === 0 ? '/in.wav' : `/in${i + 1}.wav`;
      FS.writeFile(path, bytes);
      files.push(path);
    });
    try { FS.unlink('/out.wav'); } catch {}
    files.push('/out.wav');
    const dur = frames / sr;
    const opts = ['-d', '-W', '-f', '-o/out.wav', `--sample-rate=${sr}`, `--omacro:DUR=${dur}`, `--smacro:DUR=${dur}`];
    if (inputs.length) opts.push('-i/in.wav');
    const notes = parseNotes(code);
    if (notes.length) {
      FS.writeFile('/notes.mid', notesToSmf(notes));
      files.push('/notes.mid');
      opts.push('-F/notes.mid', '-+rtmidi=null');
    }
    compileInto(cs, code, opts, log);
    if (cs.Start() !== 0) throw new Error(errorText(log));
    const modList = Object.entries(mod).filter(([, pts]) => pts && pts.length);
    for (const [k, v] of Object.entries(values)) if (!mod[k]) cs.SetControlChannel(k, +v);
    const held = hold.filter((k) => !mod[k] && values[k] != null).map((k) => [k, +values[k]]);
    const ksmps = cs.GetKsmps();
    for (let pos = 0; pos < frames; pos += ksmps) {
      const t = pos / sr;
      for (const [k, pts] of modList) cs.SetControlChannel(k, sampleAt(pts, t));
      for (const [k, v] of held) cs.SetControlChannel(k, v);
      if (cs.PerformKsmps() !== 0) break;       // score finished (or a perf error)
    }
    const text = log.join('');
    if (/\bINIT ERROR\b|\bPERF ERROR\b|\bPERFORMANCE ERROR\b/i.test(text)) {
      const lines = text.split('\n').filter((l) => /ERROR/.test(l)).slice(0, 6).join('\n');
      throw new Error(lines || errorText(log));
    }
    // Csound 7 finalises the output file (flush + header) on Reset, not on
    // Cleanup alone — read it only after both.
    cs.Cleanup();
    cs.Reset();
    return FS.readFile('/out.wav');
  } finally {
    if (logSink) logSink.push(log.join(''));
    dispose(cs);
    for (const f of files) { try { FS.unlink(f); } catch {} }
  }
}
