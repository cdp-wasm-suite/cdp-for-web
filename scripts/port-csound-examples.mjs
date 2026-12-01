// Port third-party Csound example collections into Csound-device preset
// libraries under ./csound-examples/<collection>/ — one adapted .csd per
// example plus an index.json the app reads at runtime (src/dsp/csound.js).
//
//   node scripts/port-csound-examples.mjs [examplesDir]
//
// examplesDir defaults to apeCsound's example folder, whose files are already
// adapted to plain chnget/chnset and Csound 7 (see its README_Examples.md).
// This script then makes each one fit the Csound device:
//   * GUI widgets (Cabbage <Cabbage> lines, CsoundQt <bsbPanel> XML) that the
//     orchestra reads with chnget become chn_k parameter declarations, so they
//     appear as automatable sliders; the GUI sections themselves are dropped.
//   * constant `chnset <value>, "<param>"` lines (CsoundQt "INIT" instruments)
//     become those parameters' defaults and are commented out — left in, they
//     would overwrite the node's slider values at time 0.
//   * instruments played from a MIDI keyboard get a short ;@note phrase.
//   * CsoundQt "Play/Start" buttons with an event line get it added to the score.
//   * a credit header (title, author, licence, what was changed) is added.
// Every result is then rendered by the real engine (generators for 4 s,
// effects over a demo sound) in a worker with a timeout; only files that
// compile, render without errors and make sound are kept. Failures are listed.
//
// The two collections are licensed differently and are kept apart on purpose:
//   cabbage/   Iain McCurdy's Cabbage examples — CC BY-NC-SA 4.0 (non-commercial)
//   csoundqt/  CsoundQt's examples — GPL-3.0 or LGPL-2.1, used under LGPL-2.1
// Neither is covered by cdp-web's AGPL or the grants in EXCEPTIONS.md.

import { readFileSync, writeFileSync, mkdirSync, rmSync, readdirSync, statSync, existsSync } from 'node:fs';
import { join, dirname, relative, basename } from 'node:path';
import { fileURLToPath } from 'node:url';
import { Worker, isMainThread, parentPort, workerData } from 'node:worker_threads';
import { cpus } from 'node:os';

const here = fileURLToPath(import.meta.url);
const root = join(dirname(here), '..');

// ---- validation worker ----------------------------------------------------------
if (!isMainThread) {
  const vm = await import('node:vm');
  const { decodeWav } = await import('cdp-wasm');
  const { bootCsound, probeCsound, renderCsoundSync } = await import('../src/dsp/csound-render.js');
  const { compileCsoundWith, renderCsoundWith } = await import('../src/dsp/csound.js');
  const Module = await bootCsound(readFileSync(join(root, 'vendor/csound-wasm/CsoundAudioProcessor.js'), 'utf8'),
    (c) => vm.runInThisContext(c));
  const backend = { probe: async (code) => probeCsound(Module, code), render: async (o) => renderCsoundSync(Module, o) };
  const input = readFileSync(join(root, 'audio', 'marimba.wav'));
  parentPort.on('message', async ({ code }) => {
    try {
      const spec = await compileCsoundWith(backend, code);
      const inputWavs = Array.from({ length: spec.nSources }, () => input);
      const wav = await renderCsoundWith(backend, { code, dur: 4, sampleRate: 44100, inputWavs });
      const d = decodeWav(wav);
      let peak = 0, finite = true;
      for (const ch of d.channelData) for (const v of ch) { if (!Number.isFinite(v)) finite = false; else if (Math.abs(v) > peak) peak = Math.abs(v); }
      parentPort.postMessage({ ok: finite && peak > 1e-4, spec: { nSources: spec.nSources, nOut: spec.nOut, params: spec.params.length }, peak, finite,
        error: !finite ? 'output has NaN/Inf' : peak <= 1e-4 ? 'renders silence' : null });
    } catch (e) {
      parentPort.postMessage({ ok: false, error: String(e.message || e).split('\n').slice(0, 3).join(' | ') });
    }
  });
}

// ---- collections ------------------------------------------------------------------
function collections(src) {
  return {
    cabbage: {
      dir: join(src, 'Cabbage'),
      title: 'Cabbage examples (Iain McCurdy)',
      license: 'CC-BY-NC-SA-4.0',
      licenseNote: 'CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/',
      defaultAuthor: 'Iain McCurdy',
      // MIDI/ produces MIDI, not audio; HostInfo only displays host data.
      skip: (rel) => rel.startsWith('MIDI/') || /HostInfo\.csd$/.test(rel),
    },
    csoundqt: {
      dir: join(src, 'CsoundQT'),
      title: 'CsoundQt examples',
      license: 'LGPL-2.1-or-later',
      licenseNote: 'GPL-3.0 or LGPL-2.1 (CsoundQt examples), used here under LGPL-2.1-or-later',
      defaultAuthor: null,
      skip: () => false,
    },
  };
}

// Authors for CsoundQt folders whose files don't name one (README_Examples.md).
function folderAuthor(rel) {
  if (rel.startsWith('McCurdy Collection/')) return 'Iain McCurdy, adapted for CsoundQt by René';
  if (rel.startsWith('McCurdy Haikus/')) return 'Iain McCurdy, modified by Joachim Heintz';
  if (rel.startsWith('Live Collection/')) return 'Joachim Heintz';
  if (/Stockhausen/.test(rel)) return 'Joachim Heintz, after Karlheinz Stockhausen (Studie II, 1954)';
  if (/Banados/.test(rel)) return 'Tom Banados Russell (ArrayShuffle UDO by Joachim Heintz)';
  if (/Circle_Map/.test(rel)) return 'Michael Gogins';
  if (/Filter_lab/.test(rel)) return 'after Udo Zölzer, DAFX (ch. 2)';
  return null;
}

// ---- small parsers ------------------------------------------------------------------
const num = (s) => { const v = parseFloat(String(s).trim()); return Number.isFinite(v) ? v : null; };
const unq = (s) => String(s).trim().replace(/^"(.*)"$/s, '$1');

// Split "a, "b,c", f(1,2)" at top-level commas.
function splitArgs(s) {
  const out = []; let cur = '', depth = 0, q = false;
  for (const c of s) {
    if (c === '"') q = !q;
    if (!q && c === '(') depth++;
    if (!q && c === ')') depth--;
    if (!q && depth === 0 && c === ',') { out.push(cur.trim()); cur = ''; continue; }
    cur += c;
  }
  if (cur.trim()) out.push(cur.trim());
  return out;
}

// One Cabbage widget line → { type, props: {name: [args]} }.
function parseCabbageLine(line) {
  const m = line.match(/^\s*([a-zA-Z]+)\s+(.*)$/);
  if (!m) return null;
  const props = {};
  const re = /([a-zA-Z][\w]*)\s*\(((?:[^()"]|"[^"]*"|\((?:[^()"]|"[^"]*")*\))*)\)/g;
  let p;
  while ((p = re.exec(m[2]))) props[p[1]] = splitArgs(p[2]);
  return { type: m[1], props };
}

// Section names for the node: Cabbage containers (`image … plant("x") { … }`)
// captioned by their first label, their own text(), or the plant id; flat
// `groupbox`es with a caption claim the widgets drawn inside their bounds.
const caption = (t) => {
  let c = String(t || '').replace(/^[\s.\-–—:*]+|[\s.\-–—:*]+$/g, '');
  // Letter-spaced titles ("M A I N", "L . F . O", "B O W   P R E S S U R E"):
  // close the gaps between letters, keep the wider gaps between words.
  // (Spacing varies — "M A I N", "B  O  W    P  R …" — so the smallest gap is
  // the one between letters and anything wider separates words.)
  if (/^(\S\s+)+\S$/.test(c)) {
    const min = Math.min(...c.match(/\s+/g).map((g) => g.length));
    c = c.split(new RegExp(`\\s{${min + 1},}`)).map((w) => w.replace(/\s+/g, '')).join(' ');
  }
  return c.replace(/\s+/g, ' ').trim();
};
function cabbageWidgets(text) {
  const sec = text.match(/<Cabbage>([\s\S]*?)<\/Cabbage>/i);
  if (!sec) return [];
  const specs = [];
  const stack = [];        // open { } containers: { name, explicit }
  const boxes = [];        // flat captioned groupboxes: { x, y, w, h, name }
  const push0 = specs.push.bind(specs);
  let cur = null;          // the widget line being converted (for its bounds/container)
  specs.push = (...xs) => push0(...xs.map((x) => ({ ...x, container: stack[stack.length - 1] || null, bounds: cur?.bounds })));
  for (const line of sec[1].split('\n')) {
    const code = line.replace(/;.*$/, '');
    const w = parseCabbageLine(code);
    const opens = /\{\s*$/.test(code), closes = /^\s*\}/.test(code);
    if (closes) stack.pop();
    if (w) {
      const b = (w.props.bounds || []).map(num);
      cur = { bounds: b.length >= 4 && b.every((v) => v != null) ? b : null };
      const inside = stack[stack.length - 1];
      // (A caption needs two letters — not a "1" or "+" scale mark.)
      const worded = (t) => /[A-Za-z].*[A-Za-z]/.test(t) ? t : '';
      if (w.type.toLowerCase() === 'label' && inside && !inside.fromLabel && w.props.text) {
        const t = worded(caption(unq(w.props.text[0])));
        if (t) { inside.name = t; inside.fromLabel = true; }
      }
      if (opens) {
        const name = worded(caption(w.props.text ? unq(w.props.text[0]) : '')) || worded(caption(w.props.plant ? unq(w.props.plant[0]).replace(/([a-z])([A-Z])/g, '$1 $2') : ''));
        stack.push({ name, fromLabel: false });
      } else if (/^groupbox$/i.test(w.type) && w.props.text && cur.bounds && !stack.length) {
        const [x, y, bw, bh] = cur.bounds;
        boxes.push({ x, y, w: bw, h: bh, name: caption(unq(w.props.text[0])) });
      }
    }
    if (!w || !w.props.channel) continue;
    const ch = w.props.channel.map(unq);
    const label = w.props.text ? unq(w.props.text[0]) : null;
    const t = w.type.toLowerCase();
    if (/^(rslider|hslider|vslider|nslider|numberbox|encoder|hslider2|vslider2|hslider3|vslider3)$/.test(t)) {
      const r = (w.props.range || []).map(num);
      if (r.length < 2 || r[0] == null || r[1] == null) continue;
      const incr = r[4];
      const isInt = incr != null && incr >= 1 && Number.isInteger(incr) && Number.isInteger(r[0]) && Number.isInteger(r[1]);
      specs.push({ name: ch[0], label, min: r[0], max: r[1], def: r[2] ?? r[0], int: isInt });
    } else if (t === 'checkbox' || t === 'button') {
      const v = w.props.value ? num(w.props.value[0]) : 0;
      specs.push({ name: ch[0], label, min: 0, max: 1, def: v ?? 0, int: true });
    } else if (t === 'combobox' || t === 'optionbutton' || t === 'listbox') {
      if (w.props.channeltype && /string/i.test(w.props.channeltype[0])) continue;
      const items = (w.props.text || w.props.items || []).map(unq);
      const n = Math.max(2, items.length);
      const v = w.props.value ? num(w.props.value[0]) : 1;
      const choices = items.map((x, i) => `${i + 1} ${x}`).join(' · ');
      specs.push({ name: ch[0], label: null, min: 1, max: n, def: v ?? 1, int: true, choices });
    } else if (t === 'xypad') {
      const rx = (w.props.rangex || w.props.rangeX || []).map(num);
      const ry = (w.props.rangey || w.props.rangeY || []).map(num);
      if (rx.length >= 2 && ch[0]) specs.push({ name: ch[0], label: (label ? label + ' ' : '') + 'X', min: rx[0], max: rx[1], def: rx[2] ?? rx[0] });
      if (ry.length >= 2 && ch[1]) specs.push({ name: ch[1], label: (label ? label + ' ' : '') + 'Y', min: ry[0], max: ry[1], def: ry[2] ?? ry[0] });
    } else if (t === 'hrange' || t === 'vrange') {
      const r = w.props.range || [];
      const lo = num(r[0]), hi = num(r[1]);
      const [d1, d2] = String(r[2] || '').split(':').map(num);
      if (lo == null || hi == null) continue;
      if (ch[0]) specs.push({ name: ch[0], label: (label ? label + ' ' : '') + 'min', min: lo, max: hi, def: d1 ?? lo });
      if (ch[1]) specs.push({ name: ch[1], label: (label ? label + ' ' : '') + 'max', min: lo, max: hi, def: d2 ?? hi });
    }
  }
  for (const sp of specs) {
    if (sp.container?.name) sp.group = sp.container.name;
    else if (!sp.container && sp.bounds) {
      const [x, y, w, h] = sp.bounds, cx = x + w / 2, cy = y + h / 2;
      const box = boxes.filter((b) => b.name && cx > b.x && cx < b.x + b.w && cy > b.y && cy < b.y + b.h).sort((a, b) => a.w * a.h - b.w * b.h)[0];
      if (box) sp.group = box.name;
    }
    delete sp.container; delete sp.bounds;
  }
  return specs;
}

// Numbered families (Act1…Act16, Q01…Q15, PartAmp1…) of four or more,
// among params without a section yet, become a section of their own.
function familyGroups(specs) {
  const fam = new Map();
  for (const s of specs) {
    if (s.group) continue;
    const m = s.name.match(/^(.*?[A-Za-z_])_?(\d+)$/);
    if (!m) continue;
    if (!fam.has(m[1])) fam.set(m[1], []);
    fam.get(m[1]).push(s);
  }
  for (const [prefix, list] of fam) {
    if (list.length < 4) continue;
    const nums = list.map((s) => +s.name.match(/(\d+)$/)[1]);
    let base = caption(prefix.replace(/_+$/, '').replace(/([a-z])([A-Z])/g, '$1 $2'));
    if (!/[A-Za-z]/.test(base)) base = 'Set ' + base;   // "2_1…2_12"
    for (const s of list) s.group = `${base} ${Math.min(...nums)}–${Math.max(...nums)}`;
  }
  // Word prefixes (EQ_Level, EQ_LPF … / DEL_Mix, DEL_Time …) shared by two or more.
  const pre = new Map();
  for (const s of specs) {
    if (s.group) continue;
    const m = s.name.match(/^([A-Za-z]{2,})_[A-Za-z]/);
    if (!m) continue;
    if (!pre.has(m[1])) pre.set(m[1], []);
    pre.get(m[1]).push(s);
  }
  const WORDS = { EQ: 'EQ', DEL: 'Delay', REV: 'Reverb', CHO: 'Chorus', RVB: 'Reverb', FLT: 'Filter', LFO: 'LFO', ENV: 'Envelope', AMP: 'Amplitude', PORTA: 'Portamento' };
  for (const [p, list] of pre) {
    if (list.length < 2) continue;
    const name = WORDS[p.toUpperCase()] || p;
    for (const s of list) s.group = name;
  }
  // Last resort: a long run of ungrouped controls keeps its first twelve in
  // view and tucks the rest into "More".
  const loose = specs.filter((s) => !s.group);
  if (loose.length > 16) for (const s of loose.slice(12)) s.group = 'More';
}

function xmlField(block, tag) {
  const m = block.match(new RegExp(`<${tag}(?:\\s[^>]*)?>([\\s\\S]*?)</${tag}>`));
  return m ? m[1].trim() : null;
}
function xmlDecode(s) { return String(s).replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&quot;/g, '"').replace(/&apos;/g, "'").replace(/&amp;/g, '&'); }

function bsbWidgets(text) {
  const panel = text.match(/<bsbPanel[\s\S]*?<\/bsbPanel>/i);
  if (!panel) return { specs: [], buttons: [] };
  // Attribute order varies between files (type= / version= first).
  const blocks = [...panel[0].matchAll(/<bsbObject\b([^>]*)>([\s\S]*?)<\/bsbObject>/g)].map((m) => ({
    type: (m[1].match(/type="(\w+)"/) || [, ''])[1], body: m[2], uuid: xmlField(m[2], 'uuid'),
    name: xmlField(m[2], 'objectName'), x: num(xmlField(m[2], 'x')) ?? 0, y: num(xmlField(m[2], 'y')) ?? 0,
    w: num(xmlField(m[2], 'width')) ?? 0, h: num(xmlField(m[2], 'height')) ?? 0,
  }));
  const labels = blocks.filter((b) => b.type === 'BSBLabel').map((b) => ({ ...b, text: xmlDecode(xmlField(b.body, 'label') || '').replace(/\s+/g, ' ').trim() }))
    .filter((b) => b.text && b.text.length <= 48);
  // A widget's caption. McCurdy's CsoundQt layouts put it just under the
  // slider (its top inside or right below the widget's box); otherwise take the
  // nearest label to the left on the same row, else the nearest one above.
  const labelFor = (b) => {
    const hOverlap = (l) => l.x < b.x + b.w && l.x + l.w > b.x;
    const pick = (cands, dist) => cands.sort((a, c) => dist(a) - dist(c))[0]?.text || null;
    const fits = (l) => l.h <= 60;
    // A nearby caption that spells the channel's name ("Room Size" ↔ roomsize) wins.
    const norm = (t) => t.toLowerCase().replace(/[^a-z0-9]/g, '');
    const near = (l) => Math.hypot(l.x - b.x, l.y - b.y) < 260;
    const key = norm(b.name || xmlField(b.body, 'objectName2') || '');
    const named = key.length < 2 ? [] : labels.filter((l) => fits(l) && near(l) && norm(l.text).length > 2
      && (norm(l.text).includes(key) || key.includes(norm(l.text))));
    if (named.length) return pick(named, (l) => Math.hypot(l.x - b.x, l.y - b.y));
    return pick(labels.filter((l) => fits(l) && hOverlap(l) && Math.abs(l.x - b.x) < 30 && l.y >= b.y && l.y <= b.y + b.h + 10), (l) => l.y - b.y)
      || pick(labels.filter((l) => fits(l) && l.y < b.y + b.h && l.y + l.h > b.y && l.x + l.w <= b.x + 8 && b.x - (l.x + l.w) < 160), (l) => b.x - (l.x + l.w))
      || pick(labels.filter((l) => fits(l) && hOverlap(l) && l.y + l.h <= b.y + 6 && b.y - (l.y + l.h) < 40), (l) => b.y - (l.y + l.h));
  };
  const specs = [], buttons = [];
  const push = specs.push.bind(specs);
  // Tag each spec with its widget's uuid (and which axis), so a CsoundQt
  // preset — values keyed by uuid + mode — can be applied to it later.
  specs.push = (...xs) => push(...xs.map((x) => ({ uuid: current.uuid, axis: current.axis2 === x.name ? 2 : 1, ...x })));
  let current = {};
  for (const b of blocks) {
    current = { uuid: b.uuid, axis2: xmlField(b.body, 'objectName2') };
    // A controller used as a single vertical fader has only objectName2 (y).
    if (!b.name && !(b.type === 'BSBController' && xmlField(b.body, 'objectName2'))) continue;
    const f = (t) => num(xmlField(b.body, t));
    if (['BSBHSlider', 'BSBVSlider', 'BSBKnob', 'BSBScrollNumber', 'BSBSpinBox'].includes(b.type)) {
      let min = f('minimum'), max = f('maximum'), def = f('value');
      if (min == null || max == null) continue;
      if (Math.abs(min) > 1e6 || Math.abs(max) > 1e6) {          // unbounded spin boxes
        const v = def ?? 0;
        min = v < 0 ? v * 4 : 0; max = Math.max(1, Math.abs(v) * 4);
      }
      const res = f('resolution');
      specs.push({ name: b.name, label: labelFor(b), min, max, def: def ?? min, int: res != null && res >= 1 && Number.isInteger(min) && Number.isInteger(max) });
    } else if (b.type === 'BSBCheckBox') {
      specs.push({ name: b.name, label: labelFor(b) || xmlField(b.body, 'label'), min: 0, max: 1, def: /true/.test(xmlField(b.body, 'state') || '') ? 1 : 0, int: true });
    } else if (b.type === 'BSBDropdown') {
      const items = [...b.body.matchAll(/<bsbDropdownItem>([\s\S]*?)<\/bsbDropdownItem>/g)].map((m) => ({ name: xmlDecode(xmlField(m[1], 'name') || ''), value: num(xmlField(m[1], 'value')) }));
      if (!items.length) continue;
      const vals = items.map((i, k) => i.value ?? k);
      const sel = num(xmlField(b.body, 'selectedIndex')) ?? 0;
      specs.push({ name: b.name, label: labelFor(b), min: Math.min(...vals), max: Math.max(...vals, Math.min(...vals) + 1), def: vals[sel] ?? vals[0], int: true,
        choices: items.map((i, k) => `${vals[k]} ${i.name}`).join(' · ') });
    } else if (b.type === 'BSBController') {
      const n2 = xmlField(b.body, 'objectName2');
      if (b.name) specs.push({ name: b.name, label: labelFor(b), min: f('xMin') ?? 0, max: f('xMax') ?? 1, def: f('xValue') ?? 0 });
      if (n2) specs.push({ name: n2, label: labelFor(b) ? labelFor(b) + (b.name ? ' Y' : '') : null, min: f('yMin') ?? 0, max: f('yMax') ?? 1, def: f('yValue') ?? 0 });
    } else if (b.type === 'BSBButton') {
      const type = xmlField(b.body, 'type');
      const ev = xmlDecode(xmlField(b.body, 'eventLine') || '');
      const txt = xmlDecode(xmlField(b.body, 'text') || '').replace(/[\s;]+/g, ' ').trim();   // captions may span lines
      if (type === 'event' || (ev && /^\s*i/.test(ev))) buttons.push({ text: txt, event: ev });
      if (type === 'value') specs.push({ name: b.name, label: txt || labelFor(b), min: 0, max: Math.max(1, f('pressedValue') ?? 1), def: 0, int: true });
    }
  }
  // Presets: <preset number="N"> <value id="{uuid}" mode="1|2">v</value> …
  const presets = {};
  for (const m of text.matchAll(/<preset\b[^>]*number="(\d+)"[^>]*>([\s\S]*?)<\/preset>/g)) {
    const vals = {};
    for (const v of m[2].matchAll(/<value id="([^"]+)" mode="(\d)"\s*>([^<]*)<\/value>/g)) {
      const n = num(v[3]);
      if (n != null && (v[2] === '1' || v[2] === '2')) vals[`${v[1]}:${v[2]}`] = n;
    }
    presets[m[1]] = vals;
  }
  return { specs, buttons, presets };
}

// ---- hand fixes ----------------------------------------------------------------------
// Per-file default overrides, for presets whose original defaults are silent
// offline (an input gain parked at 0, test-file players that would replace the
// cabled input). Keyed by path within the collection.
// Also: effects whose original defaults are neutral (a low-pass at 20 kHz, a
// bit-crusher at 16 bits) get an audible starting point — the controls are all
// there to set them back.
const OVERRIDES = {
  'Effects/Filters/CombFilters.csd': { InGain: 0.15 },
  'Effects/Distortion/LoFi.csd': { bits: 5, fold: 6 },
  'Effects/Filters/LowpassFilter.csd': { cf: 900, res: 0.5 },
  'Effects/Filters/HighpassFilter.csd': { cf: 2500, res: 0.4 },
  'Effects/Time/TimeSlip.csd': { stretch: 4 },   // 1 = realtime passthrough
  'Effects/Filters/Vocoder.csd': { Play1: 0, Play2: 0 },
};

// One-shot instruments (CsoundQt's shaker models are struck by a button press):
// their start event is repeated every second so a render isn't one lone hit.
const REPEAT_HITS = /PhysicalModels\/(bamboo|cabasa|crunch|dripwater|guiro|sandpaper|sekere|shaker|sleighbells|stix|tambourine)\.csd$/;

// Per-file range limits: values past these trap the engine in Csound 7 (an
// out-of-bounds read in the original code), found by audit-csound-examples.mjs --params.
const RANGES = {
  'Effects/Time/MultitapDelay.csd': { DelTim8: [0.001, 10] },
  'Instruments/Miscellaneous/CellularAutomata.csd': { elements: [1, 32] },
};

// ---- conversion ----------------------------------------------------------------------
// (massign/pgmassign only route MIDI — `massign 0,0` even turns it off — so they don't count.)
const MIDI_NOTE = /\b(cpsmidi|cpsmidib|notnum|ampmidi|ampmidid|veloc|midinoteoncps|midinoteonkey|midinoteonoct|midinoteonpch|pchmidi|octmidi|midiin)\b/;

// A short phrase for keyboard instruments: an arpeggio, then a held chord.
function phrase(low) {
  const k = low ? 36 : 60;
  // Starts at 0.1 s: score-time setup (tables built by an instrument at time
  // 0) has run by then.
  const n = [[0.1, 0.35, k, 96], [0.5, 0.35, k + 4, 100], [0.9, 0.35, k + 7, 104], [1.3, 0.35, k + 12, 110],
    [1.8, 1.4, k, 90], [1.8, 1.4, k + 7, 90], [1.8, 1.4, k + (low ? 12 : 16), 90]];
  return n.map(([t, d, key, v]) => `;@note ${t.toFixed(2).padStart(5)} ${d.toFixed(2).padStart(5)} ${String(key).padStart(3)} ${v}`).join('\n');
}

const prettify = (file) => basename(file, '.csd').replace(/_/g, ' ').replace(/([a-z])([A-Z])/g, '$1 $2').replace(/\s+/g, ' ').trim();
const slug = (s) => s.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '');
const fmtNum = (v) => (Number.isInteger(v) ? String(v) : String(+v.toPrecision(8)));

function convert(text, { rel, col, collection, forceNotes = false }) {
  text = text.replace(/\r\n?/g, '\n');   // some files are CRLF; `.` and `$` choke on \r
  const changes = [];
  const csdM = text.match(/<CsoundSynthesizer>[\s\S]*<\/CsoundSynthesizer>/i);
  if (!csdM) throw new Error('no <CsoundSynthesizer> section');
  let csd = csdM[0];
  // Leading comment block (licence header) before the first tag.
  const lead = text.slice(0, text.search(/<(Cabbage|CsoundSynthesizer)>/i)).trim();

  const { specs: bsbSpecs, buttons, presets: bsbPresets } = bsbWidgets(text);
  // CsoundQt files that load a stored preset at start (chnset N, "_SetPresetIndex"):
  // the sound CsoundQt makes comes from that preset, not from the values the
  // widgets were saved with — so those become the defaults.
  const presetIdx = text.match(/chnset\s+(\d+)\s*,\s*"_SetPresetIndex"/)?.[1];
  const preset = presetIdx != null ? bsbPresets[presetIdx] : null;
  if (preset) {
    let applied = 0;
    for (const sp of bsbSpecs) {
      const v = preset[`${sp.uuid}:${sp.axis}`];
      if (v != null) { sp.def = v; applied++; }
    }
    if (applied) changes.push(`defaults from CsoundQt preset ${presetIdx}`);
  }
  // CsoundQt event buttons that start something (not stop/reset/panic ones).
  const starts = buttons.filter((b) => b.event && !/\bstop\b|reset|kill|clear|panic|\bend\b/i.test(b.text));
  const specs = [...cabbageWidgets(text), ...bsbSpecs];
  if (specs.length) changes.push('GUI controls → chn_k parameters');

  const orc = (csd.match(/<CsInstruments>([\s\S]*?)<\/CsInstruments>/i) || [, ''])[1];
  const read = new Set([...orc.matchAll(/(?:chnget|invalue|cabbageGetValue)(?::\w)?\s*\(?\s*"([^"]+)"/g)].map((m) => m[1]));
  // Channels the code already declares WITH a range keep their declaration; a
  // bare `chn_k "x", 3` (no range) is dropped and replaced from the widget.
  const declared = new Set();
  const bareDecl = new Map();   // name → original line
  for (const m of orc.matchAll(/^[ \t]*chn_?k\s*\(?\s*"([^"]+)"\s*,([^;\n]*)/gm)) {
    if (m[2].split(',').filter((x) => x.trim()).length >= 5) declared.add(m[1]);
    else bareDecl.set(m[1], m[0]);
  }

  // Channels read as strings (file pickers…) are not numeric parameters, nor
  // are CsoundQt's reserved _Names (_Browse, _Play…).
  const strings = new Set([...orc.matchAll(/(?:^|\s)S\w*\s+(?:chnget|invalue)\s+"([^"]+)"|chnget:S\s*\(\s*"([^"]+)"/gm)].map((m) => m[1] || m[2]));
  // A widget counts as read if the code names it at all — some files read
  // through macros (k$NAME chnget $NAME), which the chnget scan can't see.
  // A quoted name that chnget never reads is passed to something else (a
  // meter UDO, chnset) — not a parameter.
  const esc = (name) => name.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
  const mentioned = (name) => read.has(name)
    || (!orc.includes(`"${name}"`) && new RegExp(`(^|[^\\w])${esc(name)}([^\\w]|$)`).test(orc));
  // …but a channel the code only writes (chnset/outvalue: meters, displays) isn't one.
  const written = new Set([...orc.matchAll(/(?:chnset|outvalue)(?::\w)?\s*\(?[^"\n]*,\s*"([^"]+)"/g)].map((m) => m[1]));
  const byName = new Map();
  for (const s of specs) {
    if (byName.has(s.name) || declared.has(s.name) || strings.has(s.name) || s.name.startsWith('_') || !mentioned(s.name)) continue;
    if (written.has(s.name) && !read.has(s.name)) continue;
    byName.set(s.name, s);
  }

  for (const [name, line] of bareDecl) {
    if (!byName.has(name)) continue;
    csd = csd.replace(line, `;cdp-web: ${line.trim()}   ; (declared with a range below)`);
  }

  // Constant chnset → parameter default; comment the line out.
  let initDefaults = 0;
  csd = csd.replace(/^([ \t]*)(chnset\s+(-?[\d.]+(?:[eE][-+]?\d+)?)\s*,\s*"([^"]+)"[^\n]*)$/gm, (all, ind, line, v, name) => {
    const s = byName.get(name);
    if (!s) return all;
    s.def = +v; initDefaults++;
    return `${ind};cdp-web: ${line}   ; (now this parameter's default)`;
  });
  if (initDefaults) changes.push('init-time chnset values → parameter defaults');

  // A power/play switch left off would render silence offline: default it on.
  // Only a switch that IS the instrument's power/play control — named or
  // captioned exactly so. ("Filter On/Off" and the like are features, left as authored.)
  const POWER = /^(on.?off|onoff|on|play\w*|start\w*|go|run|power|active|enable\d*|enabled)$/i;
  for (const s of byName.values()) {
    if (s.int && s.min === 0 && s.max === 1 && s.def === 0
      && (POWER.test(s.name) || /^\s*(on\s*\/\s*off|on|play|start|power)\b/i.test(s.label || ''))) {
      s.def = 1;
      if (!changes.includes('on/off switch defaults to on')) changes.push('on/off switch defaults to on');
    }
  }

  // Input-source selectors ("1 Live · 2 Tone · 3 Noise", "… 4 test"): in cdp-web
  // the cable is the live input, so pick it over the built-in test signals.
  // (Effects only: an instrument's "live" option makes the input its exciter.)
  for (const s of /(^|\/)Instruments\//.test(rel) ? [] : byName.values()) {
    if (!s.choices || !/\b(test|tone|noise|file|synth)\b/i.test(s.choices)) continue;
    const opts = s.choices.split(' · ').map((c) => { const m = c.match(/^(-?[\d.]+)\s+(.*)$/); return m && { v: +m[1], t: m[2] }; }).filter(Boolean);
    const live = opts.find((o) => /^live\b|^input$|^audio in/i.test(o.t)) || opts.find((o) => /^mixed$/i.test(o.t));
    if (live && live.v !== s.def) {
      s.def = live.v;
      if (!changes.includes('input selector → live input')) changes.push('input selector → live input');
    }
  }

  for (const [name, [lo, hi]] of Object.entries(RANGES[rel] || {})) {
    const s = byName.get(name);
    if (s) { s.min = lo; s.max = hi; s.def = Math.min(hi, Math.max(lo, s.def)); if (!changes.includes('ranges limited to what runs safely')) changes.push('ranges limited to what runs safely'); }
  }
  for (const [name, v] of Object.entries(OVERRIDES[rel] || {})) {
    const s = byName.get(name);
    if (s) { s.def = v; if (!changes.includes('defaults adjusted to sound offline')) changes.push('defaults adjusted to sound offline'); }
  }

  // Cabbage host channels: tempo becomes a parameter; transport reads "playing".
  if (read.has('HOST_BPM') && !byName.has('HOST_BPM') && !declared.has('HOST_BPM')) {
    byName.set('HOST_BPM', { name: 'HOST_BPM', label: 'Tempo (BPM) — was the host tempo', min: 40, max: 240, def: 120 });
    changes.push('host tempo → Tempo parameter');
  }
  const hostSets = read.has('IS_PLAYING') ? 'chnset 1, "IS_PLAYING"   ; cdp-web: the host transport is always rolling\n' : '';

  // chn_k block — in sections (`; @group`) when there are many parameters.
  const all = [...byName.values()];
  const grouped = all.length > 12;
  if (grouped) familyGroups(all);
  const ordered = grouped ? (() => {
    const secs = new Map([['', []]]);
    for (const sp of all) { const g = sp.group || ''; if (!secs.has(g)) secs.set(g, []); secs.get(g).push(sp); }
    if (secs.size === 2 && secs.get('').length === 0) return all;   // one named section only: no headers needed
    // Overflow ("More") follows the main controls directly.
    const order = ['', ...(secs.has('More') ? ['More'] : []), ...[...secs.keys()].filter((k) => k && k !== 'More')];
    return order.flatMap((k) => secs.get(k));
  })() : all;
  const lines = [];
  let lastGroup = '';
  for (const s of ordered) {
    if (grouped && (s.group || '') !== lastGroup) {
      lastGroup = s.group || '';
      if (lastGroup) lines.push(`; @group ${lastGroup}`);
    }
    let { min, max, def } = s;
    if (!(max > min)) { if (max < min) [min, max] = [max, min]; else max = min + 1; }
    if (def == null || !Number.isFinite(def)) def = min;
    def = Math.min(max, Math.max(min, def));
    let label = (s.label || s.name).replace(/[;\n\r]/g, ' ').replace(/\s+/g, ' ').trim();
    if (s.choices) {
      const c = s.choices.replace(/[;\n\r]/g, ' ');
      label = (s.label ? s.label + ': ' : '') + c;
      if (label.length > 70) label = label.slice(0, 67) + '…';
    }
    lines.push(`chn_k "${s.name}", 1, ${s.int ? 1 : 2}, ${fmtNum(def)}, ${fmtNum(min)}, ${fmtNum(max)}   ; ${label}`);
  }

  // MIDI notes read by opcode, or delivered into p-fields by --midi-key* options.
  const midi = MIDI_NOTE.test(orc) || /--midi-(key|velocity)/.test(csd.match(/<CsOptions>([\s\S]*?)<\/CsOptions>/i)?.[1] || '');
  let notes = '';
  // An instrument with its own start button is played by that (its "ON" mode
  // uses the GUI pitch); adding MIDI notes as well would double it up.
  if (midi && (!starts.length || forceNotes)) {
    const low = /bass|303|tuba|cello/i.test(rel);
    notes = `; Played from a MIDI keyboard in the original. These notes are played\n; into it instead — edit them freely: ;@note start dur key velocity\n${phrase(low)}\n`;
    changes.push('MIDI keyboard → ;@note phrase');
  }

  const author = (orc.match(/(?:Author|Written by|Programmed by)\s*:?\s*([A-Z][^\n;(,]{2,40})/i)?.[1]?.trim())
    || (text.match(/Iain McCurdy/) ? 'Iain McCurdy' : null)
    || folderAuthor(rel) || col.defaultAuthor || 'unknown';
  const title = prettify(rel);
  const header = [
    `; ${title} — ${col.title}: ${rel}`,
    `; Author: ${author}. Licence: ${col.licenseNote}.`,
    ...(lead && col.license.startsWith('CC') ? ['; Original notice:', ...lead.replace(/^\/\*|\*\/$/g, '').trim().split('\n').map((l) => '; ' + l.trim())] : []),
    `; Adapted for cdp-web (${changes.length ? changes.join('; ') : 'unchanged'}). The original GUI section is not included.`,
  ].join('\n');

  const block = [
    lines.length ? '; ---- parameters (were GUI controls): automatable in the node ----\n' + lines.join('\n') + '\n' : '',
    hostSets,
    notes,
  ].filter(Boolean).join('\n');
  // Header straight after <CsInstruments>; parameter block before the first instr/opcode.
  csd = csd.replace(/<CsInstruments>\s*\n?/i, (m) => `<CsInstruments>\n${header}\n\n`);
  if (block) {
    const at = csd.search(/^[ \t]*(instr|opcode)\b/m);
    csd = at < 0 ? csd.replace(/<\/CsInstruments>/i, block + '\n</CsInstruments>') : csd.slice(0, at) + block + '\n' + csd.slice(at);
  }

  // CsoundQt start buttons: their event line joins the score. Several are
  // staggered a second apart so each can be heard; a one-shot (a shaker you'd
  // click repeatedly) is retriggered every second instead of sounding once.
  const oneShot = REPEAT_HITS.test(rel);
  if (starts.length) {
    const at = (l, t) => l.replace(/^(i\s*"?[\w.]+"?\s+)([\d.]+)(\s+)(-?[\d.]+)/, (m, a, t0, sp, d) => a + +(+t0 + t).toFixed(3) + sp + (oneShot && +d <= 0 ? '1' : d));
    const ev = starts.map((b, k) => b.event.split(/\n/).map((l) => l.trim()).filter(Boolean)
      // +0.1 s: GUI-scanning instruments have published their globals by then.
      .flatMap((l) => (oneShot ? Array.from({ length: 12 }, (_, r) => at(l, k + 0.1 + r)) : [at(l, k + 0.1)])).join('\n')).join('\n');
    csd = csd.replace(/<CsScore>([\s\S]*?)<\/CsScore>/i, (m, sco) => {
      const body = sco.replace(/^\s*e\s*$/m, '');
      return `<CsScore>${body.replace(/\s*$/, '')}\n; (was the "${starts.map((b) => b.text.trim()).join('" / "')}" button${starts.length > 1 ? 's' : ''})\n${ev}\n</CsScore>`;
    });
    changes.push('start button → score event');
  }
  return { code: csd + '\n', title, author, midi, nParams: lines.length, notesOptional: midi && starts.length > 0 && !forceNotes };
}

// ---- licence / attribution file ----------------------------------------------------------
const LICENSE_TEXT = {
  cabbage: `These presets are adapted from the example collection distributed with
[Cabbage](https://github.com/rorywalsh/cabbage) (folder \`Examples\`), by
**Iain McCurdy** (2012–2016), as further adapted for Csound 7 in apeCsound.

They are licensed under **Creative Commons Attribution-NonCommercial-ShareAlike
4.0 International** (CC BY-NC-SA 4.0):
https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode

- **Attribution** — credit Iain McCurdy, link the licence, say what changed.
  Each file's header names its author and source file and lists the changes
  made for cdp-web.
- **NonCommercial** — they may not be used for commercial purposes.
- **ShareAlike** — modified versions must be shared under the same licence.

This folder is **not** part of cdp-web's AGPL-3.0 code and is **not** covered
by the additional grants in EXCEPTIONS.md. Builds intended for commercial
distribution must leave it out (\`node scripts/bundle.mjs\` does, unless run
with \`--with-nc-examples\`).`,
  csoundqt: `These presets are adapted from the example collection distributed with
[CsoundQt](https://github.com/CsoundQt/CsoundQt), as further adapted for
Csound 7 in apeCsound. Authors are named in each file's header (Iain McCurdy's
collection as adapted for CsoundQt by René, Joachim Heintz, Michael Gogins and
others).

CsoundQt and its examples are licensed under the GNU GPL v3 or, at your option,
the GNU LGPL v2.1. They are used here under the **GNU Lesser General Public
License, version 2.1 or later** — the same licence as Csound itself:
https://www.gnu.org/licenses/old-licenses/lgpl-2.1.html
(\`Circle_Map\` states its own licence, the GNU LGPL v3, by Michael Gogins.)

This folder is not part of cdp-web's AGPL-3.0 code and is not covered by the
grants in EXCEPTIONS.md; it keeps its own licence. Each file's header lists
the changes made for cdp-web.`,
};

function licenseDoc(id, col, index) {
  const rows = index.map((p) => `| ${p.label} | ${p.group} | ${p.kind} | ${p.author} | \`${p.source}\` |`).join('\n');
  return `# ${col.title} — licence and credits\n\n${LICENSE_TEXT[id]}\n\nGenerated by \`scripts/port-csound-examples.mjs\`.\n\n` +
    `| Preset | Category | Kind | Author | Original file |\n| --- | --- | --- | --- | --- |\n${rows}\n`;
}

// ---- driver ---------------------------------------------------------------------------
function walk(dir) {
  const out = [];
  for (const name of readdirSync(dir)) {
    const p = join(dir, name);
    if (statSync(p).isDirectory()) out.push(...walk(p));
    else if (name.endsWith('.csd')) out.push(p);
  }
  return out.sort();
}

function pool(jobs, n) {
  const results = new Array(jobs.length);
  let next = 0;
  const run = () => new Promise((resolveAll) => {
    let w = null, timer = null;
    const spawn = () => { w = new Worker(here); };
    spawn();
    const step = () => {
      if (next >= jobs.length) { w.terminate(); resolveAll(); return; }
      const i = next++;
      let done = false;
      const finish = (r) => {
        if (done) return; done = true; clearTimeout(timer); w.removeAllListeners('message'); w.removeAllListeners('error');
        results[i] = r; step();
      };
      timer = setTimeout(() => { w.terminate(); spawn(); finish({ ok: false, error: 'timed out (30 s)' }); }, 30000);
      w.once('message', finish);
      w.once('error', (e) => { spawn(); finish({ ok: false, error: 'engine crashed: ' + e.message }); });
      w.postMessage({ code: jobs[i].code });
    };
    step();
  });
  return Promise.all(Array.from({ length: n }, run)).then(() => results);
}

async function main() {
  // --show <file.csd>: print one conversion (for triage) and exit.
  const showAt = process.argv.indexOf('--show');
  if (showAt > 0) {
    const file = process.argv[showAt + 1];
    const id = /CsoundQT/i.test(file) ? 'csoundqt' : 'cabbage';
    const col = collections(dirname(dirname(file)))[id];
    const rel = file.split(id === 'csoundqt' ? 'CsoundQT/' : 'Cabbage/').pop();
    console.log(convert(readFileSync(file, 'utf8'), { rel, col, collection: id }).code);
    process.exit(0);
  }
  const src = process.argv[2] || join(process.env.HOME || '', 'Documents/apeCsound/CSD/Examples');
  if (!existsSync(src)) { console.error(`✗ ${src} not found`); process.exit(1); }
  const outRoot = join(root, 'csound-examples');
  const cols = collections(src);
  const jobs = [];
  for (const [id, col] of Object.entries(cols)) {
    for (const file of walk(col.dir)) {
      const rel = relative(col.dir, file).split('\\').join('/');
      if (col.skip(rel)) continue;
      try {
        const c = convert(readFileSync(file, 'utf8'), { rel, col, collection: id });
        const group = rel.includes('/') ? rel.split('/').slice(0, -1).filter((x) => !/^(Effects|Instruments)$/.test(x)).join(' / ') : 'Misc';
        jobs.push({ collection: id, rel, group, ...c });
      } catch (e) {
        jobs.push({ collection: id, rel, convertError: e.message });
      }
    }
  }
  const toRun = jobs.filter((j) => !j.convertError);
  console.log(`converted ${toRun.length}/${jobs.length}; rendering each in the engine…`);
  const workers = Math.max(1, Math.min(6, cpus().length - 1));
  const results = await pool(toRun, workers);
  toRun.forEach((j, i) => { j.result = results[i]; });
  // Files with both a start button and MIDI: if the button alone made nothing,
  // try again with the ;@note phrase added.
  const retry = toRun.filter((j) => !j.result.ok && j.notesOptional);
  if (retry.length) {
    const alt = retry.map((j) => ({ ...j, ...convert(readFileSync(join(cols[j.collection].dir, j.rel), 'utf8'), { rel: j.rel, col: cols[j.collection], collection: j.collection, forceNotes: true }) }));
    const r2 = await pool(alt, workers);
    alt.forEach((a, i) => { if (r2[i].ok) Object.assign(retry[i], a, { result: r2[i] }); });
  }

  for (const id of Object.keys(cols)) {
    const dir = join(outRoot, id);
    rmSync(dir, { recursive: true, force: true });
    mkdirSync(dir, { recursive: true });
    const index = [];
    const used = new Set();
    for (const j of jobs.filter((x) => x.collection === id && x.result?.ok)) {
      let s = slug(j.rel.replace(/\.csd$/, '').split('/').pop());
      while (used.has(s)) s += '-2';
      used.add(s);
      writeFileSync(join(dir, s + '.csd'), j.code);
      index.push({ id: `${id}/${s}`, label: j.title, group: j.group, kind: j.result.spec.nSources ? 'effect' : 'generator',
        file: s + '.csd', source: j.rel, author: j.author, params: j.result.spec.params, midi: j.midi || undefined });
    }
    writeFileSync(join(dir, 'index.json'), JSON.stringify({ collection: id, title: cols[id].title, license: cols[id].license, presets: index }, null, 1) + '\n');
    writeFileSync(join(dir, 'LICENSE.md'), licenseDoc(id, cols[id], index));
    console.log(`✓ ${id}: ${index.length} presets → csound-examples/${id}/`);
  }
  const failed = jobs.filter((j) => j.convertError || !j.result?.ok);
  if (failed.length) {
    console.log(`\n${failed.length} not ported:`);
    for (const j of failed) console.log(`  ✗ ${j.collection}/${j.rel}: ${j.convertError || j.result?.error}`);
  }
  process.exit(0);
}

if (isMainThread) await main();
