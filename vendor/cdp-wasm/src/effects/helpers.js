// Shared machinery for the effect entries in this directory: the pvoc analysis
// step, the pitch-data pipelines, deterministic data-file generators, and the
// channel/rate conformers (also used by applyEffect, and re-exported from
// ../effects.js as part of the public surface).

import { decodeAudio, encodeWav, isFloat32Wav, wavFrameCount } from '../wav.js';

/**
 * Analyse a mono WAV to a CDP .ana byte array (a float WAVE carrying the
 * analysis properties in a LIST adtl chunk — CDP's own format, not PVOC-EX).
 * The input is conformed to 32-bit float first: those properties record the
 * source's sample type, and CDP's two-input spectral programs (morph, combine,
 * formants vocode) reject analysis pairs whose recorded types differ — so every
 * .ana produced here must record the same one regardless of what the caller
 * loaded.
 *
 * `pvoc` chooses the analysis points and overlap (see `pvocSettings`); it
 * defaults to the engine's own setting (`cdp.pvoc`), then to CDP's defaults.
 */
export async function analyse(cdp, monoWav, pvoc = cdp.pvoc) {
  return (await cdp.process('pvoc', pvocAnalArgs(pvoc), conformFormat(monoWav), { outExt: 'ana' })).bytes;
}

/**
 * CDP's own `pvoc anal` defaults: a 1024-point analysis (513 channels) with
 * filter overlap 3. Every analysis this package runs uses these unless the
 * caller chooses otherwise — on the `CDP` instance (`cdp.pvoc`), or per call
 * (`applyEffect(..., { pvoc })`, `getPitch(cdp, wav, { pvoc })`).
 */
export const PVOC_DEFAULTS = Object.freeze({ points: 1024, overlap: 3 });

/**
 * The largest analysis a CDP .ana file can hold, and the `-o` overlap range.
 * (`pvoc anal`'s usage advertises `-c` up to 32768, but it refuses anything
 * over 8192 when writing .ana: "too large for .ana format".)
 */
const PVOC_MAX_POINTS = 8192;
const PVOC_MIN_OVERLAP = 1, PVOC_MAX_OVERLAP = 4;

/**
 * Complete and validate pvoc analysis settings: `points` is `pvoc anal`'s `-c`
 * (analysis points — a power of two, 2 to 8192; more points resolve frequency
 * more finely and time more coarsely) and `overlap` is its `-o` (filter overlap
 * factor, 1 to 4; higher overlaps the analysis windows more). Anything left out
 * takes CDP's default. Throws on a value pvoc would reject, so a bad setting is
 * reported here rather than as a failed analysis somewhere down a chain.
 *
 * @param {{points?:number, overlap?:number}|null} [pvoc]
 * @returns {{points:number, overlap:number}}
 */
export function pvocSettings(pvoc) {
  const points = pvoc && pvoc.points != null ? Number(pvoc.points) : PVOC_DEFAULTS.points;
  const overlap = pvoc && pvoc.overlap != null ? Number(pvoc.overlap) : PVOC_DEFAULTS.overlap;
  if (!Number.isInteger(points) || points < 2 || points > PVOC_MAX_POINTS || (points & (points - 1)) !== 0) {
    throw new RangeError(`pvoc analysis points must be a power of two from 2 to ${PVOC_MAX_POINTS} (got ${pvoc.points}).`);
  }
  if (!Number.isInteger(overlap) || overlap < PVOC_MIN_OVERLAP || overlap > PVOC_MAX_OVERLAP) {
    throw new RangeError(`pvoc filter overlap must be a whole number from ${PVOC_MIN_OVERLAP} to ${PVOC_MAX_OVERLAP} (got ${pvoc.overlap}).`);
  }
  return { points, overlap };
}

/**
 * The `pvoc` argument list for a standard analysis (`$IN` → `$OUT`) at the
 * given settings. Flags are only emitted for non-default values, so a default
 * analysis is the plain `pvoc anal 1 in out` it always was.
 */
export function pvocAnalArgs(pvoc) {
  const { points, overlap } = pvocSettings(pvoc);
  const args = ['anal', '1', '$IN', '$OUT'];
  if (points !== PVOC_DEFAULTS.points) args.push(`-c${points}`);
  if (overlap !== PVOC_DEFAULTS.overlap) args.push(`-o${overlap}`);
  return args;
}

/**
 * Samples between successive analysis windows at the given settings. pvoc's
 * window is 4N, 2N, N or N/2 samples long for overlap 1–4 (N = points) and it
 * steps an eighth of a window at a time, so the hop is N / 2^overlap — 128
 * samples at the defaults.
 */
export function pvocHop(pvoc) {
  const { points, overlap } = pvocSettings(pvoc);
  return Math.max(1, Math.floor(points / 2 ** overlap));
}

/**
 * A view of `cdp` whose analysis settings are `pvoc`, for one call's worth of
 * work. Everything else is the original engine (methods stay bound to it, so
 * its caches are shared), which lets a per-call override reach the helpers and
 * pipelines that only see `cdp` without touching the instance other calls use.
 */
export function withPvoc(cdp, pvoc) {
  const settings = pvocSettings(pvoc);
  return new Proxy(cdp, {
    get(target, key) {
      if (key === 'pvoc') return settings;
      const v = target[key];
      return typeof v === 'function' ? v.bind(target) : v;
    },
  });
}

/** Re-encode a WAV/AIFF as a 32-bit float WAV (CDP's native format) unless it already is one. */
export function conformFormat(wav) {
  if (isFloat32Wav(wav)) return wav;
  const d = decodeAudio(wav);
  return encodeWav({ sampleRate: d.sampleRate, channelData: d.channelData });
}

/** A source's sample rate, with the catalog's fallback for one left unstated. */
export const srcRate = (s) => s.srate || 44100;

/**
 * Samples between analysis windows for a run on this source. A source context
 * may carry the `pvoc` settings the run will use (applyEffect supplies them);
 * without them the default analysis is assumed.
 */
export const hopOf = (s) => pvocHop(s.pvoc);

/** Analysis channels in each window for a run on this source (CDP's `clength`): points / 2 + 1. */
export const channelsOf = (s) => pvocSettings(s.pvoc).points / 2 + 1;

/**
 * How many analysis windows the pipeline's pvoc produces for a source (CDP's
 * `wlength`). Every window-count bound in the catalog (blur's `windows`,
 * selfsim's `index`, …) is CDP's `wlength` cap expressed through this one
 * function, so they follow the analysis settings (see `hopOf`).
 */
export const windowsIn = (s) => Math.floor((s.dur * srcRate(s)) / hopOf(s));

/**
 * Check that a CDP run wrote a usable file, or throw with its own diagnostics.
 * A failing program often still creates (and leaves behind) an empty outfile,
 * and an empty Uint8Array is truthy — so a bare `if (!bytes)` lets that
 * zero-length file travel to the next stage, where the real error is replaced
 * by a confusing one from a program fed rubbish.
 *
 * The exit code is reported but deliberately NOT part of the test: some CDP
 * programs write their output fine and then exit non-zero on a housekeeping
 * complaint (isolate ends with "Error in read-write accounting"), so failing on
 * it alone would reject good audio. Usable bytes are the signal.
 */
export function requireOutput(res, bytes, program, what = 'output') {
  if (!bytes || bytes.length === 0) throw noOutputError(res, program, what);
  return bytes;
}

/**
 * Check that a finished effect chain's WAV actually contains sample frames.
 * `requireOutput` above catches the empty-file case, but a chain can also
 * "succeed" — every program exits 0, every intermediate file non-empty — and
 * still synthesise zero frames: a parameter far outside its declared range can
 * collapse the analysis until `pvoc synth` writes a header-only WAV (~2KB of
 * "output" that passes any byte-length test). Frames, not bytes, are the signal.
 */
export function requireFrames(bytes, what) {
  if (wavFrameCount(bytes) === 0) throw noFramesError(what);
  return bytes;
}

export function noFramesError(what) {
  return new Error(`${what} produced a WAV with no audio frames. CDP can write an empty output without reporting an error when a parameter is far outside its declared range — check the values against the catalog's min/max.`);
}

/**
 * Both streams of a failed run, stdout first: the CDP framework prints its usage
 * and range errors to stdout, while stderr may carry only a program's own debug
 * chatter (panorama, for one), so picking one stream can hide the diagnosis.
 */
export function noOutputError(res, program, what = 'output') {
  const detail = [res.stdout, res.stderr].map((s) => (s || '').trim()).filter(Boolean).join('\n');
  return new Error(`${program} produced no ${what} (exit ${res.exitCode}).\n${detail}`.trim());
}

/**
 * `pitch octmove`/`altharms` operate on a spectral file but also need a *binary*
 * pitchfile derived from the same input (`repitch getpitch 1` → .frq). Chain:
 *   pvoc anal → repitch getpitch (.frq) → pitch <mode> → pvoc synth (mono).
 * `modeArgs` is the `pitch` argument list with `$ANA`/`$PFRQ`/`$OUT` placeholders.
 * Falls back to the analysis round-trip when the source has no detectable pitch.
 */
export async function pitchFromAnalysis(cdp, srcWav, modeArgs) {
  const ana = await analyse(cdp, conformChannels(srcWav, 'mono'));
  try {
    const gp = await cdp.run('repitch', ['getpitch', '1', '/a.ana', '/pt.wav', '/p.frq'],
      { inputs: { '/a.ana': ana }, outputs: ['/p.frq'] });
    const frq = requireOutput(gp, gp.outputs['/p.frq'], 'repitch getpitch', 'pitch data');
    const args = modeArgs.map((a) => (a === '$ANA' ? '/a.ana' : a === '$PFRQ' ? '/p.frq' : a === '$OUT' ? '/o.ana' : a));
    const r = await cdp.run('pitch', args, { inputs: { '/a.ana': ana, '/p.frq': frq }, outputs: ['/o.ana'] });
    const out = requireOutput(r, r.outputs['/o.ana'], 'pitch');
    return (await cdp.process('pvoc', ['synth', '$IN', '$OUT'], out, { inExt: 'ana' })).bytes;
  } catch {
    return (await cdp.process('pvoc', ['synth', '$IN', '$OUT'], ana, { inExt: 'ana' })).bytes;
  }
}

/**
 * Pitch-data effects: extract the source's pitch contour, transform it, and
 * re-apply it to the audio as a (formant-preserving) transposition. The chain is
 *   pvoc anal -> repitch getpitch (.frq) -> repitch <mod> (.trn) -> repitch transposef -> pvoc synth
 * `mod.args(values)` is the middle step (quantise/smooth/invert) producing the
 * transposition file; `mod.qset` optionally supplies its scale data file.
 * If the source has no detectable pitch, falls back to the analysis round-trip.
 */
export async function pitchDataPipeline(cdp, srcWav, values, mod) {
  const ana = await analyse(cdp, conformChannels(srcWav, 'mono'));
  try {
    const gp = await cdp.run('repitch', ['getpitch', '1', '/a.ana', '/pt.wav', '/p.frq'],
      { inputs: { '/a.ana': ana }, outputs: ['/p.frq'] });
    if (!gp.outputs['/p.frq']) throw new Error('no pitch detected');
    const inputs = { '/p.frq': gp.outputs['/p.frq'] };
    if (mod.qset) inputs['/q.txt'] = new TextEncoder().encode(mod.qset(values));
    const md = await cdp.run('repitch', mod.args(values), { inputs, outputs: ['/t.trn'] });
    if (!md.outputs['/t.trn']) throw new Error('no transposition produced');
    const tf = await cdp.run('repitch', ['transposef', '4', '/a.ana', '/t.trn', '/o.ana', '-p8'],
      { inputs: { '/a.ana': ana, '/t.trn': md.outputs['/t.trn'] }, outputs: ['/o.ana'] });
    if (!tf.outputs['/o.ana']) throw new Error('transposef failed');
    return (await cdp.process('pvoc', ['synth', '$IN', '$OUT'], tf.outputs['/o.ana'], { inExt: 'ana' })).bytes;
  } catch {
    // No clearly-pitched material to work on: return the unmodified round-trip.
    return (await cdp.process('pvoc', ['synth', '$IN', '$OUT'], ana, { inExt: 'ana' })).bytes;
  }
}

/** Major-scale MIDI pitches over one octave from a root (CDP `-o` repeats them in all octaves). */
export function majorScale(root) {
  return [0, 2, 4, 5, 7, 9, 11].map((i) => root + i).join('\n') + '\n';
}

/**
 * Derive a pitch breakpoint file (time/frequency pairs) for the input by running
 * CDP's pitch tracker (`pvoc anal` → `repitch getpitch`). Falls back to a constant
 * pitch from the `pitch` parameter when the source isn't clearly pitched (a pure
 * tone or noise yields no breakpoints) — so the effect always has usable data.
 */
export async function derivePitch(cdp, monoWav, values) {
  const d = decodeAudio(monoWav);
  const srcDur = d.length / d.sampleRate;
  try {
    const ana = await analyse(cdp, monoWav);
    const r = await cdp.run('repitch', ['getpitch', '2', '/in.ana', '/o.wav', '/p.txt'],
      { inputs: { '/in.ana': ana }, outputs: ['/p.txt'] });
    const t = r.outputs['/p.txt'];
    if (t && t.length) {
      const lines = new TextDecoder().decode(t).trim().split(/\r?\n/).filter(Boolean);
      if (lines.length >= 2) return fitContour(t, lines, srcDur, cdp.pvoc); // a usable, data-reduced pitch contour
    }
  } catch { /* fall through to the constant-pitch fallback */ }
  // Fallback: a constant pitch spanning the source (psow requires the breakpoint
  // file's time range to match the input's duration).
  const dur = srcDur.toFixed(6);
  const hz = values.pitch || 220;
  return `0 ${hz}\n${dur} ${hz}\n`;
}

/**
 * An analysis runs past the end of its sound by up to a window, so the pitch
 * contour read from it ends late — by ~20 ms at the default settings, which
 * psow and tweet accept, but by far more once the windows are long (a
 * 4096-point analysis at overlap 2 overruns a 2 s sound by 180 ms), and they
 * then refuse the file as not matching the sound's length. For non-default
 * settings, end the contour exactly at the source's duration instead. Default
 * analyses pass through untouched, bytes and all.
 */
function fitContour(bytes, lines, srcDur, pvoc) {
  const { points, overlap } = pvocSettings(pvoc);
  if (points === PVOC_DEFAULTS.points && overlap === PVOC_DEFAULTS.overlap) return bytes;
  const pts = lines.map((l) => l.trim().split(/\s+/).map(Number)).filter((p) => p.length >= 2 && p.every(Number.isFinite));
  const kept = pts.filter(([t]) => t < srcDur);
  if (kept.length === pts.length || !kept.length) return bytes;
  const endValue = pts[kept.length][1]; // the first point past the end carries the closing pitch
  return [...kept, [srcDur, endValue]].map(([t, v]) => `${t.toFixed(6)} ${v}`).join('\n') + '\n';
}

// Deterministic vertex layout for crystal.rotate: a seeded LCG (no
// Math.random) so the same settings always generate the same crystal.
export function crystalData(v) {
  let s = (Number(v.seed) * 2654435761) >>> 0;
  const rnd = () => { s = (Math.imul(s, 1664525) + 1013904223) >>> 0; return s / 4294967296; };
  const r = Number(v.radius);
  const lines = [];
  for (let n = 0; n < v.verts; n++) {
    let x, y, z;
    do { x = (rnd() * 2 - 1) * r; y = (rnd() * 2 - 1) * r; z = (rnd() * 2 - 1) * r; }
    while (x * x + y * y + z * z >= r * r);
    lines.push(`${x.toFixed(6)} ${y.toFixed(6)} ${z.toFixed(6)}`);
  }
  lines.push(`0 0`);
  lines.push(`${v.attack} 1`);
  lines.push(`${(Number(v.attack) + Number(v.decay)).toFixed(4)} 0`);
  return lines.join('\n') + '\n';
}

// Fragment envelope table for fracture.fracture: one line — TIME 0 plus 7
// time/level pairs rising to 1 at the peak position and falling back to 0.
export function fractureData(v) {
  const p = Number(v.peak);
  const pts = [[0, 0], [p / 2, 0.5], [p, 1],
    [p + (1 - p) * 0.25, 0.65], [p + (1 - p) * 0.5, 0.4], [p + (1 - p) * 0.75, 0.18], [1, 0]];
  return `0 ${pts.map(([t, l]) => `${t.toFixed(4)} ${l}`).join(' ')}\n`;
}

/** Mix down / up so a WAV has the channel count an effect expects ('mono'|'stereo'). */
export function conformChannels(wav, want) {
  const d = decodeAudio(wav);
  if (want === 'mono') {
    if (d.numChannels === 1) return wav;
    const mono = new Float32Array(d.length);
    for (let c = 0; c < d.numChannels; c++) for (let i = 0; i < d.length; i++) mono[i] += d.channelData[c][i] / d.numChannels;
    return encodeWav({ sampleRate: d.sampleRate, channelData: [mono] });
  }
  if (want === 'stereo') {
    if (d.numChannels === 2) return wav;
    const L = d.channelData[0];
    const R = d.numChannels > 1 ? d.channelData[1] : d.channelData[0].slice();
    return encodeWav({ sampleRate: d.sampleRate, channelData: [L, R] });
  }
  return wav;
}

/**
 * Resample a WAV to a target sample rate (linear interpolation) if it differs.
 * Used to match a second source to the first for two-input effects, since CDP's
 * morph/combine/formants/submix reject inputs whose sample rates don't match.
 */
export function conformRate(wav, targetRate) {
  const d = decodeAudio(wav);
  if (d.sampleRate === targetRate) return wav;
  const ratio = targetRate / d.sampleRate;
  const newLen = Math.max(1, Math.round(d.length * ratio));
  const channelData = d.channelData.map((ch) => {
    const out = new Float32Array(newLen);
    for (let i = 0; i < newLen; i++) {
      const pos = i / ratio;
      const i0 = Math.floor(pos);
      const a = ch[i0] || 0;
      const b = i0 + 1 < ch.length ? ch[i0 + 1] : a;
      out[i] = a + (b - a) * (pos - i0);
    }
    return out;
  });
  return encodeWav({ sampleRate: targetRate, channelData });
}
