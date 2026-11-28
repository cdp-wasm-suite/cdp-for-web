// Full-screen graphical breakpoint (BPF) editor: every envelope in the patch,
// drawn over a sound of your choosing.
//
// An envelope is almost always *about* a sound — a filter sweep follows the
// material, a gain ramp ducks a particular transient — but the inline editor in
// a node window is a ~120px box over a blank grid, so placing a point against
// the audio means guessing. This view puts the same envelopes on a full-screen
// canvas with a waveform behind them.
//
// The X axis is REAL SECONDS of the chosen backdrop, and each envelope's own
// time axis is resolved into it exactly as graph.js's envToBrk() does at run
// time (normalised → scaled over the duration, beats → seconds, seconds
// through). So a normalised curve drawn here sits where CDP will actually put
// it — provided the backdrop you picked is the sound that reaches the node.
// Choosing that sound is deliberately the user's call: nothing here walks the
// graph to guess, and nothing warns if the pick isn't upstream.
//
// One envelope is active at a time: bold, with draggable handles, owning the
// labelled value axis. The rest draw faint, each normalised into its own value
// range so its SHAPE reads regardless of units. Click a faint curve (or its
// sidebar row) to take it over.
//
// Like the waveform navigator this paints ONE canvas (plus the ruler) rather
// than stacking layers — see the note at the top of waveform-editor.js.
import { decodeAudio } from 'cdp-wasm/wav';
import {
  el, gemSelect, gemFields, presetMenu, plotEnvelope, dropdown, log,
  parseBrk, axisFlags, BRK_PRESETS,
} from '../ui/ui.js';
import { textEditButton } from '../ui/code-editor.js';
import {
  fit, zoomAt, panByPixels, clampViewport, followStep, MIN_SPAN,
  sampleToX, xToSample, laneRect,
} from '../ui/viewport.js';
import { buildPyramid, peaksForViewport } from './peaks.js';
import { themeColors } from '../ui/themes.js';
import { getBpm, beatsToSec, secToBeats } from '../data/tempo.js';
import { warpPoints } from '../data/bpf-warp.js';
import { setActiveView } from './active-view.js';

const clamp = (v, lo, hi) => Math.max(lo, Math.min(hi, v));
const RULER_H = 22;
// Pencil cursor for the draw tool (and a held Alt). No native cursor exists, so
// a tiny inline SVG: black fill with a white outline reads on either theme, and
// the hotspot sits on the tip.
const PENCIL_CURSOR = `url("data:image/svg+xml,${encodeURIComponent(
  '<svg xmlns="http://www.w3.org/2000/svg" width="17" height="17"><path d="M1 16 3.8 8.6 11.4 1 16 5.6 8.4 13.2z" fill="#000" stroke="#fff" stroke-width="1.4"/></svg>',
)}") 1 16, crosshair`;
const PAD_Y = 12;          // stage inset so handles at 0 / 1 aren't half-clipped
const FOLLOW_EDGE = 0.18;  // playhead rides this fraction in while following

// Point text formatting — matches the inline editor's (ui.js fmtPts) so a curve
// edited in either place round-trips byte-identically.
const num = (x) => (Number.isInteger(x) ? String(x) : +(+x).toFixed(4));
const fmtPts = (ps) => ps.map(([t, v]) => `${num(+t)} ${num(+v)}`).join('\n');

// Compact axis-label formatter: 20000 → "20k", 0.5 → "0.5", 440 → "440".
function fmtVal(v) {
  const a = Math.abs(v);
  if (a >= 10000) return +(v / 1000).toFixed(a >= 100000 ? 0 : 1) + 'k';
  if (a >= 100) return String(Math.round(v));
  if (a >= 1) return String(+v.toFixed(2));
  return String(+v.toFixed(4));
}
// Nearest "nice" 1/2/5×10ⁿ value ≥ target (as in waveform-editor.js).
function niceInterval(target) {
  if (!(target > 0)) return 1;
  const pow = Math.pow(10, Math.floor(Math.log10(target)));
  const f = target / pow;
  return (f < 1.5 ? 1 : f < 3 ? 2 : f < 7 ? 5 : 10) * pow;
}

// ⤳ Warp menu: reshape the active envelope's contour with the pure-JS warps in
// data/bpf-warp.js (the same semantics as CDP `envel replot`, cross-checked in
// scripts/test-bpf-warp.mjs). Each entry is a warp mode; `fields` are its
// parameters (gemFields spec), labels/ranges from `envel`'s own help. The
// parameters read as 0–1 fractions OF THE PARAMETER'S RANGE — applyWarp pivots
// real values through the range, so the modes work on any envelope, not just
// amplitude-style 0–1 contours. Parameter-free modes apply on click; the rest
// live-preview on the stage while their dialog is open.
const WARP_MODES = [
  { label: 'Normalise', mode: 'normalise' },
  { label: 'Reverse', mode: 'reverse' },
  { label: 'Ceiling (max everywhere)', mode: 'ceiling' },
  { sep: true },
  { label: 'Exaggerate…', mode: 'exaggerate', fields: [{ name: 'p0', label: 'Amount (>0; <1 lifts lows, >1 lifts highs)', value: '2' }] },
  { label: 'Attenuate…', mode: 'attenuate', fields: [{ name: 'p0', label: 'Amount (0–1)', value: '0.5' }] },
  { label: 'Lift…', mode: 'lift', fields: [{ name: 'p0', label: 'Amount (0–1)', value: '0.2' }] },
  { label: 'Flatten…', mode: 'flatten', fields: [{ name: 'p0', label: 'Windows (1–5000)', value: '10' }] },
  { label: 'Timestretch…', mode: 'timestretch', fields: [{ name: 'p0', label: 'Factor (>0; <1 shrinks)', value: '2' }] },
  { sep: true },
  { label: 'Gate…', mode: 'gate', fields: [{ name: 'p0', label: 'Gate (0–1)', value: '0.2' }, { name: 'p1', label: 'Smoothing (windows)', value: '0' }] },
  { label: 'Invert…', mode: 'invert', fields: [{ name: 'p0', label: 'Gate (0–<mirror)', value: '0' }, { name: 'p1', label: 'Mirror — reflect around this (0.5 flips a 0–1 curve)', value: '0.5' }] },
  { label: 'Limit…', mode: 'limit', fields: [{ name: 'p0', label: 'Limit (threshold–1)', value: '0.7' }, { name: 'p1', label: 'Threshold (0–limit)', value: '0.5' }] },
  { label: 'Ducked…', mode: 'ducked', fields: [{ name: 'p0', label: 'Gate (0–1)', value: '0.3' }, { name: 'p1', label: 'Threshold (0–1)', value: '0.5' }] },
];

// ---- Y-axis view state (display only) ---------------------------------------
// How an envelope's value axis is DRAWN: 'lin' | 'log' scale, and which bounds
// the axis spans — 'range' (the envelope's own rule: 0–1 / param range /
// auto-fit), 'fit' (the data, padded), or a {min,max} the user typed. A CDP
// frequency envelope often lives in a sliver of a huge parameter range (a
// 110–880Hz harmonic series over a 20–20k cutoff), where the full-range linear
// view is a flat line at the bottom; these views fix the DISPLAY without ever
// touching the envelope's stored values. Module-level so a reopened editor
// keeps the views you set up.
const yViews = new Map();   // envelope id → { scale, bounds }
const yView = (id) => yViews.get(id) || { scale: 'lin', bounds: 'range' };

// At most one full-screen editor is open at a time; the live instance publishes
// itself to active-view.js so the app's bottom transport bar and the spacebar
// drive its audio rather than the patch's Output.
//
// envelopes: [{ id, nodeId, nodeLabel, paramLabel, range, get, set, onChange }]
//   range: {min,max} | (() => {min,max}) | null   (null = auto-fit to the data)
//   get()/set(env): the same accessors the inline editor uses — an env is
//   { vnorm, tnorm, tunit?, text }, text being newline-joined "time value" pairs.
// sounds: [{ id, label, getWav }]   candidate backdrops, in patch order.
// onExtract(wav, {windowMs, dataReduce}) => Promise<[[tSec, v0..1],…]> | null
//   extract a sound's amplitude envelope (real seconds, normalised value).
//   Supplied by the patcher (CDP `envel extract`); absent → no ⇩ Extract button.
// onPitch(wav) => Promise<[[tSec, Hz],…]> | null
//   extract a sound's pitch contour (real seconds, real Hz; [] when unpitched).
//   Supplied by the patcher (CDP `repitch getpitch`); absent → no ♪ Pitch button.
// onRender() => Promise<Uint8Array | null>
//   render the patch's Output with the current envelope state and return the WAV
//   (the patcher reuses its cached result when nothing changed). When supplied,
//   the ▶ transport renders & auditions the Output while the stage keeps showing
//   whichever underlay the user chose — the render refreshes the nodes' cached
//   audio, so their picker entries (including any Output) serve the fresh result.
//   Absent → ▶ plays the selected backdrop instead.
let live = null;   // the open instance, so a second open replaces rather than stacks

export function openBpfEditor({ envelopes = [], sounds = [], focusId = null, player, audioCtx, onExtract = null, onPitch = null, onRender = null }) {
  if (!envelopes.length) return null;
  // Two of these stacked would fight over the keyboard and leave an orphan
  // overlay behind the one you can see; re-opening replaces.
  live?.close();

  // ---- envelope state -------------------------------------------------------
  let activeId = envelopes.some((e) => e.id === focusId) ? focusId : envelopes[0].id;
  const shown = new Set(envelopes.map((e) => e.id));   // drawn (active one always is)
  const entryOf = (id) => envelopes.find((e) => e.id === id) || null;
  const active = () => entryOf(activeId);
  const envOf = (entry) => entry?.get() || { vnorm: true, tnorm: true, text: '' };
  const ptsOf = (entry) => parseBrk(envOf(entry).text);
  const rangeOf = (entry) => {
    const r = entry && (typeof entry.range === 'function' ? entry.range() : entry.range);
    return r && Number.isFinite(r.min) && Number.isFinite(r.max) ? r : null;
  };
  const spanOf = (r) => (r.max - r.min) || 1;
  const valState = (entry) => (axisFlags(envOf(entry)).vnorm ? 'norm' : 'real');
  const timeState = (entry) => { const f = axisFlags(envOf(entry)); return f.tnorm ? 'norm' : (f.tunit === 'beat' ? 'beat' : 'sec'); };
  let gridBeats = 0.25;   // beat-grid subdivision (1/16 note); 0 = off

  // ---- backdrop state -------------------------------------------------------
  // The stage draws over a "backdrop" sound, chosen in the picker and left alone
  // by everything else. The picker lists every node holding audio (each entry's
  // getWav reads the node live) — a patch can have several Outputs, and after a
  // ▶ render the shown entry is re-read, so a selected node whose audio the
  // render refreshed (an Output, a mid-chain result) updates on the stage.
  let soundIdx = 0;
  let curWav = null, audioBuffer = null;
  let channels = [], pyramids = [];
  let sampleRate = 44100, length = 88200, numChannels = 1, dur = 2;
  let viewport = fit({ startSample: 0, endSample: length, sampleRate, totalSamples: length }, length);
  let renderBusy = false;   // an Output render is in flight (guards concurrent cdp use)
  // What ▶ actually plays — the rendered Output when onRender is wired, the shown
  // backdrop otherwise. Kept apart from the backdrop so auditioning never has to
  // change what's on the stage; the playhead maps through real seconds either way.
  let playWav = null, playBuffer = null, playRate = 44100, playLen = 0;
  let renderedWav = null, renderedBuffer = null, renderedRate = 44100, renderedLen = 0;   // decoded render, reused between plays

  // ---- view state -----------------------------------------------------------
  let dpr = devicePixelRatio || 1;
  let cssW = 1, cssH = 1;
  let closed = false, started = false;
  let hoverX = null, hoverY = null;
  let cursorSec = 0;                       // play-from position
  let playing = false, playSample = 0, loopOn = false, rafPlay = 0;
  let interacting = false, resumeTimer = 0;
  let { ink: INK, paper: PAPER } = themeColors();

  // ---- DOM ------------------------------------------------------------------
  const mkBtn = (txt, title, onclick) => {
    const b = el('button', { type: 'button', textContent: txt, title });
    b.addEventListener('click', () => { onclick(); b.blur(); });
    return b;
  };

  const soundSel = el('select', { class: 'bpx-sound' });
  if (!sounds.length) soundSel.append(el('option', { value: '-1', textContent: '(no sounds in patch)' }));
  sounds.forEach((s, i) => soundSel.append(el('option', { value: String(i), textContent: s.label })));
  soundSel.value = sounds.length ? '0' : '-1';
  soundSel.disabled = !sounds.length;
  // Changing the underlay only stops playback when the backdrop itself is what's
  // playing (no onRender); an Output audition keeps rolling — its playhead is in
  // real seconds, meaningful over any underlay.
  soundSel.addEventListener('change', () => { if (!onRender && transportPlaying()) player.stop(); loadSound(+soundSel.value); });

  const fitBtn = mkBtn('⤢ Fit', 'Fit the whole sound', () => setViewport(fit(viewport, length)));
  const zoomOutBtn = mkBtn('−', 'Zoom out', () => zoomCentered(1 / 1.4));
  const zoomInBtn = mkBtn('+', 'Zoom in', () => zoomCentered(1.4));
  const playBtn = mkBtn('▶', onRender
    ? 'Render the Output with the current envelopes, then play it (Space)'
    : 'Play / Stop (Space)', () => togglePlay());
  const loopBtn = mkBtn('⟳', 'Loop playback', () => {
    loopOn = !loopOn; loopBtn.classList.toggle('on', loopOn);
    if (transportPlaying()) player.setLoop(loopOn);
  });

  // Value (y) and time (x) axis toggles for the ACTIVE envelope — the same two
  // controls as the inline editor, converting the points losslessly.
  const TORDER = ['norm', 'sec', 'beat'];
  const yBtn = el('button', { type: 'button', class: 'bpx-axis' });
  const xBtn = el('button', { type: 'button', class: 'bpx-axis' });
  yBtn.addEventListener('click', () => {
    const e = active(); if (!e) return;
    const from = valState(e), to = from === 'norm' ? 'real' : 'norm';
    const np = ptsOf(e).map(([x, y]) => [x, vFromReal(e, to, vToReal(e, from, y))]);
    const f = axisFlags(envOf(e));
    e.set({ vnorm: to === 'norm', tnorm: f.tnorm, tunit: f.tunit, text: fmtPts(np) });
    e.onChange?.(); syncAxisBtns(); paint(); yBtn.blur();
  });
  xBtn.addEventListener('click', () => {
    const e = active(); if (!e) return;
    const from = timeState(e), to = TORDER[(TORDER.indexOf(from) + 1) % TORDER.length];
    const np = ptsOf(e).map(([x, y]) => [tFromSec(to, tToSec(from, x, e), e), y]);
    const f = axisFlags(envOf(e));
    e.set({ vnorm: f.vnorm, tnorm: to === 'norm', tunit: to === 'beat' ? 'beat' : undefined, text: fmtPts(np) });
    e.onChange?.(); syncAxisBtns(); paint(); xBtn.blur();
  });

  // Y-axis VIEW controls for the active envelope (display only — the stored
  // values never change): linear/log scale, and what the axis spans.
  const setYView = (id, patch) => { yViews.set(id, { ...yView(id), ...patch }); syncAxisBtns(); paint(); };
  const yScaleBtn = el('button', { type: 'button', class: 'bpx-axis' });
  yScaleBtn.addEventListener('click', () => {
    const e = active(); if (!e) return;
    setYView(e.id, { scale: isLog(e) ? 'lin' : 'log' });
    yScaleBtn.blur();
  });
  const yRangeBtn = el('button', { type: 'button', class: 'bpx-axis' });
  dropdown(yRangeBtn, () => {
    const e = active(); if (!e) return [];
    const w = yView(e.id);
    const mark = (on, s) => (on ? `● ${s}` : `○ ${s}`);
    return [
      { label: mark(w.bounds === 'range', 'Full range'), action: () => setYView(e.id, { bounds: 'range' }) },
      { label: mark(w.bounds === 'fit', 'Fit to data'), action: () => setYView(e.id, { bounds: 'fit' }) },
      { label: mark(typeof w.bounds === 'object', 'Custom…'), action: () => customYRange(e) },
    ];
  });
  async function customYRange(e) {
    const b = viewBounds(e);
    const res = await gemFields('Value axis range <span style="opacity:.6">(display only)</span>',
      [{ name: 'min', label: 'Min', value: num(b.v0) }, { name: 'max', label: 'Max', value: num(b.v1) }], { ok: 'Set' });
    if (!res) return;
    const min = Number(res.min), max = Number(res.max);
    if (!Number.isFinite(min) || !Number.isFinite(max) || !(max > min)) { log('y range: needs max > min'); return; }
    setYView(e.id, { bounds: { min, max } });
  }

  const gridSel = el('select', { class: 'bpx-grid' });
  for (const [lbl, val] of [['1/4', 1], ['1/8', 0.5], ['1/16', 0.25], ['1/32', 0.125], ['grid off', 0]])
    gridSel.append(el('option', { value: String(val), textContent: lbl, selected: val === gridBeats }));
  gridSel.addEventListener('change', () => { gridBeats = +gridSel.value; paint(); });

  // Presets are authored normalised on both axes, then mapped into the active
  // envelope's current value/time states (as the inline editor does).
  const presetBtn = presetMenu(
    [['ramp ↑', 'ramp-up'], ['ramp ↓', 'ramp-down'], ['arch', 'arch'], ['V', 'vee']],
    (shape) => {
      const e = active(); if (!e) return;
      const base = parseBrk(BRK_PRESETS[shape] || '0 0.5\n1 0.5');
      writePts(e, base.map(([x, y]) => [tFromSec(timeState(e), tToSec('norm', x, e), e), vFromReal(e, valState(e), vToReal(e, 'norm', y))]));
    },
  );
  const editBtn = textEditButton({
    title: 'Breakpoint table',
    get: () => envOf(active()).text || '',
    apply: (text) => {
      const e = active(); if (!e) return;
      clearSel();   // a retyped table renumbers the points
      const f = axisFlags(envOf(e));
      e.set({ vnorm: f.vnorm, tnorm: f.tnorm, tunit: f.tunit, text });
      e.onChange?.(); paint();
    },
    preview: (cvs) => plotEnvelope(cvs, envOf(active()).text || ''),
    className: '',
    tip: 'Edit the active envelope’s table in the code editor',
  });
  // Draw tool: when on, dragging across the stage draws the active envelope
  // freehand (pencil) instead of moving individual points. A toggle, so the
  // default remains point-editing.
  let drawMode = false;
  const drawBtn = el('button', { type: 'button', textContent: '✏ Draw',
    title: 'Draw tool: drag across the stage to draw the active envelope freehand — or hold Alt to draw without switching modes' });
  drawBtn.addEventListener('click', () => {
    drawMode = !drawMode;
    drawBtn.classList.toggle('on', drawMode);
    syncCursor();
    drawBtn.blur();
    paint();   // handles show only in edit mode
  });
  // Lift a contour from the backdrop sound into the active envelope. Amplitude
  // (⇩ Extract, 0–1 normalised) and pitch (♪ Pitch, real Hz) each only appear
  // when the patcher wired up its callback.
  let extractBusy = false;
  const extractBtn = onExtract
    ? el('button', { type: 'button', textContent: '⇩ Extract',
        title: 'Extract the backdrop sound’s amplitude envelope into the active envelope' })
    : null;
  if (extractBtn) extractBtn.addEventListener('click', () => { extractAmplitude(); extractBtn.blur(); });
  const pitchBtn = onPitch
    ? el('button', { type: 'button', textContent: '♪ Pitch',
        title: 'Extract the backdrop sound’s pitch contour (Hz) into the active envelope' })
    : null;
  if (pitchBtn) pitchBtn.addEventListener('click', () => { extractPitch(); pitchBtn.blur(); });

  // ⤳ Warp: reshape the active envelope in place (no backdrop needed). A
  // dropdown of warp modes; each item applies the transform, live-previewing
  // behind its parameter dialog where the mode has one.
  const warpBtn = el('button', { type: 'button', textContent: '⤳ Warp ▾',
    title: 'Transform the active envelope’s shape (normalise, invert, gate, …)' });
  dropdown(warpBtn, () => WARP_MODES.map((m) =>
    m.sep ? { sep: true } : { label: m.label, action: () => applyWarp(m.mode, m.fields || null) }));

  const closeBtn = el('button', { class: 'bpx-btn', type: 'button', textContent: '×', title: 'Close (Esc)' });

  const toolbar = el('div', { class: 'bpx-toolbar' },
    el('span', { class: 'bpx-grp' }, soundSel),
    el('span', { class: 'bpx-grp' }, fitBtn, zoomOutBtn, zoomInBtn),
    el('span', { class: 'bpx-grp' }, playBtn, loopBtn),
    el('span', { class: 'bpx-grp' }, yBtn, yScaleBtn, yRangeBtn, xBtn, gridSel),
    el('span', { class: 'bpx-grp' }, drawBtn, presetBtn, editBtn, extractBtn, pitchBtn, warpBtn),
    el('span', { class: 'bpx-spacer' }),
    closeBtn,
  );

  const side = el('div', { class: 'bpx-side' });
  const ruler = el('canvas', { class: 'bpx-ruler' });
  const stageCanvas = el('canvas', { class: 'bpx-canvas' });
  const stage = el('div', { class: 'bpx-stage' }, stageCanvas);
  const readout = el('span', { class: 'bpx-readout' });
  const statusbar = el('div', { class: 'bpx-statusbar' }, readout);
  const main = el('div', { class: 'bpx-main' }, ruler, stage);
  const body = el('div', { class: 'bpx-body' }, side, main);
  const root = el('div', { class: 'bpx' }, toolbar, body, statusbar);
  document.body.appendChild(root);
  const soundGem = gemSelect(soundSel);   // .sync() reflects programmatic value changes
  const gridTrigger = gemSelect(gridSel).trigger;
  gridTrigger.setAttribute('data-tip', 'Beat-grid subdivision (beat mode) — drag snaps to it, hold Alt to drag freely');

  const ctx = stageCanvas.getContext('2d');
  const rulerCtx = ruler.getContext('2d');

  // ---- sidebar --------------------------------------------------------------
  // One row per envelope, grouped under its node. The row is the activate
  // target; the ● / ○ button toggles whether an inactive envelope is drawn.
  function buildSide() {
    side.textContent = '';
    side.append(el('div', { class: 'bpx-side-title', textContent: 'ENVELOPES' }));
    let lastNode = null;
    for (const e of envelopes) {
      // Group by node id, not label — two nodes of the same effect share a label.
      if (e.nodeId !== lastNode) {
        side.append(el('div', { class: 'bpx-group', textContent: e.nodeLabel }));
        lastNode = e.nodeId;
      }
      const eye = el('button', { type: 'button', class: 'bpx-eye', textContent: shown.has(e.id) ? '●' : '○' });
      eye.setAttribute('data-tip', 'Show or hide this envelope on the stage');
      const row = el('div', { class: 'bpx-env', 'data-id': e.id },
        eye, el('span', { class: 'bpx-env-label', textContent: e.paramLabel }));
      eye.addEventListener('click', (ev) => {
        ev.stopPropagation();
        if (e.id === activeId) return;             // the active curve is always drawn
        if (shown.has(e.id)) shown.delete(e.id); else shown.add(e.id);
        eye.textContent = shown.has(e.id) ? '●' : '○';
        paint();
      });
      row.addEventListener('click', () => setActive(e.id));
      side.append(row);
    }
    syncSide();
  }
  function syncSide() {
    for (const row of side.querySelectorAll('.bpx-env'))
      row.classList.toggle('on', row.dataset.id === activeId);
    for (const e of envelopes) {
      const eye = side.querySelector(`.bpx-env[data-id="${CSS.escape(e.id)}"] .bpx-eye`);
      if (eye) { eye.textContent = shown.has(e.id) ? '●' : '○'; eye.disabled = e.id === activeId; }
    }
  }
  function setActive(id) {
    if (!entryOf(id) || id === activeId) return;
    activeId = id;
    shown.add(id);
    clearSel();   // indices belong to the previous envelope
    syncSide(); syncAxisBtns(); paint();
  }

  // ---- axis conversion (mirrors graph.js envToBrk / the inline editor) -------
  const vToReal = (e, st, y) => { const r = rangeOf(e); return st === 'real' ? y : (r ? r.min + y * spanOf(r) : y); };
  const vFromReal = (e, st, v) => { const r = rangeOf(e); return st === 'real' ? v : (r ? clamp((v - r.min) / spanOf(r), 0, 1) : clamp(v, 0, 1)); };
  // A normalised (0–1) envelope is stretched over the length the runner resolves
  // it against. An entry may give that itself (entry.normDur(): a generator's own
  // length, which for synfilt is its data's last time, not the rendered sound with
  // its filter ring-out); otherwise it is the backdrop's length.
  const normDurOf = (e) => { const d = e?.normDur?.(); return d > 0 ? d : (dur || 1); };
  const tToSec = (st, x, e) => (st === 'norm' ? x * normDurOf(e) : st === 'beat' ? beatsToSec(x) : x);
  const tFromSec = (st, s, e) => (st === 'norm' ? s / normDurOf(e) : st === 'beat' ? secToBeats(s) : s);
  // The time axis's extent in an envelope's own units. Normalised time stops at 1
  // (the end of what it resolves against) even when the backdrop runs longer.
  const tAxisExtent = (e, st = timeState(e)) => {
    const x = tFromSec(st, dur, e) || 1;
    return st === 'norm' ? Math.min(1, x) : x;
  };

  // An envelope's value bounds — normalised 0–1, else its parameter range, else
  // auto-fitted to the data (matching the inline editor's bounds()).
  function vBounds(entry) {
    if (valState(entry) === 'norm') return { v0: 0, v1: 1 };
    const r = rangeOf(entry);
    if (r) return { v0: r.min, v1: r.max };
    const vs = ptsOf(entry).map((q) => q[1]);
    let v0 = Math.min(0, ...vs), v1 = Math.max(1e-6, ...vs);
    if (v1 - v0 < 1e-6) { v0 -= 0.5; v1 += 0.5; }
    return { v0, v1 };
  }

  // The bounds the axis actually SHOWS — vBounds unless this envelope's view
  // overrides them (fit-to-data, or a typed min–max). Fit pads a little so the
  // extremes aren't glued to the stage edges; on a log axis the padding is
  // multiplicative, keeping a positive floor positive.
  function viewBounds(entry) {
    const w = yView(entry.id);
    if (w.bounds === 'fit') {
      const vs = ptsOf(entry).map((q) => q[1]);
      if (vs.length) {
        const lo = Math.min(...vs), hi = Math.max(...vs);
        if (isLog(entry) && lo > 0) return { v0: lo / 1.1, v1: hi * 1.1 };
        const pad = (hi - lo) * 0.05 || Math.abs(hi || 1) * 0.05;
        return { v0: lo - pad, v1: hi + pad };
      }
    } else if (typeof w.bounds === 'object') {
      return { v0: w.bounds.min, v1: w.bounds.max };
    }
    return vBounds(entry);
  }
  const isLog = (entry) => entry && yView(entry.id).scale === 'log';
  // Value ↔ axis-fraction mapping for an envelope (frac 0 = bottom). Log goes
  // through ln; a non-positive floor is clamped to a thousandth of the top so a
  // 0-based range (or a stray 0 point) still lands on the axis instead of -∞.
  function yScaleOf(entry) {
    const { v0, v1 } = viewBounds(entry);
    if (!isLog(entry)) {
      const span = (v1 - v0) || 1;
      return { v0, v1, frac: (v) => (v - v0) / span, val: (f) => v0 + f * span };
    }
    const hi = v1 > 0 ? v1 : 1;
    const lo = v0 > 0 ? Math.min(v0, hi / 1.001) : hi / 1000;
    const l0 = Math.log(lo), ls = Math.log(hi / lo) || 1;
    return { v0: lo, v1: hi, frac: (v) => (Math.log(Math.max(v, lo * 1e-6)) - l0) / ls, val: (f) => Math.exp(l0 + f * ls) };
  }

  // Screen mapping. X is real seconds of the backdrop through the shared
  // viewport, so the waveform and every curve register on one ruler; Y is each
  // envelope's own value space over the padded stage height.
  const secToX = (s) => sampleToX(viewport, s * sampleRate, cssW);
  const xToSec = (x) => xToSample(viewport, x, cssW) / sampleRate;
  const ptX = (entry, t) => secToX(tToSec(timeState(entry), t, entry));
  const yFrac = (y) => 1 - clamp((y - PAD_Y) / Math.max(1, cssH - 2 * PAD_Y), 0, 1);
  const ptY = (entry, v) => PAD_Y + (1 - clamp(yScaleOf(entry).frac(v), 0, 1)) * Math.max(1, cssH - 2 * PAD_Y);
  const yToVal = (entry, y) => yScaleOf(entry).val(yFrac(y));

  // ---- selection ------------------------------------------------------------
  // Marquee-selected point INDICES of the active envelope. Any edit that can
  // renumber or replace the points clears it (writePts does, unless the group
  // drag — which owns the indices — says otherwise); the axis toggles keep it,
  // since they remap values without touching point identity.
  const sel = new Set();
  const clearSel = () => { sel.clear(); };

  // Commit points to an envelope: write-through exactly as the inline editor
  // does, so markDirty()/persist and the node's own graph stay in step.
  function writePts(entry, ps, { keepSel = false } = {}) {
    if (!keepSel) clearSel();
    const f = axisFlags(envOf(entry));
    entry.set({ vnorm: f.vnorm, tnorm: f.tnorm, tunit: f.tunit, text: fmtPts(ps) });
    entry.onChange?.();
    paint();
  }

  // Remove the selected points — endpoints stay, they define the span.
  function deleteSelected() {
    const e = active();
    if (!e || !sel.size) return;
    const ps = ptsOf(e);
    const kept = ps.filter((_, i) => !sel.has(i) || i === 0 || i === ps.length - 1);
    if (kept.length === ps.length || kept.length < 2) return;
    const n = ps.length - kept.length;
    writePts(e, kept);
    log(`deleted ${n} point${n === 1 ? '' : 's'} from ${e.paramLabel}`);
  }

  // Lift a contour from the backdrop into the active envelope. Both amplitude and
  // pitch come back in REAL SECONDS, so the time axis is set to seconds; `vnorm`
  // differs by kind (amplitude is 0–1 → normalised; pitch is real Hz → real
  // values). The user can flip the axes afterwards (lossless). `run()` returns
  // the points, `vnorm` how to store them, `label` names the source op for logs,
  // `btn`/`busyText` show progress on the button while both are disabled.
  async function runExtract({ run, vnorm, label, btn, busyText }) {
    if (extractBusy) return;
    const e = active();
    if (!e) return;
    if (!curWav) { log(`${label}: pick a backdrop sound first`); return; }
    extractBusy = true;
    const btns = [extractBtn, pitchBtn].filter(Boolean);
    const saved = btns.map((b) => b.textContent);   // capture BEFORE the busy label
    syncToolEnabled();   // greys extract/pitch/warp while this runs
    btn.textContent = busyText;
    try {
      const pts = await run();
      if (!pts || pts.length < 2) { log(`${label}: no ${label} found in "${sounds[soundIdx]?.label || 'sound'}"`); return; }
      clearSel();   // wholesale replacement — old indices are meaningless
      e.set({ vnorm, tnorm: false, tunit: undefined, text: fmtPts(pts) });
      e.onChange?.();
      syncAxisBtns(); paint();
      log(`${label}: ${pts.length} points from "${sounds[soundIdx]?.label || 'sound'}" → ${e.paramLabel}`);
    } catch (err) {
      log(`${label} failed: ` + (err?.message || err));
    } finally {
      extractBusy = false;
      btns.forEach((b, i) => { b.textContent = saved[i]; });
      syncToolEnabled();
    }
  }

  // Amplitude envelope (CDP `envel extract`) → 0–1 normalised. A window-size /
  // thinning prompt keeps the toolbar uncluttered while exposing the two controls
  // that matter (window tracks transients, thinning trades points for accuracy).
  async function extractAmplitude() {
    if (!onExtract || extractBusy || renderBusy || !active()) return;
    if (!curWav) { log('extract: pick a backdrop sound first'); return; }
    const res = await gemFields('Extract amplitude envelope',
      [{ name: 'w', label: 'Window (ms)', value: '15' }, { name: 'd', label: 'Thin (0–1)', value: '0.05' }], { ok: 'Extract' });
    if (!res) return;
    const windowMs = Math.max(5, Number(res.w) || 15);
    const dataReduce = res.d === '' || res.d == null ? null : clamp(Number(res.d) || 0, 0, 1);
    await runExtract({ run: () => onExtract(curWav, { windowMs, dataReduce }), vnorm: true, label: 'extract', btn: extractBtn, busyText: 'Extracting…' });
  }

  // Pitch contour (CDP `repitch getpitch`) → real Hz. Stored as real values, so
  // it's meaningful on a frequency-unit target (a filter cutoff, a transpose).
  // Unpitched material tracks nothing — runExtract reports "no pitch found".
  async function extractPitch() {
    if (!onPitch || extractBusy || renderBusy || !active()) return;
    if (!curWav) { log('pitch: pick a backdrop sound first'); return; }
    await runExtract({ run: () => onPitch(curWav), vnorm: false, label: 'pitch', btn: pitchBtn, busyText: 'Tracking…' });
  }

  // Reshape the active envelope in place with data/bpf-warp.js. Unlike
  // extraction this needs no backdrop or CDP — it's a pure, synchronous
  // transform of the points already there, so the time axis and value state
  // survive untouched, and a mode with parameters live-previews on the stage
  // while its dialog is open (Cancel restores the original).
  //
  // The warps work on 0–1 fractions of the value range, so real values pivot
  // through the parameter's range (or the data's own extent when there is
  // none): "normalise" means "sweep up to the range's top", "invert" mirrors
  // within the range, and so on — the same pivot the y-axis toggles use.
  async function applyWarp(mode, fields) {
    const e = active();
    if (!e) return;
    const pts = ptsOf(e);
    if (pts.length < 2) { log('warp: draw or extract an envelope first'); return; }
    const r = rangeOf(e);
    const vs = pts.map((q) => q[1]);
    const isNorm = valState(e) === 'norm';
    const lo = isNorm ? 0 : r ? r.min : Math.min(0, ...vs);
    const hi = isNorm ? 1 : r ? r.max : Math.max(1, ...vs);
    const vspan = (hi - lo) || 1;
    const unitPts = pts.map(([t, v]) => [t, clamp((v - lo) / vspan, 0, 1)]);
    const f = axisFlags(envOf(e));
    const original = envOf(e).text;
    const write = (text) => {
      clearSel();   // warps renumber the points
      e.set({ vnorm: f.vnorm, tnorm: f.tnorm, tunit: f.tunit, text });
      e.onChange?.(); paint();
    };
    // Always from unitPts (frozen above), so repeated previews never compound.
    const apply = (params) => fmtPts(warpPoints(unitPts, mode, params).map(([t, v]) => [t, lo + v * vspan]));
    if (!fields) {
      write(apply([]));
      log(`warp ${mode} → ${e.paramLabel}`);
      return;
    }
    const preview = (vals) => {
      const params = fields.map((fl) => Number(vals[fl.name]));
      if (params.some((v) => !Number.isFinite(v))) return;
      try { write(apply(params)); } catch {}
    };
    preview(Object.fromEntries(fields.map((fl) => [fl.name, fl.value])));   // show the defaults immediately
    const res = await gemFields(`Warp — ${mode} <span style="opacity:.6">(previews live)</span>`, fields, { ok: 'Apply', onInput: preview });
    if (!res) { write(original); return; }                                  // cancelled — put it back
    const params = fields.map((fl) => Number(res[fl.name]));
    if (params.some((v) => !Number.isFinite(v))) { write(original); log('warp: invalid parameter'); return; }
    try {
      write(apply(params));
      log(`warp ${mode} → ${e.paramLabel}`);
    } catch (err) {
      write(original);
      log(`warp ${mode} failed: ` + (err?.message || err));
    }
  }

  // ---- backdrop loading -----------------------------------------------------
  // Nothing is transferred (the pyramid and the AudioBuffer are built here), so
  // the decoded channel data stays valid for the life of the view.
  // `preserveView` keeps the current zoom/scroll when the new sound has the same
  // length (a re-rendered Output of the same duration) instead of refitting.
  function applyBackdrop(wav, { preserveView = false } = {}) {
    const oldLen = length;
    if (!wav) {
      curWav = null; audioBuffer = null; channels = []; pyramids = [];
      sampleRate = 44100; numChannels = 1; length = sampleRate * 2;
    } else {
      try {
        const d = decodeAudio(wav);
        sampleRate = d.sampleRate; length = d.length; numChannels = d.numChannels;
        channels = d.channelData;
        pyramids = channels.map((c) => buildPyramid(c));
        audioBuffer = audioCtx.createBuffer(numChannels, length, sampleRate);
        for (let c = 0; c < numChannels; c++) audioBuffer.copyToChannel(channels[c], c);
        curWav = wav;
      } catch {
        curWav = null; audioBuffer = null; channels = []; pyramids = [];
        sampleRate = 44100; numChannels = 1; length = sampleRate * 2;
      }
    }
    dur = length / sampleRate;
    peakCache = null; peakKey = '';   // invalidate the peak cache for the new sound
    viewport = (preserveView && length === oldLen)
      ? clampViewport(viewport, length)
      : fit({ startSample: 0, endSample: length, sampleRate, totalSamples: length }, length);
    // Play means "render the Output" when onRender is wired, so it stays enabled
    // even with no backdrop; without onRender it plays the backdrop, so it needs one.
    playBtn.disabled = onRender ? false : !curWav;
    loopBtn.disabled = onRender ? false : !curWav;
    syncToolEnabled();
    cursorSec = 0;
    syncAxisBtns();   // the x-axis tooltip quotes the duration
    paint();
  }
  // Enable/disable the analysis tools for the current state. Extract/Pitch need
  // a backdrop to analyse and are blocked while a render or another analysis is
  // running (they share the one CDP instance); Warp is pure JS on the envelope
  // alone, so it's never gated. Kept as a function so it can be re-run after a
  // render clears renderBusy — the backdrop swap happens mid-render, so an
  // inline disable there would stick.
  function syncToolEnabled() {
    for (const b of [extractBtn, pitchBtn]) if (b) b.disabled = !curWav || extractBusy || renderBusy;
  }
  function loadSound(idx) {
    soundIdx = idx;
    const s = sounds[idx];
    applyBackdrop(s ? s.getWav() : null);
    soundGem?.sync?.();   // keep the skinned dropdown label in step
  }

  // ---- viewport -------------------------------------------------------------
  function setViewport(vp) { viewport = vp; paint(); }
  function zoomCentered(factor) {
    setViewport(zoomAt(viewport, (viewport.startSample + viewport.endSample) / 2, factor, length));
  }

  // ---- sizing ---------------------------------------------------------------
  function measure() {
    const r = stage.getBoundingClientRect();
    cssW = Math.max(1, Math.round(r.width));
    cssH = Math.max(1, Math.round(r.height));
  }
  function sizeCanvas() {
    stageCanvas.style.width = cssW + 'px';
    stageCanvas.style.height = cssH + 'px';
    stageCanvas.width = Math.round(cssW * dpr);
    stageCanvas.height = Math.round(cssH * dpr);
    ruler.style.width = cssW + 'px';
    ruler.style.height = RULER_H + 'px';
    ruler.width = Math.round(cssW * dpr);
    ruler.height = Math.round(RULER_H * dpr);
  }

  // ---- paint ----------------------------------------------------------------
  function paint() {
    if (closed || !started) return;
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    ctx.fillStyle = PAPER;
    ctx.fillRect(0, 0, cssW, cssH);
    drawWaveform();
    drawBeatGrid();
    // Faint reference curves first, so the active one is never hidden by them.
    for (const e of envelopes) if (e.id !== activeId && shown.has(e.id)) drawCurve(e, false);
    const a = active();
    if (a) { drawCurve(a, true); drawValueAxis(a); }
    drawPlayhead();
    if (drag === 'select' && moved) {   // the marquee in progress
      ctx.save();
      ctx.setLineDash([4, 3]);
      ctx.strokeStyle = INK; ctx.lineWidth = 1;
      ctx.strokeRect(Math.min(downX, marqX) + 0.5, Math.min(downY, marqY) + 0.5,
        Math.abs(marqX - downX), Math.abs(marqY - downY));
      ctx.restore();
    }
    ctx.strokeStyle = INK; ctx.lineWidth = 1;
    ctx.strokeRect(0.5, 0.5, cssW - 1, cssH - 1);
    if (hoverX != null && !drag) drawCrosshair();
    drawRuler();
  }

  // Per-column peaks, cached against the view they were computed for: dragging a
  // point repaints every frame without moving the viewport, and rescanning the
  // pyramid for an identical backdrop each time is pure waste.
  let peakCache = null, peakKey = '';
  function peaks() {
    const key = `${soundIdx}|${cssW}|${viewport.startSample}|${viewport.endSample}`;
    if (peakKey !== key || !peakCache) {
      peakKey = key;
      peakCache = channels.map((c, i) => peaksForViewport(c, pyramids[i], viewport, cssW));
    }
    return peakCache;
  }

  // The backdrop: per-channel zero line + min/max bars from the peak pyramid,
  // held back in contrast so the curves stay legible over it.
  function drawWaveform() {
    ctx.fillStyle = INK;
    for (let c = 0; c < numChannels; c++)
      ctx.fillRect(0, Math.round(laneRect(c, cssH, numChannels).mid), cssW, 1);
    if (!channels.length) return;
    const cols = peaks();
    ctx.save();
    ctx.globalAlpha = 0.45;
    ctx.fillStyle = INK;
    for (let c = 0; c < numChannels; c++) {
      const lr = laneRect(c, cssH, numChannels);
      const { min, max } = cols[c];
      const half = (lr.height / 2) * 0.92;
      for (let x = 0; x < cssW; x++) {
        const y0 = lr.mid - max[x] * half, y1 = lr.mid - min[x] * half;
        ctx.fillRect(x, y0, 1, Math.max(1, y1 - y0));
      }
    }
    ctx.restore();
  }

  // Vertical gridlines per beat (accented per bar, assuming 4/4) plus the
  // chosen subdivision — only while the active envelope is on the beat axis,
  // and only when the lines wouldn't pack tighter than ~4px.
  function drawBeatGrid() {
    const a = active();
    if (!a || timeState(a) !== 'beat') return;
    const spb = 60 / getBpm();
    const t0 = xToSec(0), t1 = xToSec(cssW);
    const pxPerBeat = (spb / Math.max(1e-9, t1 - t0)) * cssW;
    ctx.save();
    ctx.fillStyle = INK;
    if (gridBeats > 0 && pxPerBeat * gridBeats >= 4) {
      ctx.globalAlpha = 0.12;
      for (let b = Math.floor(t0 / spb / gridBeats) * gridBeats; b * spb <= t1; b += gridBeats)
        if (b >= 0 && Math.abs(b - Math.round(b)) > 1e-6) ctx.fillRect(Math.round(secToX(b * spb)), 0, 1, cssH);
    }
    if (pxPerBeat >= 4) {
      for (let b = Math.max(0, Math.floor(t0 / spb)); b * spb <= t1; b++) {
        ctx.globalAlpha = b % 4 === 0 ? 0.34 : 0.18;
        ctx.fillRect(Math.round(secToX(b * spb)), 0, 1, cssH);
      }
    }
    ctx.restore();
  }

  function curvePoints(entry) {
    return ptsOf(entry).map(([t, v]) => ({ x: ptX(entry, t), y: ptY(entry, v) }));
  }
  function drawCurve(entry, isActive) {
    const pts = curvePoints(entry);
    if (pts.length < 2) return;
    ctx.save();
    if (!isActive) { ctx.globalAlpha = 0.28; ctx.setLineDash([4, 3]); }
    ctx.strokeStyle = INK;
    ctx.lineWidth = isActive ? 2.5 : 1.5;
    ctx.lineJoin = 'round';
    ctx.beginPath();
    pts.forEach((p, i) => (i ? ctx.lineTo(p.x, p.y) : ctx.moveTo(p.x, p.y)));
    ctx.stroke();
    ctx.restore();
    if (!isActive || drawMode) return;   // draw mode hides handles — a freehand curve has too many to grab
    const s = 9;
    pts.forEach((p, i) => {
      ctx.fillStyle = sel.has(i) ? INK : PAPER;   // selected handles fill solid
      ctx.fillRect(p.x - s / 2, p.y - s / 2, s, s);
      ctx.strokeStyle = INK; ctx.lineWidth = 2; ctx.strokeRect(p.x - s / 2, p.y - s / 2, s, s);
    });
  }

  // Small paper-backed ink label, so axis text stays readable over the waveform.
  function labelLeft(text, y) {
    ctx.font = '10px "AtariST", monospace';
    ctx.textAlign = 'left';
    ctx.textBaseline = 'middle';
    const w = ctx.measureText(text).width + 4;
    ctx.fillStyle = PAPER; ctx.fillRect(8, y - 6, w, 12);
    ctx.fillStyle = INK; ctx.fillText(text, 10, y);
  }
  // The active envelope owns the left-hand value axis — the whole point of
  // "one active, the rest ghosted".
  function drawValueAxis(entry) {
    const sc = yScaleOf(entry);
    const ticks = [];
    if (isLog(entry)) {
      // 1–2–5 per decade across the visible span; they bunch toward the top of
      // a log axis, so crowded ones are thinned below.
      for (let d = Math.floor(Math.log10(sc.v0)); d <= Math.ceil(Math.log10(sc.v1)); d++)
        for (const m of [1, 2, 5]) {
          const v = m * 10 ** d;
          if (v >= sc.v0 * 0.999 && v <= sc.v1 * 1.001) ticks.push(v);
        }
    } else {
      const step = niceInterval((sc.v1 - sc.v0) / 4);
      for (let v = Math.ceil(sc.v0 / step) * step; v <= sc.v1 + 1e-9; v += step) ticks.push(v);
    }
    let lastY = Infinity;
    for (const v of ticks) {
      const y = ptY(entry, v);
      if (lastY - y < 13) continue;
      lastY = y;
      ctx.fillStyle = INK; ctx.fillRect(0, Math.round(y), 7, 1);
      labelLeft(fmtVal(v), y);
    }
  }

  function drawPlayhead() {
    const xc = secToX(cursorSec);
    if (xc >= 0 && xc <= cssW) { ctx.fillStyle = INK; ctx.fillRect(Math.round(xc), 0, 1, cssH); }
    if (!playing) return;
    const xp = secToX(playSample / sampleRate);
    if (xp >= 0 && xp <= cssW) { ctx.fillStyle = INK; ctx.fillRect(Math.round(xp) - 1, 0, 2, cssH); }
  }

  function pill(x, y, text, center) {
    ctx.font = '11px "AtariST", monospace';
    ctx.textAlign = 'left';
    ctx.textBaseline = 'top';
    const w = ctx.measureText(text).width + 6, h = 15;
    const px = clamp(center ? x - w / 2 : x, 0, cssW - w);
    const py = clamp(y, 0, cssH - h);
    ctx.fillStyle = PAPER; ctx.fillRect(px, py, w, h);
    ctx.strokeStyle = INK; ctx.lineWidth = 1; ctx.strokeRect(px + 0.5, py + 0.5, w - 1, h - 1);
    ctx.fillStyle = INK; ctx.fillText(text, px + 3, py + 3);
  }
  function drawCrosshair() {
    const hx = Math.round(hoverX) + 0.5, hy = Math.round(hoverY) + 0.5;
    ctx.save();
    ctx.setLineDash([2, 2]); ctx.strokeStyle = INK; ctx.lineWidth = 1;
    ctx.beginPath();
    ctx.moveTo(hx, 0); ctx.lineTo(hx, cssH);
    ctx.moveTo(0, hy); ctx.lineTo(cssW, hy);
    ctx.stroke();
    ctx.restore();
    pill(hoverX, 2, `${xToSec(hoverX).toFixed(3)}s`, true);
    const a = active();
    if (a) pill(14, hoverY - 7, fmtVal(yToVal(a, hoverY)), false);
  }

  function drawRuler() {
    rulerCtx.setTransform(dpr, 0, 0, dpr, 0, 0);
    rulerCtx.fillStyle = PAPER;
    rulerCtx.fillRect(0, 0, cssW, RULER_H);
    rulerCtx.fillStyle = INK;
    const spanSec = (viewport.endSample - viewport.startSample) / sampleRate;
    if (spanSec <= 0) return;
    const major = niceInterval((80 / cssW) * spanSec);   // ~80px between labels
    const minor = major / 5;
    const dec = Math.max(0, -Math.floor(Math.log10(major) + 1e-9));
    rulerCtx.font = '11px "AtariST", monospace';
    rulerCtx.textBaseline = 'top';
    const k0 = Math.floor(viewport.startSample / sampleRate / minor);
    const k1 = Math.ceil(viewport.endSample / sampleRate / minor);
    for (let k = k0; k <= k1; k++) {
      const t = k * minor;
      if (t < 0) continue;
      const x = Math.round(secToX(t));
      if (x < 0 || x > cssW) continue;
      const isMajor = k % 5 === 0;
      const h = isMajor ? 9 : 5;
      rulerCtx.fillRect(x, RULER_H - h, 1, h);
      if (isMajor) rulerCtx.fillText(t.toFixed(dec) + 's', x + 3, 2);
    }
    rulerCtx.fillRect(0, RULER_H - 1, cssW, 1);
    if (hoverX != null && !drag) rulerCtx.fillRect(Math.round(hoverX), 0, 1, RULER_H);
  }

  // ---- toolbar sync ---------------------------------------------------------
  function syncAxisBtns() {
    const e = active();
    if (!e) return;
    const v = valState(e), t = timeState(e), r = rangeOf(e);
    yBtn.textContent = v === 'norm' ? 'y 0–1' : 'y val';
    yBtn.classList.toggle('on', v !== 'norm');
    yBtn.setAttribute('data-tip', v === 'norm'
      ? 'Value axis: normalised 0–1, scaled to the target parameter’s range at run time — click for real values'
      : `Value axis: real values${r ? ` (${fmtVal(r.min)}–${fmtVal(r.max)})` : ''} — click for normalised 0–1`);
    const w = yView(e.id);
    yScaleBtn.textContent = w.scale === 'log' ? 'y LOG' : 'y lin';
    yScaleBtn.classList.toggle('on', w.scale === 'log');
    yScaleBtn.setAttribute('data-tip', w.scale === 'log'
      ? 'Value axis: logarithmic — equal space per octave, a piano-roll view for frequency data (display only) — click for linear'
      : 'Value axis: linear — click for logarithmic (useful for frequency envelopes)');
    const bl = w.bounds === 'range' ? 'full' : w.bounds === 'fit' ? 'fit' : `${fmtVal(w.bounds.min)}–${fmtVal(w.bounds.max)}`;
    yRangeBtn.textContent = `y ${bl} ▾`;
    yRangeBtn.classList.toggle('on', w.bounds !== 'range');
    yRangeBtn.setAttribute('data-tip',
      'What the value axis spans: the full parameter range, a fit to the envelope’s data, or a custom min–max (display only — the values themselves are unchanged)');
    xBtn.textContent = t === 'norm' ? 'x 0–1' : t === 'sec' ? 'x SEC' : 'x BEAT';
    xBtn.classList.toggle('on', t !== 'norm');
    xBtn.setAttribute('data-tip', t === 'norm'
      ? (e?.normDur?.() > 0
        ? `Time axis: normalised 0–1, stretched over this generator’s ${normDurOf(e).toFixed(2)}s — click for seconds`
        : `Time axis: normalised 0–1, stretched over the backdrop’s ${dur.toFixed(2)}s — click for seconds`)
      : t === 'sec' ? 'Time axis: absolute seconds — click for tempo beats'
        : `Time axis: tempo beats (1 beat = a quarter note @ ${getBpm()} BPM) — click for normalised 0–1`);
    gridTrigger.style.display = t === 'beat' ? '' : 'none';
    renderReadout();
  }
  function renderReadout() {
    const e = active();
    const s = sounds[soundIdx];
    const sound = curWav ? `${s ? s.label : 'sound'} · ${dur.toFixed(2)}s` : 'no sound — 2.00s axis';
    const where = hoverX != null && e ? `${xToSec(hoverX).toFixed(3)}s · ${fmtVal(yToVal(e, hoverY))}  ·  ` : '';
    readout.textContent = `${where}${e ? `${e.nodeLabel} · ${e.paramLabel}` : ''}  ·  over ${sound}`;
  }

  // ---- interaction ----------------------------------------------------------
  const markInteracting = () => { interacting = true; clearTimeout(resumeTimer); };
  const scheduleResume = () => { clearTimeout(resumeTimer); resumeTimer = setTimeout(() => { interacting = false; }, 250); };
  const offsetX = (ev) => clamp(ev.clientX - stageCanvas.getBoundingClientRect().left, 0, cssW);
  const offsetY = (ev) => clamp(ev.clientY - stageCanvas.getBoundingClientRect().top, 0, cssH);

  // Nearest handle of the active envelope within `grip` px, or -1.
  function hitHandle(x, y, grip) {
    const e = active(); if (!e) return -1;
    const pts = curvePoints(e);
    let best = -1, bestD = grip;
    pts.forEach((p, i) => { const d = Math.hypot(p.x - x, p.y - y); if (d <= bestD) { bestD = d; best = i; } });
    return best;
  }
  // Nearest drawn-but-inactive envelope whose curve passes within `grip` px.
  function hitCurve(x, y, grip) {
    let best = null, bestD = grip;
    for (const e of envelopes) {
      if (e.id === activeId || !shown.has(e.id)) continue;
      const pts = curvePoints(e);
      for (let i = 1; i < pts.length; i++) {
        const d = segDist(x, y, pts[i - 1], pts[i]);
        if (d < bestD) { bestD = d; best = e.id; }
      }
    }
    return best;
  }
  function segDist(px, py, a, b) {
    const dx = b.x - a.x, dy = b.y - a.y;
    const len2 = dx * dx + dy * dy;
    const t = len2 ? clamp(((px - a.x) * dx + (py - a.y) * dy) / len2, 0, 1) : 0;
    return Math.hypot(px - (a.x + t * dx), py - (a.y + t * dy));
  }

  // Snap a time (in the active envelope's own units) to the beat grid.
  function snapTime(e, t, altKey) {
    if (timeState(e) !== 'beat' || gridBeats <= 0 || altKey) return t;
    return Math.round(t / gridBeats) * gridBeats;
  }

  let drag = null, dragIdx = -1, downX = 0, downY = 0, startVp = null, moved = false;
  let dragScale = null;   // Y mapping frozen at drag start — a fit axis mustn't rescale mid-drag
  let altHeld = false;    // transient draw modifier — shows the pencil cursor while down

  // One place decides the stage cursor: grabbing while panning, grab while
  // space primes a pan, the pencil whenever a drag would draw (✏ Draw mode, a
  // held Alt, or a stroke in progress), crosshair otherwise. Mid-gesture the
  // cursor is left alone so a point drag doesn't flicker.
  function syncCursor() {
    if (drag === 'pan' || drag === 'pinch') { stage.style.cursor = 'grabbing'; return; }
    if (drag && drag !== 'draw') return;
    stage.style.cursor = spaceHeld ? 'grab'
      : (drawMode || altHeld || drag === 'draw') ? PENCIL_CURSOR
        : 'crosshair';
  }
  let marqX = 0, marqY = 0, addSel = false;   // marquee corner + Shift-extends flag

  // ---- group drag: move every selected point as one -------------------------
  // Deltas are computed against the points as they were at grab time, so the
  // rounding writePts applies never accumulates. The time delta is clamped so
  // no selected point crosses an unselected neighbour (or t=0, or t=1 on the
  // normalised axis), and the value delta is clamped in AXIS-FRACTION space so
  // the group hits the top/bottom as one, shape intact — which on a log axis
  // makes a vertical drag a transposition, not a linear offset.
  let groupBase = null, groupGrab = 0, groupFracs = null, groupDt = null, groupDf = null;
  function beginGroupDrag(grabIdx) {
    const e = active();
    const ps = ptsOf(e);
    dragScale = yScaleOf(e);
    groupBase = ps;
    groupGrab = grabIdx;
    const st = timeState(e);
    const eps = tAxisExtent(e, st) * 0.001;
    let lo = -Infinity, hi = Infinity;
    for (let i = 0; i < ps.length - 1; i++) {
      const gap = ps[i + 1][0] - ps[i][0] - eps;
      if (sel.has(i) && !sel.has(i + 1)) hi = Math.min(hi, gap);
      if (!sel.has(i) && sel.has(i + 1)) lo = Math.max(lo, -gap);
    }
    let fLo = -Infinity, fHi = Infinity;
    groupFracs = ps.map((p) => dragScale.frac(p[1]));
    for (const i of sel) {
      lo = Math.max(lo, -ps[i][0]);
      if (st === 'norm') hi = Math.min(hi, 1 - ps[i][0]);
      fLo = Math.max(fLo, -groupFracs[i]);
      fHi = Math.min(fHi, 1 - groupFracs[i]);
    }
    groupDt = { lo, hi };
    groupDf = { lo: fLo, hi: fHi };
  }
  function moveGroup(x, y, altKey) {
    const e = active();
    if (!e || !groupBase) return;
    const st = timeState(e);
    let dt = tFromSec(st, xToSec(x), e) - tFromSec(st, xToSec(downX), e);
    // Beat-grid snap follows the grabbed handle, the rest ride along.
    dt = snapTime(e, groupBase[groupGrab][0] + dt, altKey) - groupBase[groupGrab][0];
    dt = clamp(dt, groupDt.lo, groupDt.hi);
    const df = clamp(yFrac(y) - yFrac(downY), groupDf.lo, groupDf.hi);
    const ps = groupBase.map(([t, v], i) => (sel.has(i)
      ? [t + dt, dragScale.val(clamp(groupFracs[i] + df, 0, 1))]
      : [t, v]));
    writePts(e, ps, { keepSel: true });
  }

  // Select the active envelope's points inside the marquee (replace, or extend
  // with Shift held at marquee start).
  function applyMarquee() {
    const e = active();
    if (!e) return;
    const x0 = Math.min(downX, marqX), x1 = Math.max(downX, marqX);
    const y0 = Math.min(downY, marqY), y1 = Math.max(downY, marqY);
    if (!addSel) clearSel();
    curvePoints(e).forEach((p, i) => {
      if (p.x >= x0 && p.x <= x1 && p.y >= y0 && p.y <= y1) sel.add(i);
    });
  }
  let spaceHeld = false, spacePanned = false, slop = 3;
  const pointers = new Map();
  let pinchStartDist = 0, pinchStartVp = null, pinchAnchor = 0;
  const pinchPair = () => { const it = pointers.values(); return [it.next().value, it.next().value]; };

  stage.addEventListener('wheel', (ev) => {
    ev.preventDefault();
    setViewport(zoomAt(viewport, xToSample(viewport, offsetX(ev), cssW), ev.deltaY < 0 ? 1.2 : 1 / 1.2, length));
    markInteracting(); scheduleResume();
  }, { passive: false });
  stage.addEventListener('gesturestart', (ev) => ev.preventDefault(), { passive: false });
  stage.addEventListener('gesturechange', (ev) => ev.preventDefault(), { passive: false });

  stage.addEventListener('pointerdown', (ev) => {
    if (ev.button !== 0 && ev.button !== 1) return;
    try { stage.setPointerCapture(ev.pointerId); } catch {}
    pointers.set(ev.pointerId, { x: offsetX(ev), y: offsetY(ev) });
    if (pointers.size >= 2) {
      if (pointers.size === 2) {
        if (drag === 'draw') cancelStroke(active());   // a second finger turns a draw into a pinch
        const [p, q] = pinchPair();
        drag = 'pinch'; moved = true; dragIdx = -1;
        pinchStartVp = viewport;
        pinchStartDist = Math.max(1, Math.hypot(p.x - q.x, p.y - q.y));
        pinchAnchor = xToSample(viewport, (p.x + q.x) / 2, cssW);
        hoverX = hoverY = null; paint();
      }
      return;
    }
    const x = offsetX(ev), y = offsetY(ev);
    downX = x; downY = y; moved = false;
    slop = ev.pointerType === 'touch' ? 8 : 3;
    hoverX = hoverY = null;
    markInteracting();
    if (ev.button === 1 || spaceHeld) {
      drag = 'pan'; startVp = viewport; if (spaceHeld) spacePanned = true;
      stage.style.cursor = 'grabbing';
      return;
    }
    // Draw tool: a left-drag paints the active envelope freehand (pan/zoom still
    // work via space/middle/second finger/wheel above). ✏ Draw mode draws
    // everywhere; a held Alt draws transiently — but only starting away from a
    // handle, since Alt on a handle means "drag without beat-grid snap".
    const grip = ev.pointerType === 'touch' ? 20 : 10;
    if (ev.button === 0 && (drawMode || (ev.altKey && hitHandle(x, y, grip) < 0))) {
      const e = active();
      if (e) { drag = 'draw'; beginStroke(e, x, y); return; }
    }
    const idx = hitHandle(x, y, grip);
    if (idx >= 0) {
      if (sel.has(idx) && sel.size > 1) { drag = 'group'; beginGroupDrag(idx); return; }
      clearSel();   // grabbing an unselected handle drops the selection
      drag = 'point'; dragIdx = idx; dragScale = yScaleOf(active());
      return;
    }
    const other = hitCurve(x, y, ev.pointerType === 'touch' ? 14 : 8);
    if (other) { setActive(other); drag = null; return; }
    // Empty stage: a drag rubber-bands a selection, a plain click (no move)
    // still parks the play cursor on release.
    drag = 'select';
    marqX = x; marqY = y;
    addSel = ev.shiftKey;
  });

  stage.addEventListener('pointermove', (ev) => {
    const x = offsetX(ev), y = offsetY(ev);
    if (pointers.has(ev.pointerId)) pointers.set(ev.pointerId, { x, y });
    if (drag === 'pinch') {
      if (pointers.size < 2) return;
      const [p, q] = pinchPair();
      const dist = Math.max(1, Math.hypot(p.x - q.x, p.y - q.y));
      const midX = clamp((p.x + q.x) / 2, 0, cssW);
      const startSpan = pinchStartVp.endSample - pinchStartVp.startSample;
      const nextSpan = clamp(startSpan * (pinchStartDist / dist), MIN_SPAN, length);
      const start = pinchAnchor - (midX / Math.max(1, cssW)) * nextSpan;
      setViewport(clampViewport({ startSample: start, endSample: start + nextSpan, sampleRate, totalSamples: length }, length));
      markInteracting();
      return;
    }
    if (drag && (Math.abs(x - downX) > slop || Math.abs(y - downY) > slop)) moved = true;
    if (drag === 'pan') { setViewport(panByPixels(startVp, -(x - downX), cssW, length)); markInteracting(); return; }
    if (drag === 'draw') {
      const e = active();
      if (e) {
        // Feed every buffered position the browser coalesced into this event, so a
        // fast sweep captures its whole path rather than just the latest point.
        const evs = ev.getCoalescedEvents ? ev.getCoalescedEvents() : [];
        if (evs.length) for (const ce of evs) addStrokeSample(e, offsetX(ce), offsetY(ce));
        else addStrokeSample(e, x, y);
      }
      return;
    }
    if (drag === 'point') { movePoint(x, y, ev.altKey); return; }
    if (drag === 'group') { moveGroup(x, y, ev.altKey); return; }
    if (drag === 'select') { marqX = x; marqY = y; if (moved) paint(); return; }
    if (ev.pointerType === 'touch') return;
    // Self-heal the Alt flag from the event state — a keyup can be missed when
    // focus leaves the page (Alt-Tab) with the key still down.
    if (ev.altKey !== altHeld) { altHeld = ev.altKey; syncCursor(); }
    hoverX = x; hoverY = y;
    renderReadout();
    paint();
  });

  // Drag a point. Every point moves in time here, endpoints included: the inline
  // editor has to pin them because its X extent auto-fits the data (moving an
  // endpoint would move the axis under it), but this stage's extent is the
  // sound, so placing an envelope's start or end against a transient is both
  // meaningful and the reason to be in this view. Points still can't cross their
  // neighbours, and stay inside the axis where it has fixed bounds.
  function movePoint(x, y, altKey) {
    const e = active(); if (!e) return;
    const ps = ptsOf(e);
    if (dragIdx < 0 || dragIdx >= ps.length) return;
    const st = timeState(e);
    const tspan = tAxisExtent(e, st);             // axis extent in this envelope's units
    const eps = tspan * 0.001;
    let t = snapTime(e, tFromSec(st, xToSec(x), e), altKey);
    if (st === 'norm') t = clamp(t, 0, 1); else t = Math.max(0, t);
    const lo = dragIdx > 0 ? ps[dragIdx - 1][0] + eps : -Infinity;
    const hi = dragIdx < ps.length - 1 ? ps[dragIdx + 1][0] - eps : Infinity;
    t = clamp(t, lo, hi);                          // lo wins if they cross
    ps[dragIdx] = [t, (dragScale || yScaleOf(e)).val(yFrac(y))];
    writePts(e, ps);
  }

  // ---- freehand draw tool ---------------------------------------------------
  // A pencil stroke samples the pointer into one point per DRAW_STEP-px column,
  // then replaces the active envelope's points within the stroke's time span while
  // keeping everything outside it — so you can redraw a section without disturbing
  // the rest. The value scale is frozen at stroke start so an auto-fit envelope's
  // axis doesn't shift under the pointer mid-draw.
  //
  // Keeping a fast/jittery drag from producing a spiky BPF:
  //   1. coalesced events — the pointermove handler feeds every buffered position
  //      the browser merged into one event (see the 'draw' branch), so a fast
  //      sweep is captured as a dense path, not a few far-apart samples;
  //   2. smoothing (always) — a moving average over the samples tames pointer
  //      jitter, applied to the raw readings so it works whether they're dense or
  //      sparse (a coarse fast drag becomes a smoothed polyline, not a zigzag);
  //   3. thinning (on release) — near-collinear points are dropped so the stored
  //      BPF stays compact without changing its shape.
  const DRAW_STEP = 4;
  let strokeBase = null, strokeScale = null;
  const strokeCols = new Map();   // col → [t, v]  (one raw sample per pixel column, last wins)
  const tExtent = (e) => tAxisExtent(e);
  const strokeVal = (y) => strokeScale.val(yFrac(y));
  function beginStroke(e, x, y) {
    strokeBase = ptsOf(e);
    strokeScale = yScaleOf(e);
    strokeCols.clear();
    addStrokeSample(e, x, y);
  }
  function addStrokeSample(e, x, y) {
    const xc = clamp(x, 0, cssW);
    // Past the end of the axis (a generator's 0–1 envelope over a backdrop that
    // runs on through its ring-out) every column would clamp to the same time;
    // they share one slot instead, last wins, so the stroke leaves one endpoint
    // rather than several equal-time points of which the runner keeps only the first.
    const ext = tExtent(e), t = tFromSec(timeState(e), xToSec(xc), e);
    strokeCols.set(t >= ext ? 'end' : Math.round(xc / DRAW_STEP), [clamp(t, 0, ext), strokeVal(y)]);
    renderStroke(e);
    markInteracting();
  }
  // A moving average (a few passes of a 3-tap kernel), endpoints fixed. Applied to
  // the raw samples, so it erases pointer jitter — the wider the jitter relative
  // to the sample spacing, the more passes help; three is a good balance between
  // killing spikes and keeping deliberate shapes.
  function smoothStroke(pts) {
    if (pts.length < 3) return pts;
    let v = pts.map((p) => p[1]);
    for (let pass = 0; pass < 3; pass++) {
      const nv = v.slice();
      for (let i = 1; i < v.length - 1; i++) nv[i] = v[i - 1] * 0.25 + v[i] * 0.5 + v[i + 1] * 0.25;
      v = nv;
    }
    return pts.map((p, i) => [p[0], v[i]]);
  }
  // Douglas–Peucker simplification (vertical distance, since time is monotonic):
  // keep the endpoints and, recursively, the farthest point from the chord while
  // it exceeds `eps`. Drops the many near-redundant points a dense stroke leaves
  // without changing the curve's shape.
  function thinStroke(pts, eps) {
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
  function renderStroke(e, { finalize = false } = {}) {
    let stroke = [...strokeCols.values()].sort((a, b) => a[0] - b[0]);
    if (!stroke.length) return;
    stroke = smoothStroke(stroke);
    if (finalize) {
      const span = (strokeScale.v1 - strokeScale.v0) || 1;
      stroke = thinStroke(stroke, span * 0.01);
    }
    const tMin = stroke[0][0], tMax = stroke[stroke.length - 1][0];
    const eps = tExtent(e) * 1e-4;
    const kept = (strokeBase || []).filter(([t]) => t < tMin - eps || t > tMax + eps);
    writePts(e, [...kept, ...stroke].sort((a, b) => a[0] - b[0]));
  }
  function cancelStroke(e) { if (strokeBase && e) writePts(e, strokeBase); strokeBase = null; strokeCols.clear(); }

  stage.addEventListener('pointerup', (ev) => {
    pointers.delete(ev.pointerId);
    if (drag === 'pinch') {
      if (pointers.size < 2) { drag = null; syncCursor(); scheduleResume(); }
      try { stage.releasePointerCapture(ev.pointerId); } catch {}
      return;
    }
    if (drag === 'draw') {
      const e = active(); if (e) renderStroke(e, { finalize: true });   // smooth + thin on release
      strokeBase = null; strokeCols.clear();
      try { stage.releasePointerCapture(ev.pointerId); } catch {}
      drag = null; syncCursor(); scheduleResume();
      return;
    }
    // Releasing on empty stage: a completed marquee selects, a plain click (no
    // move) drops any selection and parks the play cursor (redirecting playback
    // that's already rolling) — it never starts audio from stopped.
    const wasSelect = drag === 'select';
    if (wasSelect) {
      if (moved) {
        applyMarquee();
      } else {
        clearSel();
        cursorSec = clamp(xToSec(offsetX(ev)), 0, dur);
        if (transportPlaying()) startFrom(cursorSec);
      }
    }
    try { stage.releasePointerCapture(ev.pointerId); } catch {}
    drag = null; dragIdx = -1; dragScale = null; groupBase = null;
    syncCursor();
    if (wasSelect) paint();   // after drag clears, so the marquee rectangle goes with it
    scheduleResume();
  });
  stage.addEventListener('pointercancel', (ev) => {
    pointers.delete(ev.pointerId);
    try { stage.releasePointerCapture(ev.pointerId); } catch {}
    if (drag === 'draw') cancelStroke(active());   // palm/OS gesture: revert the half-drawn stroke
    if (pointers.size < 2) { drag = null; dragIdx = -1; dragScale = null; groupBase = null; syncCursor(); hoverX = hoverY = null; paint(); scheduleResume(); }
  });
  stage.addEventListener('pointerleave', () => { if (!drag) { hoverX = hoverY = null; renderReadout(); paint(); } });

  // Double-click: on a handle removes it (interior points only — the endpoints
  // define the span), on empty stage inserts one at the click.
  stage.addEventListener('dblclick', (ev) => {
    ev.preventDefault();
    const e = active(); if (!e) return;
    const x = offsetX(ev), y = offsetY(ev);
    const ps = ptsOf(e);
    const idx = hitHandle(x, y, 10);
    if (idx > 0 && idx < ps.length - 1) { ps.splice(idx, 1); writePts(e, ps); return; }
    if (idx >= 0) return;                        // an endpoint: nothing to remove
    const t = snapTime(e, tFromSec(timeState(e), xToSec(x), e), ev.altKey);
    // A normalised envelope ends at 1: a click past that (on a backdrop that runs
    // longer than the generator) is outside what renders, so it adds nothing.
    if (timeState(e) === 'norm' && (t < 0 || t > 1)) return;
    const v = yToVal(e, y);
    let at = ps.findIndex((q) => q[0] > t);
    if (at < 0) at = ps.length;
    ps.splice(at, 0, [t, v]);
    writePts(e, ps);
  });

  // Right-click: type an exact time/value, pre-filled from the click position in
  // the active envelope's current units.
  stage.addEventListener('contextmenu', async (ev) => {
    ev.preventDefault();
    const e = active(); if (!e) return;
    const ct = tFromSec(timeState(e), xToSec(offsetX(ev)), e);
    const cv = yToVal(e, offsetY(ev));
    const ts = timeState(e);
    const tu = ts === 'norm' ? 'time 0–1' : ts === 'beat' ? 'time in beats' : 'time in s';
    const r = rangeOf(e);
    const vu = valState(e) === 'norm' ? 'value 0–1' : (r ? `value ${fmtVal(r.min)}–${fmtVal(r.max)}` : 'real value');
    const res = await gemFields(`Add a breakpoint <span style="opacity:.6">(${tu}, ${vu})</span>`,
      [{ name: 't', label: 'Time', value: num(ct) }, { name: 'v', label: 'Value', value: num(cv) }], { ok: 'Add' });
    if (!res) return;
    let t = Number(res.t), v = Number(res.v);
    if (!Number.isFinite(t) || !Number.isFinite(v)) return;
    // Clamp each axis only where its bounds are fixed (normalised, or a range).
    const b = vBounds(e);
    if (ts === 'norm') t = clamp(t, 0, 1);
    if (valState(e) === 'norm' || r) v = clamp(v, b.v0, b.v1);
    const ps = ptsOf(e);
    let at = ps.findIndex((q) => q[0] > t);
    if (at < 0) at = ps.length;
    ps.splice(at, 0, [t, v]);
    writePts(e, ps);
  });

  // ---- playback -------------------------------------------------------------
  const transportPlaying = () => !!playWav && player.isPlaying(playWav);
  function startFrom(fromSec) {
    if (!playWav || !playBuffer) return;
    player.play({
      token: playWav, buffer: playBuffer, sampleRate: playRate, length: playLen,
      from: clamp(fromSec, 0, playLen / playRate) * playRate, loop: loopOn, origin: 'editor',
    });
  }
  function play(fromSec) {   // play the shown backdrop (the no-onRender transport)
    if (!curWav || !audioBuffer) return;
    playWav = curWav; playBuffer = audioBuffer; playRate = sampleRate; playLen = length;
    startFrom(fromSec);
  }
  // The transport (▶ button, Space, the app's bottom bar). Playing → stop.
  // Otherwise, when onRender is wired, render the Output with the current
  // envelopes and audition the result; without it, fall back to the backdrop.
  function togglePlay() {
    if (playing) { player.stop(); return; }
    if (onRender) { auditionOutput(); return; }
    if (curWav) play(cursorSec);
  }
  // Render the patch's Output (the patcher reuses its cached result when nothing
  // has changed, and re-runs when an envelope edit made it stale), then play it.
  // The stage stays on whatever underlay the user picked; since the render runs
  // the chain, the shown entry is re-read afterwards and refreshed if its node's
  // audio changed (the selected Output, or a mid-chain result along the way).
  async function auditionOutput() {
    if (renderBusy || extractBusy) return;
    renderBusy = true;
    playBtn.textContent = '…'; playBtn.disabled = true;
    syncToolEnabled();   // block the CDP tools while the render runs
    try {
      const wav = await onRender();
      if (!wav) { log('play: nothing to render — connect an Output to the graph'); return; }
      if (wav !== renderedWav) {
        const d = decodeAudio(wav);
        renderedBuffer = audioCtx.createBuffer(d.numChannels, d.length, d.sampleRate);
        for (let c = 0; c < d.numChannels; c++) renderedBuffer.copyToChannel(d.channelData[c], c);
        renderedRate = d.sampleRate; renderedLen = d.length;
        renderedWav = wav;
      }
      const backdropNow = sounds[soundIdx]?.getWav() || null;
      if (backdropNow !== curWav) applyBackdrop(backdropNow, { preserveView: true });
      playWav = renderedWav; playBuffer = renderedBuffer; playRate = renderedRate; playLen = renderedLen;
      startFrom(cursorSec);
    } catch (err) {
      log('render failed: ' + (err?.message || err));
    } finally {
      renderBusy = false; playBtn.disabled = false;
      syncToolEnabled();   // re-enable now that renderBusy is clear
      syncFromPlayer();
    }
  }
  function syncFromPlayer() {
    const now = transportPlaying();
    if (now && !rafPlay) rafPlay = requestAnimationFrame(tick);
    if (!now && rafPlay) { cancelAnimationFrame(rafPlay); rafPlay = 0; }
    if (!renderBusy) playBtn.textContent = now ? '■' : '▶';   // don't clobber the '…' render label
    playBtn.classList.toggle('on', now);
    if (now !== playing) { playing = now; paint(); }
  }
  function tick() {
    const ph = transportPlaying() ? player.playhead() : null;
    if (ph == null) { rafPlay = 0; syncFromPlayer(); return; }
    // The played sound may not be the shown one; go through real seconds so the
    // playhead lands at the right time on the stage's axis regardless.
    playSample = (ph / playRate) * sampleRate;
    if (!interacting && (viewport.endSample - viewport.startSample) < length) {
      const nv = followStep(viewport, playSample, cssW, FOLLOW_EDGE);
      if (nv !== viewport) viewport = nv;
    }
    paint();
    rafPlay = requestAnimationFrame(tick);
  }
  const offPlayer = player.on(syncFromPlayer);

  // ---- keyboard -------------------------------------------------------------
  const typingContext = () => {
    const ae = document.activeElement;
    const tag = (ae?.tagName || '').toLowerCase();
    return tag === 'input' || tag === 'textarea' || ae?.isContentEditable;
  };
  function onKey(ev) {
    if (ev.key === 'Alt') { altHeld = true; syncCursor(); }   // no return — Alt may chord
    if (ev.key === 'Escape') {
      // An open dialog owns Escape (its own handler cancels it) — without this
      // the editor underneath would close along with it.
      if (document.querySelector('.gem-dialog:popover-open')) return;
      ev.preventDefault();
      if (sel.size) { clearSel(); paint(); return; }   // first Esc deselects, second closes
      close();
      return;
    }
    if (ev.key === 'Delete' || ev.key === 'Backspace') {
      if (typingContext() || !sel.size) return;
      ev.preventDefault();
      ev.stopPropagation();   // the patcher's delete-window handler must not also see this
      deleteSelected();
      return;
    }
    if (ev.code === 'Space') {
      if (typingContext()) return;
      if (document.activeElement?.closest?.('[popover]')) return;
      ev.preventDefault();
      if (ev.repeat) return;
      spaceHeld = true; spacePanned = false;
      syncCursor();
    }
  }
  function onKeyUp(ev) {
    if (ev.key === 'Alt') { altHeld = false; syncCursor(); return; }
    if (ev.code !== 'Space') return;
    spaceHeld = false;
    syncCursor();
    if (!spacePanned) togglePlay();   // tap = play/stop; drag = pan
  }
  document.addEventListener('keydown', onKey, true);
  document.addEventListener('keyup', onKeyUp, true);

  // ---- resize / theme / tempo ----------------------------------------------
  function onResize() {
    if (closed || !started) return;
    dpr = devicePixelRatio || 1;
    measure(); sizeCanvas(); paint();
  }
  const ro = new ResizeObserver(onResize);
  ro.observe(stage);
  window.addEventListener('resize', onResize);
  const onTheme = () => { ({ ink: INK, paper: PAPER } = themeColors()); paint(); };
  const onTempo = () => { syncAxisBtns(); paint(); };
  addEventListener('themechange', onTheme);
  addEventListener('tempochange', onTempo);

  // ---- boot -----------------------------------------------------------------
  buildSide();
  loadSound(0);
  // The stage isn't measurable until laid out — double-rAF, as the waveform
  // navigator does, then size and draw.
  requestAnimationFrame(() => requestAnimationFrame(() => {
    if (closed) return;
    started = true;
    measure(); sizeCanvas();
    syncCursor();
    syncAxisBtns();
    paint();
    syncFromPlayer();   // adopt a moving playhead if this audio is already rolling
  }));

  // ---- close ----------------------------------------------------------------
  function close() {
    if (closed) return;
    closed = true;
    offPlayer();
    // Stop only playback this view started; audio a node's Play button started
    // keeps going after it closes.
    if (transportPlaying() && player.origin === 'editor') player.stop();
    if (rafPlay) { cancelAnimationFrame(rafPlay); rafPlay = 0; }
    clearTimeout(resumeTimer);
    ro.disconnect();
    window.removeEventListener('resize', onResize);
    document.removeEventListener('keydown', onKey, true);
    document.removeEventListener('keyup', onKeyUp, true);
    removeEventListener('themechange', onTheme);
    removeEventListener('tempochange', onTempo);
    setActiveView(null, api);
    if (live === api) live = null;
    root.remove();
  }
  closeBtn.addEventListener('click', close);

  const api = {
    close,
    togglePlay,
    isPlaying: () => transportPlaying(),
    // Inspectable state (debugging / tests).
    getState: () => ({ activeId, shown: [...shown], soundIdx, dur, viewport: { ...viewport } }),
  };
  live = api;
  setActiveView(api);
  return api;
}
