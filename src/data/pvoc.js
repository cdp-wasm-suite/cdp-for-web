// Patch-wide PVOC (spectral analysis) settings for the CDP patcher: how many
// analysis points `pvoc anal` uses (-c) and its filter overlap (-o). This is
// the frequency-vs-time trade made before any spectral processing, so it is one
// setting for the whole patch — every analysis in it (PVOC Analyse nodes, the
// Raw node's $ANA files, the analysis inside catalog spectral effects) uses the
// same values, and two spectral inputs to one process always match.
//
// Saved with the patch JSON (omitted at the defaults, so existing patches and
// share links are unchanged and load at CDP's 1024 / 3). Validation and the
// derived numbers come from the engine, so the UI can't offer what pvoc rejects.

import { PVOC_DEFAULTS, pvocSettings, pvocHop } from 'cdp-wasm';

// The sizes offered in the menu. pvoc accepts any power of two from 2, but
// under 64 points most spectral programs have too few channels to work with;
// 8192 is the most a CDP .ana file can hold.
export const POINTS_CHOICES = [64, 128, 256, 512, 1024, 2048, 4096, 8192];
export const OVERLAP_CHOICES = [1, 2, 3, 4];

let pvoc = { ...PVOC_DEFAULTS };

/** The current settings `{ points, overlap }` (a copy). */
export const getPvoc = () => ({ ...pvoc });

export const isDefaultPvoc = (v = pvoc) => v.points === PVOC_DEFAULTS.points && v.overlap === PVOC_DEFAULTS.overlap;

/**
 * Change the settings. Accepts a partial `{ points?, overlap? }` merged over
 * the *defaults* (so `setPvoc(null)` resets — what a patch without the field
 * means). Throws a RangeError for values pvoc would reject. Returns true when
 * the settings actually changed, and fires 'pvocchange' on window if so.
 */
export function setPvoc(v) {
  const next = pvocSettings(v);
  if (next.points === pvoc.points && next.overlap === pvoc.overlap) return false;
  pvoc = next;
  if (typeof window !== 'undefined') window.dispatchEvent(new CustomEvent('pvocchange', { detail: getPvoc() }));
  return true;
}

// ---- what a setting means, for labels ---------------------------------------

/** Width of one analysis channel in Hz at sample rate `sr`. */
export const binHz = (points, sr) => sr / points;

/** Time between analysis windows in milliseconds at sample rate `sr`. */
export const hopMs = (v, sr) => (pvocHop(v) / sr) * 1000;

const fmt = (x) => (x >= 100 ? x.toFixed(0) : x >= 10 ? x.toFixed(1) : x.toFixed(2));

/** e.g. "1024 points · overlap 3". */
export const pvocLabel = (v = pvoc) => `${v.points} points · overlap ${v.overlap}`;

/** e.g. "46.9 Hz channels, a window every 2.67 ms at 48 kHz". */
export const pvocResolution = (v, sr) =>
  `${fmt(binHz(v.points, sr))} Hz channels, a window every ${fmt(hopMs(v, sr))} ms at ${+(sr / 1000).toFixed(1)} kHz`;
