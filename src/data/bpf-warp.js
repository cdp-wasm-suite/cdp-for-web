// Pure breakpoint-envelope warps — the ⤳ Warp menu's transforms, in JS.
//
// These used to shell out to CDP's `envel replot`, which rejects any breakpoint
// file with values outside 0–1 (it thinks strictly in amplitude envelopes) and
// resamples/thins the points on every pass. Doing the same arithmetic here works
// in any value range the caller has normalised to, keeps the transforms exact
// and point-preserving where they can be, is synchronous (no WASM round-trip, so
// callers can live-preview), and is unit-testable without booting the engine.
//
// Semantics follow `envel replot`'s own usage text mode for mode (see
// scripts/test-bpf-warp.mjs for the cross-check against the real thing):
// values are 0–1 fractions ("of the parameter range", to this app), times are
// any monotonic axis — only their ORDER and SPAN matter, so a normalised, beat
// or seconds axis all warp in place without conversion.
//
// warpPoints(points, mode, params) → new points; input is never mutated.
//   points : [[t, v], …] with t non-decreasing and v in 0–1
//   mode   : key of WARPS below
//   params : mode-specific numbers, in the order the dialog collects them
//
// Discontinuous transforms (gate, invert's gate, ducked, and clamping in lift /
// limit / exaggerate) first subdivide any segment that crosses the critical
// level, so the output bends exactly where the input crosses it instead of
// where a point happened to sit. Flatten and gate's smoothing are inherently
// windowed ideas, so those resample the curve, process, and thin the result
// (Douglas–Peucker, as the editor's freehand tool does).

const clamp = (v, lo, hi) => Math.max(lo, Math.min(hi, v));
const clone = (pts) => pts.map(([t, v]) => [t, v]);
const span = (pts) => (pts[pts.length - 1][0] - pts[0][0]) || 1;
const maxV = (pts) => Math.max(...pts.map((p) => p[1]));

// Linear interpolation of the envelope's value at time t.
export function valueAt(pts, t) {
  if (!pts.length) return 0;
  if (t <= pts[0][0]) return pts[0][1];
  for (let i = 1; i < pts.length; i++) {
    const [t1, v1] = pts[i];
    if (t <= t1) {
      const [t0, v0] = pts[i - 1];
      return t1 === t0 ? v1 : v0 + (v1 - v0) * ((t - t0) / (t1 - t0));
    }
  }
  return pts[pts.length - 1][1];
}

// Subdivide every segment that crosses value `level`, so a later piecewise
// value-map bends exactly at the crossing. Points already at the level pass
// through untouched.
function insertCrossings(pts, level) {
  const out = [pts[0]];
  for (let i = 1; i < pts.length; i++) {
    const [t0, v0] = pts[i - 1], [t1, v1] = pts[i];
    if ((v0 < level && v1 > level) || (v0 > level && v1 < level)) {
      const f = (level - v0) / (v1 - v0);
      out.push([t0 + f * (t1 - t0), level]);
    }
    out.push(pts[i]);
  }
  return out;
}

// For DISCONTINUOUS maps (gate, ducked, invert's gate): insert a coincident
// point pair at each crossing — one a hair below the level, one at it — so the
// map's jump renders as a vertical step at the exact crossing time instead of
// a ramp to the next stored point. (warpPoints' final pass nudges the pair's
// times apart.)
const STEP_EPS = 1e-7;
function insertSteps(pts, level) {
  const out = [pts[0]];
  for (let i = 1; i < pts.length; i++) {
    const [t0, v0] = pts[i - 1], [t1, v1] = pts[i];
    if ((v0 < level && v1 >= level) || (v0 >= level && v1 < level)) {
      const f = (level - v0) / ((v1 - v0) || 1);
      const tc = t0 + f * (t1 - t0);
      if (v0 < level) out.push([tc, level - STEP_EPS], [tc, level]);   // rising through
      else out.push([tc, level], [tc, level - STEP_EPS]);              // falling through
    }
    out.push(pts[i]);
  }
  return out;
}

const mapV = (pts, f) => pts.map(([t, v]) => [t, clamp(f(v), 0, 1)]);

// Douglas–Peucker by vertical distance (time is monotonic) — same routine the
// editor's freehand tool uses to compact a stroke.
function thin(pts, eps) {
  if (pts.length <= 2) return pts;
  const keep = new Array(pts.length).fill(false);
  keep[0] = keep[pts.length - 1] = true;
  const stack = [[0, pts.length - 1]];
  while (stack.length) {
    const [lo, hi] = stack.pop();
    if (hi - lo < 2) continue;
    const a = pts[lo], b = pts[hi], dt = (b[0] - a[0]) || 1;
    let maxD = -1, idx = -1;
    for (let i = lo + 1; i < hi; i++) {
      const d = Math.abs(pts[i][1] - (a[1] + (b[1] - a[1]) * ((pts[i][0] - a[0]) / dt)));
      if (d > maxD) { maxD = d; idx = i; }
    }
    if (maxD > eps) { keep[idx] = true; stack.push([lo, idx], [idx, hi]); }
  }
  return pts.filter((_, i) => keep[i]);
}

// Uniformly resample the envelope across its span. RESOLUTION plays the role of
// `envel`'s enveloping window: one sample per 1/400th of the span (a 15ms
// window on a 6s envelope) — fine enough that thinning recovers the shape.
const RESOLUTION = 400;
function resample(pts, n = RESOLUTION) {
  const t0 = pts[0][0], dt = span(pts) / n;
  const out = [];
  for (let i = 0; i <= n; i++) out.push([t0 + i * dt, valueAt(pts, t0 + i * dt)]);
  return out;
}

// The modes, `envel replot`'s semantics in its own words:
export const WARPS = {
  // "Expand so that highest env point is max possible."
  normalise(pts) {
    const m = maxV(pts);
    return m > 0 ? mapV(pts, (v) => v / m) : clone(pts);
  },
  // "TIME-REVERSE envelope."
  reverse(pts) {
    const t0 = pts[0][0], t1 = pts[pts.length - 1][0];
    return pts.map(([t, v]) => [t0 + (t1 - t), v]).reverse();
  },
  // "Force envelope up to its MAXIMUM LEVEL, EVERYWHERE."
  ceiling(pts) {
    const m = maxV(pts);
    return [[pts[0][0], m], [pts[pts.length - 1][0], m]];
  },
  // "<1, Low vals boosted: >1, High vals boosted." — the power curve v^p.
  exaggerate(pts, [p]) {
    return p > 0 ? mapV(pts, (v) => Math.pow(v, p)) : clone(pts);
  },
  // "ATTENUATE an envelope." (0–1)
  attenuate(pts, [a]) {
    return mapV(pts, (v) => v * clamp(a, 0, 1));
  },
  // "LIFT envelope by fixed amount." (0–1, clipped at 1 — bend exactly where
  // the input crosses the new ceiling)
  lift(pts, [a]) {
    return mapV(insertCrossings(pts, 1 - a), (v) => v + a);
  },
  // "TIMESTRETCH an envelope. < 1.0 shrinks." — times scale about the start.
  timestretch(pts, [f]) {
    if (!(f > 0)) return clone(pts);
    const t0 = pts[0][0];
    return pts.map(([t, v]) => [t0 + (t - t0) * f, v]);
  },
  // "FLATTEN envelope contour." (N windows) — a moving average N windows wide.
  flatten(pts, [n]) {
    const w = Math.max(1, Math.round(n));
    const rs = resample(pts);
    const half = Math.min(Math.floor(w / 2), rs.length);
    const out = rs.map(([t], i) => {
      let sum = 0, cnt = 0;
      for (let j = Math.max(0, i - half); j <= Math.min(rs.length - 1, i + half); j++) { sum += rs[j][1]; cnt++; }
      return [t, sum / cnt];
    });
    return thin(out, 0.002);
  },
  // "Levels less than gate are set to zero. SMOOTHING excises low-level
  // segments of less than SMOOTHING windows." — i.e. gate dips shorter than
  // N windows don't fire.
  gate(pts, [g, smooth]) {
    const cut = insertSteps(pts, g);
    if (!(smooth > 0)) return mapV(cut, (v) => (v < g ? 0 : v));
    const minDur = span(pts) * (Math.round(smooth) / RESOLUTION);
    const out = clone(cut);
    let i = 0;
    while (i < out.length) {
      if (out[i][1] >= g) { i++; continue; }
      let j = i;                                   // the low run [i, j]
      while (j + 1 < out.length && out[j + 1][1] < g) j++;
      const dur = out[j][0] - out[i][0];
      if (dur >= minDur) for (let k = i; k <= j; k++) out[k][1] = 0;
      i = j + 1;
    }
    return out;
  },
  // "Levels below GATE-level are set to zero. All other levels, above & below
  // MIRROR, are inverted to other side of mirror." Not a plain reflection: CDP
  // maps [gate, 1] onto itself REVERSED, pivoting at the mirror — gate→1,
  // mirror→mirror, 1→gate, each side stretched to fit the other (verified
  // against `envel replot 9`; a plain 2·mirror−v matches only at mirror 0.5
  // with gate 0).
  invert(pts, [g, mirror]) {
    const out = insertCrossings(insertSteps(pts, g), mirror);
    const below = (mirror - g) || 1, above = (1 - mirror) || 1;
    return mapV(out, (v) => {
      if (v < g) return 0;
      if (v <= mirror) return mirror + above * ((mirror - v) / below);
      return mirror - below * ((v - mirror) / above);
    });
  },
  // "Levels above THRESHOLD are squeezed downwards so maxamp becomes LIMIT."
  // The squeeze is relative to full scale — a value of 1 maps to LIMIT — not
  // to the envelope's own peak (verified against `envel replot 10`).
  limit(pts, [lim, thresh]) {
    if (!(lim < 1) && !(thresh < 1)) return clone(pts);
    const k = (lim - thresh) / ((1 - thresh) || 1);   // squeeze factor above the threshold
    return mapV(insertCrossings(pts, thresh), (v) => (v <= thresh ? v : thresh + (v - thresh) * k));
  },
  // "When input envelope exceeds threshold, output envelope takes GATE level.
  // Elsewhere it gives unity gain." — a sidechain-ducking envelope derived
  // from this one's shape.
  ducked(pts, [g, thresh]) {
    return mapV(insertSteps(pts, thresh + STEP_EPS), (v) => (v > thresh ? g : 1));
  },
};

// Warp `points` (values 0–1, any monotonic time axis) with `mode`. Returns new
// points with times strictly increasing and values clamped to 0–1; throws on an
// unknown mode. Input is never mutated.
export function warpPoints(points, mode, params = []) {
  const fn = WARPS[mode];
  if (!fn) throw new Error(`unknown warp mode: ${mode}`);
  const pts = clone(points);
  if (pts.length < 2) return pts;
  const out = fn(pts, params.map(Number));
  // Strictly increasing times — crossings and reversals can land two points on
  // the same t; nudge by a millionth of the span, as graph.js does for CDP.
  const eps = span(out) * 1e-6;
  for (let i = 1; i < out.length; i++) if (out[i][0] <= out[i - 1][0]) out[i][0] = out[i - 1][0] + eps;
  return out;
}
