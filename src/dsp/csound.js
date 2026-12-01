// Optional Csound integration — the Csound twin of faust.js: a Csound generator
// and a Csound effect, each scripted in Csound (a .csd, or a bare orchestra),
// compiled and rendered in-browser, and run in the offline CDP graph. The
// source is editable and serialised with the patch; a preset library seeds the
// editor. Because a Csound score (or an orchestra that schedules its own
// events with loops, schedule/schedulek, random…) is a program, this is the
// place to script whole gestures, clouds and sequences straight to a file.
//
// The engine (csound-wasm, Csound 7) is a ~29 MB script that loads LAZILY in a
// worker on first use, so projects that never touch Csound pay nothing.
//
// Cables carry plain WAV bytes, so a Csound node is just another audio box.
// Its I/O is derived from the source (see csound-render.js):
//   * no audio input read              → a generator (renders `dur` seconds)
//   * in / ins / inch … or "in.wav"     → an effect (renders the input's length)
//   * "in2.wav", "in3.wav" …            → extra input cables, read by name
//   * chn_k "name", 1, itype, dflt, min, max → one automatable param +
//     breakpoint port each, delivered on that control channel every k-cycle
// The render length is available to the code as the macro $DUR. The session
// rate overrides the orchestra's sr; nchnls sets the output channel count.
// A mono (nchnls = 1, nchnls_i = 1) effect on a stereo file processes each
// channel independently → stereo out, like the Faust effect.

import { decodeWav, encodeWav } from 'cdp-wasm';
import { fit } from './faust-render.js';
import { bootCsound, probeCsound, renderCsoundSync, parseCsoundParams, csoundSources, CSOUND_ENGINE_URL } from './csound-render.js';

// ---- preset library ---------------------------------------------------------
// Each is { id, label, code } — starting points for the editor; the device
// renders whatever is in it. Keep them self-contained .csd files that use the
// device's conventions ($DUR, chn_k params, in / "in2.wav").

const csd = (orc, sco = 'i1 0 $DUR') => [
  '<CsoundSynthesizer>',
  '<CsOptions>',
  '</CsOptions>',
  '<CsInstruments>',
  orc.trim(),
  '</CsInstruments>',
  '<CsScore>',
  sco.trim(),
  '</CsScore>',
  '</CsoundSynthesizer>',
].join('\n');

const HEADER = (nchnls = 1, nchnlsI = null) => [
  'sr     = 44100   ; replaced by the session (or input) rate',
  'ksmps  = 32',
  `nchnls = ${nchnls}`,
  ...(nchnlsI != null ? [`nchnls_i = ${nchnlsI}`] : []),
  '0dbfs  = 1',
  '',
].join('\n');

export const CSOUND_PRESETS = {
  generator: [
    { id: 'decaysine', label: 'Decaying sine', code: csd(`
${HEADER(1)}
; chn_k "name", 1 (input), 2 (linear), default, min, max  ; label
chn_k "freq",  1, 2, 220, 20, 8000   ; Frequency (Hz)
chn_k "amp",   1, 2, 0.8, 0, 1       ; Amplitude
chn_k "decay", 1, 2, 1.5, 0.05, 10   ; Decay (s)

instr 1
  kfreq chnget "freq"
  kamp  chnget "amp"
  idec  chnget "decay"
  aenv  expseg 1, idec, 0.001
  asig  poscil kamp * aenv, kfreq
  out asig
endin
`) },
    { id: 'fm', label: 'FM bell', code: csd(`
${HEADER(1)}
chn_k "freq",  1, 2, 110, 20, 2000   ; Base frequency (Hz)
chn_k "ratio", 1, 2, 1.4, 0.5, 8     ; Modulator ratio
chn_k "index", 1, 2, 6, 0, 20        ; FM index
chn_k "decay", 1, 2, 3, 0.05, 10     ; Decay (s)

instr 1
  kfreq  chnget "freq"
  kratio chnget "ratio"
  kindex chnget "index"
  idec   chnget "decay"
  kenv   expseg 1, idec, 0.0001
  asig   foscili 0.6 * kenv, kfreq, 1, kratio, kindex * kenv
  out asig
endin
`) },
    { id: 'pluck', label: 'Plucked string', code: csd(`
${HEADER(1)}
chn_k "freq", 1, 2, 220, 20, 2000    ; Frequency (Hz)
chn_k "pick", 1, 2, 0.3, 0.01, 0.99  ; Pick position
chn_k "refl", 1, 2, 0.6, 0.01, 0.99  ; Reflection (sustain)

instr 1
  ifreq chnget "freq"
  kpick chnget "pick"
  krefl chnget "refl"
  asig  wgpluck2 0.5, 0.7, ifreq, kpick, krefl
  out asig
endin
`) },
    { id: 'fnoise', label: 'Filtered noise', code: csd(`
${HEADER(1)}
chn_k "cutoff", 1, 2, 1200, 40, 12000  ; Cutoff (Hz)
chn_k "res",    1, 2, 0.6, 0, 0.98     ; Resonance
chn_k "amp",    1, 2, 0.5, 0, 1        ; Amplitude

instr 1
  kcut  chnget "cutoff"
  kres  chnget "res"
  kamp  chnget "amp"
  anoi  rand kamp
  asig  moogladder anoi, kcut, kres
  out asig
endin
`) },
    // Algorithmic: instr 1 is a scheduler that composes the sound as it runs.
    { id: 'cloud', label: 'Grain cloud (scheduled)', code: csd(`
${HEADER(2)}
chn_k "density",  1, 2, 40, 1, 300     ; Grains per second
chn_k "low",      1, 2, 200, 20, 4000  ; Lowest pitch (Hz)
chn_k "high",     1, 2, 1600, 20, 8000 ; Highest pitch (Hz)
chn_k "graindur", 1, 2, 0.08, 0.005, 1 ; Grain length (s)

seed 1   ; fixed seed: the same cloud on every render (seed 0 = new each time)

instr 1  ; scheduler: fires grains at the current density
  kdens chnget "density"
  ktrig metro kdens
  if ktrig == 1 then
    klo   chnget "low"
    khi   chnget "high"
    kdur  chnget "graindur"
    kfreq random klo, khi
    kamp  random 0.05, 0.2
    kpan  random 0, 1
    schedulek 2, 0, kdur, kfreq, kamp, kpan
  endif
endin

instr 2  ; one grain: p4 freq, p5 amp, p6 pan
  aenv  linseg 0, p3 * 0.5, 1, p3 * 0.5, 0
  asig  poscil p5 * aenv, p4
  aL, aR pan2 asig, p6
  outs aL, aR
endin
`) },
    { id: 'arpeggio', label: 'Arpeggio (scripted score)', code: csd(`
${HEADER(1)}
chn_k "root", 1, 1, 48, 24, 84     ; Root (MIDI note)
chn_k "rate", 1, 2, 8, 1, 32       ; Notes per second
chn_k "cutoff", 1, 2, 2500, 200, 12000 ; Filter cutoff (Hz)

giShape ftgen 0, 0, 8, -2, 0, 4, 7, 12, 16, 12, 7, 4   ; the pattern, in semitones

instr 1  ; composer: writes the whole note list at i-time, then exits
  iroot chnget "root"
  irate chnget "rate"
  inotes = int($DUR * irate)
  indx = 0
  while indx < inotes do
    ideg  tab_i indx % 8, giShape
    schedule 2, indx / irate, 2 / irate, cpsmidinn(iroot + ideg)
    indx += 1
  od
  turnoff
endin

instr 2  ; one note: p4 freq
  kcut  chnget "cutoff"
  aenv  expseg 1, p3, 0.001
  asig  vco2 0.3, p4
  asig  moogladder asig * aenv, kcut, 0.3
  out asig
endin
`) },
  ],
  effect: [
    { id: 'ringmod', label: 'Ring modulator', code: csd(`
${HEADER(1, 1)}
chn_k "carrier", 1, 2, 220, 1, 8000  ; Carrier (Hz)
chn_k "depth",   1, 2, 1, 0, 1       ; Depth

instr 1
  ain   in
  kcar  chnget "carrier"
  kdep  chnget "depth"
  amod  poscil 1, kcar
  out ain * (1 - kdep + kdep * amod)
endin
`) },
    { id: 'lowpass', label: 'Resonant low-pass', code: csd(`
${HEADER(1, 1)}
chn_k "cutoff", 1, 2, 1200, 40, 18000  ; Cutoff (Hz)
chn_k "res",    1, 2, 0.5, 0, 0.98     ; Resonance

instr 1
  ain   in
  kcut  chnget "cutoff"
  kres  chnget "res"
  out moogladder(ain, kcut, kres)
endin
`) },
    { id: 'echo', label: 'Echo', code: csd(`
${HEADER(1, 1)}
chn_k "time",     1, 2, 0.25, 0.01, 2   ; Delay time (s)
chn_k "feedback", 1, 2, 0.4, 0, 0.95    ; Feedback
chn_k "mix",      1, 2, 0.4, 0, 1       ; Wet mix

instr 1
  ain   in
  ktime chnget "time"
  kfb   chnget "feedback"
  kmix  chnget "mix"
  abuf  delayr 2
  atap  deltapi ktime
        delayw ain + atap * kfb
  out ain * (1 - kmix) + atap * kmix
endin
`) },
    { id: 'reverb', label: 'Reverb (reverbsc)', code: csd(`
${HEADER(2, 2)}
chn_k "room", 1, 2, 0.85, 0.3, 0.99     ; Room size
chn_k "damp", 1, 2, 10000, 500, 18000   ; Damping cutoff (Hz)
chn_k "mix",  1, 2, 0.35, 0, 1          ; Wet mix

instr 1
  aL, aR ins
  kfb   chnget "room"
  kcut  chnget "damp"
  kmix  chnget "mix"
  awL, awR reverbsc aL, aR, kfb, kcut
  outs aL * (1 - kmix) + awL * kmix, aR * (1 - kmix) + awR * kmix
endin
`) },
    { id: 'drive', label: 'Distortion', code: csd(`
${HEADER(1, 1)}
chn_k "drive", 1, 2, 4, 1, 50    ; Drive
chn_k "level", 1, 2, 0.7, 0, 1   ; Level

instr 1
  ain   in
  kdrv  chnget "drive"
  klev  chnget "level"
  out tanh(ain * kdrv) * klev
endin
`) },
    { id: 'pvs', label: 'Spectral blur + shift', code: csd(`
${HEADER(1, 1)}
chn_k "blur",  1, 2, 0.2, 0, 2      ; Blur time (s)
chn_k "scale", 1, 2, 1, 0.25, 4     ; Pitch scale

instr 1
  ain   in
  kblur chnget "blur"
  kscl  chnget "scale"
  fsig  pvsanal ain, 2048, 512, 2048, 1
  fblr  pvsblur fsig, kblur, 2
  fscl  pvscale fblr, kscl
  out pvsynth(fscl)
endin
`) },
    // Multi-input: cable 2 is the file "in2.wav". Reading it into an array
    // (aIn[]) accepts any channel count; aIn[0] is its first channel.
    { id: 'ringext', label: 'Ring mod (ext. carrier)', code: csd(`
${HEADER(1, 1)}
chn_k "depth", 1, 2, 1, 0, 1   ; Depth
chn_k "gain",  1, 2, 1, 0, 4   ; Gain

instr 1
  asig  in                        ; cable 1: the signal
  acar[] diskin2 "in2.wav"        ; cable 2: the carrier
  kdep  chnget "depth"
  kgain chnget "gain"
  out asig * (1 - kdep + kdep * acar[0]) * kgain
endin
`) },
    { id: 'xfade', label: 'Crossfade A/B', code: csd(`
${HEADER(1, 1)}
chn_k "mix", 1, 2, 0.5, 0, 1   ; A ↔ B

instr 1
  aa    in                       ; cable 1: A
  ab[]  diskin2 "in2.wav"        ; cable 2: B
  kx    chnget "mix"
  out aa * (1 - kx) + ab[0] * kx
endin
`) },
  ],
};

export const DEFAULT_CSOUND_CODE = {
  generator: CSOUND_PRESETS.generator[0].code,
  effect: CSOUND_PRESETS.effect[0].code,
};

// ---- engine backends ----------------------------------------------------------
// A backend is { probe(code) → {nIn,nOut,ksmps}, render(opts) → WAV bytes }.
// The worker backend is the normal one; inline (main thread) is the fallback
// when a worker can't start. Node tests build their own over the same core.

let _worker = null, _seq = 0;
const _pending = new Map();
function workerCall(payload, transfer = []) {
  return new Promise((resolve, reject) => {
    if (_worker === 'dead') { reject(Object.assign(new Error('Csound worker unavailable'), { workerDown: true })); return; }
    if (!_worker) {
      try { _worker = new Worker(new URL('./csound-worker.js', import.meta.url), { type: 'module' }); }
      catch (e) { _worker = 'dead'; reject(Object.assign(e, { workerDown: true })); return; }
      _worker.onmessage = (e) => {
        const { id, error, compileError, opError, fatal } = e.data;
        const p = _pending.get(id); if (!p) return;
        _pending.delete(id);
        if (fatal) {
          // The engine trapped and its worker has closed itself: drop it, so the
          // next call boots a fresh engine. This render is reported as failed.
          const dead = _worker; _worker = null;
          try { dead.terminate(); } catch {}
          for (const q of _pending.values()) q.reject(new Error('Csound engine restarted after a crash — try again'));
          _pending.clear();
          p.reject(Object.assign(new Error(`Csound engine crashed (${error}) — usually an extreme parameter value. The engine has been restarted.`), { opError: true }));
          return;
        }
        if (error) p.reject(Object.assign(new Error(error), { compileError: !!compileError, opError: !!opError }));
        else p.resolve(e.data);
      };
      _worker.onerror = (e) => {   // load/parse failure — fail pending calls, disable the worker path
        for (const p of _pending.values()) p.reject(Object.assign(new Error('Csound worker failed: ' + (e.message || 'error')), { workerDown: true }));
        _pending.clear();
        try { _worker.terminate(); } catch {}
        _worker = 'dead';
      };
    }
    const id = ++_seq;
    _pending.set(id, { resolve, reject });
    _worker.postMessage({ id, ...payload }, transfer);
  });
}

let _inlineP = null;
function inlineEngine() {
  return (_inlineP ||= fetch(CSOUND_ENGINE_URL)
    .then((r) => { if (!r.ok) throw new Error(`Csound engine not found (${r.status})`); return r.text(); })
    .then((src) => bootCsound(src, (code) => (0, eval)(code)))
    .catch((e) => { _inlineP = null; throw new Error('Csound engine failed to load: ' + (e?.message || e)); }));
}

const browserBackend = {
  async probe(code) {
    try { return await workerCall({ op: 'probe', code }); }
    catch (e) {
      if (!e.workerDown) throw e;
      return probeCsound(await inlineEngine(), code);
    }
  },
  async render(opts) {
    try { return (await workerCall({ op: 'render', ...opts })).wav; }
    catch (e) {
      if (!e.workerDown) throw e;
      return renderCsoundSync(await inlineEngine(), opts);
    }
  },
};

// ---- compile + render ---------------------------------------------------------

// Compile once and cache, keyed by backend + exact source. Returns what the UI
// and renderer need: param specs (paramRow shape), channel counts and the
// number of input cables (0 = generator).
const _cache = new WeakMap();
export async function compileCsoundWith(backend, code) {
  if (typeof code !== 'string' || !code.trim()) throw new Error('Csound source is empty');
  let cache = _cache.get(backend);
  if (!cache) _cache.set(backend, (cache = new Map()));
  if (cache.has(code)) return cache.get(code);
  const io = await backend.probe(code);
  const params = parseCsoundParams(code);
  const nSources = csoundSources(code);
  const entry = { params, nIn: nSources ? io.nIn : 0, nOut: io.nOut, nSources, ksmps: io.ksmps };
  cache.set(code, entry);
  return entry;
}

// Split / regroup channels into a WAV for one render pass.
const wavOf = (sr, chans) => encodeWav({ sampleRate: sr, channelData: chans });

// Render a Csound node offline.
//   code       — the .csd (or bare orchestra) on the node
//   values     — { channel: number } static values
//   mod        — { channel: [[tSec, value], …] } resolved envelopes (real units)
//   inputWavs  — WAV byte arrays, one per connected input cable (port order)
//   dur        — generator render length (s); ignored for an effect
//   sampleRate — generators only; an effect follows its main input
// Returns a 32-bit float WAV Uint8Array of exactly the render length.
export async function renderCsoundWith(backend, { code, values: given = {}, mod = {}, inputWavs = [], dur = 3, sampleRate = 44100 }) {
  const entry = await compileCsoundWith(backend, code);
  // Every declared parameter gets a value — the node's, else its chn_k default.
  // Values moved off their default are also held every k-cycle (see `hold` in
  // csound-render.js), so an orchestra's own chnsets can't undo the user's edit.
  const values = {}, hold = [];
  for (const p of entry.params) {
    values[p.name] = given[p.name] != null ? +given[p.name] : p.default;
    if (given[p.name] != null && Math.abs(+given[p.name] - p.default) > 1e-9) hold.push(p.name);
  }
  const finish = (bytes, sr, frames) => {
    const d = decodeWav(bytes);
    const chans = d.channelData.length ? d.channelData.map((c) => fit(c, frames)) : [new Float32Array(frames)];
    return { sr, chans };
  };

  // Generator: no audio input — render `dur` seconds at the session rate.
  if (entry.nSources === 0) {
    const sr = sampleRate;
    const frames = Math.max(1, Math.round((Number(dur) || 3) * sr));
    const out = await backend.render({ code, sr, frames, values, hold, mod });
    const { chans } = finish(out, sr, frames);
    return wavOf(sr, chans);
  }

  // Effect: rate + length follow the main (first) input cable.
  const wavs = inputWavs.filter(Boolean);
  if (!wavs.length) throw new Error('connect an audio source to the Csound effect input');
  const main = decodeWav(wavs[0]);
  const sr = main.sampleRate;
  const frames = main.length;
  const extra = wavs.slice(1);
  const C = main.channelData.length;

  // Mono orchestra (nchnls = nchnls_i = 1) on a multichannel main input: one
  // independent pass per channel → the output has the input's channel count.
  if (entry.nIn === 1 && entry.nOut === 1 && C > 1) {
    const channels = [];
    for (let c = 0; c < C; c++) {
      const out = await backend.render({ code, sr, frames, values, hold, mod, inputs: [wavOf(sr, [main.channelData[c]]), ...extra] });
      channels.push(finish(out, sr, frames).chans[0]);
    }
    return wavOf(sr, channels);
  }

  // Otherwise present the main cable with exactly nchnls_i channels (cycling
  // when it has fewer — a mono file feeds both sides of a stereo reverb) and
  // render once; the output has nchnls channels.
  const nIn = Math.max(1, entry.nIn);
  const mainIn = nIn === C ? wavs[0] : wavOf(sr, Array.from({ length: nIn }, (_, i) => main.channelData[i % C]));
  const out = await backend.render({ code, sr, frames, values, hold, mod, inputs: [mainIn, ...extra] });
  return wavOf(sr, finish(out, sr, frames).chans);
}

export const compileCsound = (code) => compileCsoundWith(browserBackend, code);
export const renderCsound = (opts) => renderCsoundWith(browserBackend, opts);

// ---- example libraries ------------------------------------------------------------
// Ported third-party example collections (scripts/port-csound-examples.mjs),
// served as files under ./csound-examples/<collection>/ and loaded on demand:
// index.json lists them, each preset's .csd is fetched when picked. They are
// kept out of the source tree on purpose — their licences differ from
// cdp-web's (see each collection's LICENSE.md) — and a build may omit a
// collection, in which case it simply doesn't appear.
export const CSOUND_LIBRARIES = [
  { id: 'csoundqt', title: 'CsoundQt examples', license: 'LGPL-2.1' },
  { id: 'cabbage', title: 'Cabbage examples (Iain McCurdy)', license: 'CC BY-NC-SA 4.0 · non-commercial' },
];
const LIB_ROOT = new URL('../../csound-examples/', import.meta.url);

let _libP = null;
// → [{ id, title, license, presets: [{ id, label, group, kind, author, collection, load() }] }]
export function loadCsoundLibraries() {
  return (_libP ||= Promise.all(CSOUND_LIBRARIES.map(async (lib) => {
    try {
      const res = await fetch(new URL(`${lib.id}/index.json`, LIB_ROOT));
      if (!res.ok) return null;
      const idx = await res.json();
      const presets = (idx.presets || []).map((p) => {
        let cached = null;   // per preset: each fetches (once) its own file
        return {
          id: p.id, label: p.label, group: p.group || 'Misc', kind: p.kind, author: p.author, collection: lib.id,
          load: () => (cached ||= fetch(new URL(`${lib.id}/${p.file}`, LIB_ROOT))
            .then((r) => { if (!r.ok) throw new Error(`preset ${p.id}: HTTP ${r.status}`); return r.text(); })
            .catch((e) => { cached = null; throw e; })),
        };
      });
      return { ...lib, presets };
    } catch { return null; }
  })).then((libs) => libs.filter(Boolean)));
}
