// test-bpf-warp.mjs — validate the JS breakpoint warps (src/data/bpf-warp.js).
//
// Default run: fast pure-JS assertions on each mode's defining property (part
// of `npm test`). With --cross-check it also boots the CDP engine and compares
// every mode against the real `envel replot` on the same 0–1 envelope, sampling
// both outputs across the span — the ground truth the JS module claims to
// match. Replot resamples at its enveloping window, so the comparison allows a
// small tolerance (and a looser one for `flatten`, whose windowing differs by
// construction).
//
//   node scripts/test-bpf-warp.mjs
//   node scripts/test-bpf-warp.mjs --cross-check
import { warpPoints, valueAt } from '../src/data/bpf-warp.js';

let failures = 0;
const check = (name, ok, detail = '') => {
  console.log(`${ok ? '✓' : '✗'} ${name}${ok || !detail ? '' : ' — ' + detail}`);
  if (!ok) failures++;
};
const approx = (a, b, eps = 1e-9) => Math.abs(a - b) <= eps;

// An asymmetric 0–1 envelope over 6 "seconds" with a quiet tail — enough
// structure that every mode visibly does something.
const ENV = [[0, 0.1], [1, 0.8], [2, 0.4], [3, 0.9], [4, 0.15], [5, 0.05], [6, 0.3]];

// ---- pure assertions --------------------------------------------------------
{
  const out = warpPoints(ENV, 'normalise');
  check('normalise: peak becomes 1', approx(Math.max(...out.map((p) => p[1])), 1));
  check('normalise: shape preserved', approx(out[0][1] / out[3][1], ENV[0][1] / ENV[3][1]));
}
{
  const out = warpPoints(ENV, 'reverse');
  check('reverse: first value was last', approx(out[0][1], 0.3) && approx(out[out.length - 1][1], 0.1));
  check('reverse: times still increase', out.every((p, i) => !i || p[0] > out[i - 1][0]));
}
{
  const out = warpPoints(ENV, 'ceiling');
  check('ceiling: constant at the max', out.length === 2 && out.every((p) => approx(p[1], 0.9)));
}
{
  const out = warpPoints(ENV, 'exaggerate', [2]);
  check('exaggerate 2: v→v²', approx(out[1][1], 0.64));
  check('exaggerate 1: identity', warpPoints(ENV, 'exaggerate', [1]).every((p, i) => approx(p[1], ENV[i][1])));
}
check('attenuate 0.5: halves', warpPoints(ENV, 'attenuate', [0.5]).every((p, i) => approx(p[1], ENV[i][1] / 2)));
{
  const out = warpPoints(ENV, 'lift', [0.3]);
  check('lift 0.3: raises and clips at 1', approx(valueAt(out, 0), 0.4) && approx(valueAt(out, 3), 1));
}
{
  const out = warpPoints(ENV, 'timestretch', [2]);
  check('timestretch 2: doubles the span', approx(out[out.length - 1][0], 12));
}
{
  const out = warpPoints(ENV, 'gate', [0.2]);
  check('gate 0.2: low points zeroed, high kept', approx(valueAt(out, 5), 0) && approx(valueAt(out, 3), 0.9));
  check('gate: bends exactly at the crossing', out.some((p) => approx(p[1], 0.2)));
  const smoothed = warpPoints(ENV, 'gate', [0.2, 400]);
  check('gate smoothing: short dips survive', !smoothed.some((p) => p[1] === 0));
}
{
  const out = warpPoints(ENV, 'invert', [0.1, 0.5]);
  check('invert: [gate,1] maps onto itself reversed', approx(valueAt(out, 3), 0.18) && approx(valueAt(out, 1), 0.26));
  check('invert: gate level maps to 1', approx(valueAt(out, 0), 1, 1e-6));
}
{
  const out = warpPoints(ENV, 'limit', [0.7, 0.5]);
  check('limit: peak squeezed full-scale-relative', approx(valueAt(out, 3), 0.66));
  check('limit: below threshold untouched', approx(valueAt(out, 4), 0.15));
}
{
  const out = warpPoints(ENV, 'ducked', [0.3, 0.5]);
  check('ducked: unity outside, gate level inside', approx(valueAt(out, 5), 1) && approx(valueAt(out, 3), 0.3));
}
check('unknown mode throws', (() => { try { warpPoints(ENV, 'nope'); return false; } catch { return true; } })());

// ---- cross-check against envel replot --------------------------------------
if (process.argv.includes('--cross-check')) {
  const { CDP } = await import('cdp-wasm');
  const cdp = new CDP();
  // `timestretch` is deliberately absent: this build's `envel replot 6`
  // produces garbled output (factor 2 truncates the envelope mid-rise at
  // 0.885s of a 12s result; factor 0.5 holds the original duration), so the
  // usage text ("Range > 0.0 … < 1.0 shrinks") is the ground truth instead —
  // covered by the pure assertion above.
  const MODES = [
    ['normalise', 1, []], ['reverse', 2, []], ['ceiling', 14, []],
    ['exaggerate', 3, [2]], ['attenuate', 4, [0.5]], ['lift', 5, [0.2]],
    ['flatten', 7, [10]], ['gate', 8, [0.2, 0]],
    ['invert', 9, [0.1, 0.5]], ['limit', 10, [0.7, 0.5]], ['ducked', 15, [0.3, 0.5]],
  ];
  for (const [mode, num, params] of MODES) {
    const brk = ENV.map(([t, v]) => `${t} ${v}`).join('\n') + '\n';
    const res = await cdp.run('envel', ['replot', String(num), '/in.brk', '/out.brk', '15', ...params.map(String)], {
      inputs: { '/in.brk': new TextEncoder().encode(brk) },
      outputs: ['/out.brk'],
    });
    const raw = res.outputs['/out.brk'];
    if (!raw) { check(`cross ${mode}: envel replot ran`, false, (res.stdout + res.stderr).trim()); continue; }
    const cdpPts = new TextDecoder().decode(raw).trim().split('\n')
      .map((l) => l.trim().split(/\s+/).map(Number)).filter((p) => p.length >= 2);
    const jsPts = warpPoints(ENV, mode, params);
    const t0 = Math.min(jsPts[0][0], cdpPts[0][0]);
    const t1 = Math.max(jsPts[jsPts.length - 1][0], cdpPts[cdpPts.length - 1][0]);
    // Pointwise diff with ±20ms of time slack: replot steps at its 15ms window
    // boundaries where the JS bends at the exact crossing, so a vertical step
    // lands within a window of ours — a huge pointwise diff, a tiny offset.
    let maxDiff = 0;
    for (let i = 0; i <= 200; i++) {
      const t = t0 + (i / 200) * (t1 - t0);
      let best = Infinity;
      for (let k = -4; k <= 4; k++) best = Math.min(best, Math.abs(valueAt(jsPts, t) - valueAt(cdpPts, t + k * 0.005)));
      maxDiff = Math.max(maxDiff, best);
    }
    // Flatten differs more: same idea, different smoothing kernel.
    const tol = mode === 'flatten' ? 0.15 : 0.02;
    check(`cross ${mode}: matches envel replot (maxΔ ${maxDiff.toFixed(4)})`, maxDiff <= tol);
  }
}

console.log(failures ? `\n${failures} failure(s)` : '\nall bpf-warp checks passed');
process.exit(failures ? 1 : 0);
