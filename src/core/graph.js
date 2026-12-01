// Patcher execution engine: a typed node graph run on demand from an Output node.
// Pure consumer of the cdp-wasm package; the patcher (patcher.js) owns the DOM and
// builds the node/edge model this operates on.
//
// Phase 1 is audio-domain: cables carry WAV bytes. Transform nodes run through
// applyEffect() (which internally handles spectral effects via pvoc anal/synth),
// so spectral effects work today as audio-in/audio-out. Phase 2 adds explicit
// PVOC Analyse/Resynthesise nodes + a 'spectral' cable kind for faithful, no-
// round-trip spectral chains.
import { EFFECTS, applyEffect, buildArgs, paramRange, programsFor, conformChannels, conformRate, decodeAudio, encodeWav, GENERATORS, genById, applyGenerator, pvocAnalArgs } from 'cdp-wasm';
import { log, wavDuration, parseBrk, axisFlags } from '../ui/ui.js';
import { renderFaust } from '../dsp/faust.js';
import { renderCsound } from '../dsp/csound.js';
import { renderBinauralPannerWav, renderHoaBinauralSadWav, renderHoaDecodeSadWav, renderHoaEncodeGestureWav, renderHoaRotateGestureWav, renderVbapGestureWav, SPATIAL_POSITION_PARAMS, SPATIAL_ROTATION_PARAMS, SPATIAL_ROOM_PARAMS, renderRoomWav, renderConvolutionWav } from '../dsp/spatial.js';
// Synthesis generators now live in the package (single source of truth); re-export
// so the patcher can keep importing them from here.
export { GENERATORS, genById, applyGenerator };
import { getBpm } from '../data/tempo.js';
import { getPvoc } from '../data/pvoc.js';

// The length (seconds) a generator's normalised-time envelopes are stretched over.
// Most generators have a Duration param. A few take their length from their data
// instead — synfilt's pitch line / chord ends at the last line's time — so with no
// `dur` we read the first number of the last data line, and fall back to 2s when
// that is not a time (a multisynth score line starts with an instrument name).
export function genDuration(spec, values, data) {
  const d = Number(values?.dur);
  if (d > 0) return d;
  if (!spec?.params?.some((p) => p.name === 'dur') && typeof data === 'string') {
    const last = data.split('\n').map((l) => l.trim()).filter(Boolean).pop();
    const t = last ? Number(last.split(/\s+/)[0]) : NaN;
    if (t > 0) return t;
  }
  return 2;
}

// Convert an editor envelope's points to a CDP "time value" breakpoint file,
// denormalising each axis independently per its flags (see axisFlags):
//   value: vnorm → scaled across the target param's [min,max]; else passed as-is.
//   time:  tnorm → scaled over `dur` seconds; else seconds, or beats→seconds.
// CDP only knows real seconds and real values, so this is where the editor's
// normalised/tempo conveniences are resolved.
//
// CDP rejects a brk file whose times aren't strictly increasing. Times are
// written at 3-decimal precision, so two authored points less than a millisecond
// apart (easy to make with the freehand draw tool) round to the same value and
// would error — drop any point whose rounded time isn't past the last one kept.
export function envToBrk(pts, p, dur, flags = {}) {
  const { vnorm, tnorm, tunit } = axisFlags(flags);
  const lo = p ? p.min : 0, hi = p ? p.max : 1, span = (hi - lo) || 1;
  const k = 60 / getBpm();
  const rows = [];
  let last = -Infinity;
  for (const [x, y] of pts) {
    const tSec = tnorm ? x * (dur || 1) : (tunit === 'beat' ? x * k : x);
    const t = +tSec.toFixed(3);
    if (t <= last) continue;   // strictly increasing — collapse sub-millisecond collisions
    last = t;
    const v = (vnorm && p) ? lo + y * span : y;
    rows.push(`${t.toFixed(3)} ${+(+v).toFixed(4)}`);
  }
  return rows.join('\n');
}

// Like envToBrk, but returns denormalised [time, value] points (real seconds,
// real values) instead of CDP brk text — for Faust nodes, which sample envelopes
// per render block rather than reading a .brk file. Same axis semantics, and the
// same monotonic-time guard so a zero-width segment can't break the sampler.
export function envToPoints(pts, p, dur, flags = {}) {
  const { vnorm, tnorm, tunit } = axisFlags(flags);
  const lo = p ? p.min : 0, hi = p ? p.max : 1, span = (hi - lo) || 1;
  const k = 60 / getBpm();
  const out = [];
  let last = -Infinity;
  for (const [x, y] of pts) {
    const t = tnorm ? x * (dur || 1) : (tunit === 'beat' ? x * k : x);
    if (t <= last) continue;   // strictly increasing times
    last = t;
    out.push([t, (vnorm && p) ? lo + y * span : y]);
  }
  return out;
}

// A normalised (0–1) envelope resolves against its parameter's range, so a node
// whose ranges are unlocked has to scale against the unlocked span — otherwise a
// curve drawn over the full engine range would render against the curated one.
// Mirrors paramRow's envRange() in ui.js; keep the two in step.
const envParam = (node, p) => (p && node.state?.unlocked
  ? { ...p, ...paramRange(p, node.state.values || {}, { unlocked: true }) }
  : p);

export const byId = Object.fromEntries(EFFECTS.map((e) => [e.id, e]));

// ---- model helpers ----------------------------------------------------------
// node = { id, type:'source'|'transform'|'rawTransform'|'pvocAnalyse'|'pvocResynth'|'output'|'log'|'pick'|'gather'
//                   |'subpatch'|'inlet'|'outlet',
//          x, y, parent?, source?:{kind,wav}, effectId?, state?:{values,envs}, raw?:{program,args,data},
//          inPorts:[{name,kind,accepts?}], outPort:{name,kind}|null, outPorts?:[{name,kind}] }
// edge = { id, from:{node,port}, to:{node,port}, kind }
// Port kinds: 'audio' | 'spectral' | 'breakpoint' | 'bank' (a set of sounds —
// {outputs:[wav bytes], names:[string]} — from a multi-output effect or Gather).
// Audio inputs accept any number of cables; the runner sums them implicitly at
// unity gain (see mixAudio). Other kinds are one cable per input.
//
// Sub-patchers: the patch stays one flat graph at run time. A node's `parent` is
// the id of the 'subpatch' node it lives in (null/undefined at the top level),
// and cables only ever join nodes with the same parent. A sub-patcher's ports
// come from the 'inlet' / 'outlet' nodes inside it, matched by io.name: its
// input port `in1` is read by the inlet whose io.name is 'in1', and its output
// port `out2` is whatever reaches the outlet whose io.name is 'out2'. A
// sub-patcher is the one node with several outputs (outPorts).

export const inEdge = (patch, nodeId, port) =>
  patch.edges.find((e) => e.to.node === nodeId && e.to.port === port);
export const inEdges = (patch, nodeId, port) =>
  patch.edges.filter((e) => e.to.node === nodeId && e.to.port === port);

// Every output port of a node: a sub-patcher's several, else the single outPort.
export const outPortsOf = (node) => node.outPorts || (node.outPort ? [node.outPort] : []);

export const portKind = (node, portName) => {
  const o = outPortsOf(node).find((x) => x.name === portName);
  if (o) return o.kind;
  let p = (node.inPorts || []).find((x) => x.name === portName);
  if (!p) p = (node.paramPorts || []).find((x) => x.name === portName); // breakpoint→param ports
  return p ? p.kind : null;
};

// Can this input port take a cable of `kind`? An in-port may declare
// accepts:[...] to take several kinds (e.g. Output takes audio or bank);
// without it, only its own kind matches.
export const portAccepts = (node, portName, kind) => {
  const p = (node.inPorts || []).find((x) => x.name === portName);
  if (p) return (p.accepts || [p.kind]).includes(kind);
  return portKind(node, portName) === kind;
};

// ---- auto-layout -------------------------------------------------------------
// Lay a node graph out left-to-right as a layered DAG (signal flows rightward):
// each node sits one column right of its furthest upstream node, and columns are
// stacked vertically and centred. A few barycentre sweeps order each column to
// reduce cable crossings (e.g. a two-input morph's two sources line up with its
// two analyse nodes). Pure: takes measured sizes, returns id -> {x,y}; the caller
// applies and clamps them to the desktop.
//
//   items: [{ id, w, h }]   edges: [{ from:{node}, to:{node} }]
export function layoutGraph(items, edges, opts = {}) {
  const { startX = 24, startY = 20, colGap = 56, rowGap = 26 } = opts;
  const byId = new Map(items.map((n) => [n.id, n]));
  const succ = new Map(items.map((n) => [n.id, []]));
  const pred = new Map(items.map((n) => [n.id, []]));
  for (const e of edges) {
    const f = e.from.node, t = e.to.node;
    if (!byId.has(f) || !byId.has(t) || f === t) continue;
    succ.get(f).push(t); pred.get(t).push(f);
  }
  // Kahn topological order (graph is acyclic by construction)
  const indeg = new Map(items.map((n) => [n.id, pred.get(n.id).length]));
  const queue = items.filter((n) => indeg.get(n.id) === 0).map((n) => n.id);
  const order = [];
  while (queue.length) {
    const u = queue.shift(); order.push(u);
    for (const v of succ.get(u)) { indeg.set(v, indeg.get(v) - 1); if (indeg.get(v) === 0) queue.push(v); }
  }
  for (const n of items) if (!order.includes(n.id)) order.push(n.id); // any cycle leftovers
  // longest-path layering: a node is one past its furthest predecessor
  const layer = new Map(items.map((n) => [n.id, 0]));
  for (const u of order) for (const v of succ.get(u)) layer.set(v, Math.max(layer.get(v), layer.get(u) + 1));
  const layers = [];
  for (const n of items) (layers[layer.get(n.id)] ||= []).push(n.id);

  // order within each layer by the mean index of its predecessors in the layer
  // to its left (barycentre heuristic), a few sweeps for stability
  const idx = new Map();
  const reindex = () => { for (const L of layers) L && L.forEach((id, i) => idx.set(id, i)); };
  reindex();
  for (let sweep = 0; sweep < 4; sweep++) {
    for (let L = 1; L < layers.length; L++) {
      const arr = layers[L]; if (!arr) continue;
      const bc = (id) => {
        const ps = pred.get(id).filter((p) => layer.get(p) === L - 1);
        return ps.length ? ps.reduce((s, p) => s + (idx.get(p) || 0), 0) / ps.length : (idx.get(id) || 0);
      };
      arr.sort((a, b) => bc(a) - bc(b)); reindex();
    }
  }

  // column x from measured widths; column height for vertical centring
  const colW = layers.map((L) => (L ? Math.max(...L.map((id) => byId.get(id).w)) : 0));
  const colX = []; let x = startX;
  for (let L = 0; L < layers.length; L++) { colX[L] = x; x += colW[L] + colGap; }
  const colH = layers.map((L) => (L ? L.reduce((s, id) => s + byId.get(id).h, 0) + rowGap * (L.length - 1) : 0));
  const maxH = Math.max(0, ...colH);

  const pos = new Map();
  for (let L = 0; L < layers.length; L++) {
    const arr = layers[L]; if (!arr) continue;
    let y = startY + (maxH - colH[L]) / 2;
    for (const id of arr) { pos.set(id, { x: colX[L], y }); y += byId.get(id).h + rowGap; }
  }
  return pos;
}


// Implicit unity-gain mix for several cables landing on one audio input: conform
// sample rates to the first source, sum into max(channels) width (mono sources
// feed every channel; wider sources map channel-for-channel), length = the
// longest. Sources sum at unity like a DAW bus — the WAV is 32-bit float, so a
// hot sum doesn't clip in the file; balance upstream or with an explicit Mix
// node when unity isn't wanted.
function mixAudio(results) {
  const rate = decodeAudio(results[0].bytes).sampleRate;
  const decoded = results.map((r) => decodeAudio(conformRate(r.bytes, rate)));
  const nch = Math.max(...decoded.map((d) => d.channelData.length));
  const len = Math.max(...decoded.map((d) => d.channelData[0].length));
  const mixed = Array.from({ length: nch }, () => new Float32Array(len));
  for (const d of decoded) {
    const mono = d.channelData.length === 1;
    for (let c = 0; c < nch; c++) {
      const src = mono ? d.channelData[0] : d.channelData[c];
      if (!src) continue;
      const out = mixed[c];
      for (let i = 0; i < src.length; i++) out[i] += src[i];
    }
  }
  return { kind: 'audio', bytes: encodeWav({ sampleRate: rate, channelData: mixed }), dur: len / rate };
}

// Can `start` reach `target` by following edges output→input? (used for cycle test)
function reaches(patch, start, target) {
  const seen = new Set(); const stack = [start];
  while (stack.length) {
    const n = stack.pop();
    if (n === target) return true;
    if (seen.has(n)) continue; seen.add(n);
    for (const e of patch.edges) if (e.from.node === n) stack.push(e.to.node);
  }
  return false;
}

// Validate a proposed connection output(from) -> input(to). Returns {ok} or {ok:false,reason}.
export function validateConnection(patch, from, to) {
  if (from.node === to.node) return { ok: false, reason: 'same window' };
  const fn = patch.nodes.get(from.node), tn = patch.nodes.get(to.node);
  if (!fn || !tn) return { ok: false, reason: 'missing node' };
  if ((fn.parent ?? null) !== (tn.parent ?? null)) return { ok: false, reason: 'the windows are in different sub-patchers' };
  const fk = portKind(fn, from.port), tk = portKind(tn, to.port);
  if (!fk || !tk) return { ok: false, reason: 'missing port' };
  if (!portAccepts(tn, to.port, fk)) return { ok: false, reason: `type mismatch (${fk} → ${tk})` };
  const existing = inEdges(patch, to.node, to.port);
  if (existing.some((e) => e.from.node === from.node && e.from.port === from.port))
    return { ok: false, reason: 'already connected' };
  if (existing.length) {
    // Audio inputs take any number of cables — they sum implicitly at run time.
    // Everything else (spectral, breakpoint, bank) stays one cable per input.
    const kinds = existing.map((e) => portKind(patch.nodes.get(e.from.node), e.from.port));
    if (fk !== 'audio' || kinds.some((k) => k !== 'audio'))
      return { ok: false, reason: 'input already connected' };
  }
  if (reaches(patch, to.node, from.node)) return { ok: false, reason: 'would create a cycle' };
  return { ok: true };
}

// ---- runner -----------------------------------------------------------------
export class GraphRunner {
  // onNode(id, result) fires once per node as it resolves during a run — lets the
  // UI show each upstream node's computed audio (e.g. generator previews), not
  // just the final output. `sampleRate` is the session rate at which generators
  // (CDP + Faust) synthesise; the host updates it when the user changes it.
  constructor(cdp, onNode = null) { this.cdp = cdp; this.onNode = onNode; this.sampleRate = 44100; }

  // Resolve the result at `outputId` by pulling its upstream graph. Memoised per
  // run (a fan-out source executes once). The graph is acyclic by construction
  // (validateConnection rejects cycles), so no cycle guard is needed here.
  // Returns the node result: {kind:'audio', bytes, dur} or
  // {kind:'bank', outputs:[Uint8Array], names:[string]} — callers branch on kind.
  async run(patch, outputId, port) {
    const n = patch.nodes.get(outputId);
    return this._resolve(patch, outputId, new Map(), port ?? (n ? outPortsOf(n)[0]?.name : undefined));
  }

  // `port` names which output is wanted. Only a sub-patcher has several, so only
  // its results are memoised per port (two outlets are two different signals);
  // every other node is memoised once whichever port is asked for.
  _resolve(patch, id, memo, port) {
    const node = patch.nodes.get(id);
    if (node?.type === 'subpatch' && port == null) port = outPortsOf(node)[0]?.name;   // no port named: its first output
    const key = node?.type === 'subpatch' ? `${id}:${port}` : id;
    if (memo.has(key)) return memo.get(key);
    const pr = this._exec(patch, id, memo, port);
    memo.set(key, pr);
    if (this.onNode) pr.then((r) => this.onNode(id, r, port)).catch(() => {});   // notify on success; errors surface via run()
    return pr;
  }

  // Everything cabled into one input of `node`, resolved: null when nothing is
  // (or nothing that produced a result — an unconnected sub-patcher inlet
  // resolves to null), the one result, or the implicit mix of several audio cables.
  async _input(patch, node, port, memo) {
    const list = inEdges(patch, node.id, port);
    if (!list.length) return null;
    const results = (await Promise.all(list.map((e) => this._resolve(patch, e.from.node, memo, e.from.port)))).filter((r) => r != null);
    if (!results.length) return null;
    if (results.length === 1) return results[0];
    // Several cables on one audio input → implicit unity-gain mix.
    if (results.some((r) => r.kind !== 'audio'))
      throw new Error('only audio inputs can take several cables');
    log(`mix: ${results.length} sounds at ${node.type === 'transform' ? (byId[node.effectId]?.label || node.type) : node.type} · ${port}`);
    return mixAudio(results);
  }

  async _exec(patch, id, memo, port) {
    const node = patch.nodes.get(id);
    if (!node) throw new Error('missing node ' + id);
    const get = (p) => this._input(patch, node, p, memo);
    switch (node.type) {
      case 'subpatch': {
        // The output named `port` is whatever reaches the outlet of that name.
        let outlet = null;
        for (const c of patch.nodes.values()) if (c.parent === id && c.type === 'outlet' && c.io?.name === port) { outlet = c; break; }
        if (!outlet) throw new Error(`sub-patcher ${node.name || id} has no output '${port}'`);
        return this._resolve(patch, outlet.id, memo);
      }
      case 'outlet': return get('in');
      case 'inlet': {
        // Reads the parent sub-patcher's matching input — so several audio cables
        // into a sub-patcher input are summed there, as on any audio input.
        const parent = node.parent != null ? patch.nodes.get(node.parent) : null;
        return parent ? this._input(patch, parent, node.io?.name, memo) : null;
      }
      case 'source':
        // Right after a reload the audio may still be arriving (store lookup,
        // URL fetch, file decode) — n.loading is that fill in flight. Wait for
        // it rather than failing a play pressed a beat too early.
        if (node.loading) await node.loading;
        if (!node.source || !node.source.wav) throw new Error('Source is empty — load a sound file');
        return { kind: 'audio', bytes: node.source.wav, dur: wavDuration(node.source.wav) };
      case 'generator': {
        const spec = genById[node.genId];
        if (!spec) throw new Error('unknown generator ' + node.genId);
        // Envelopes (inline + breakpoint windows cabled to param ports), scaled
        // over the generator's own duration, become brk files for env-capable params.
        const dur = genDuration(spec, node.state?.values, node.data);
        const merged = this._mergeBrk(node, spec.params, dur, await this._gatherBrk(patch, node, spec, dur, memo));
        const brk = {};
        for (const [name, text] of Object.entries(merged)) {
          if (spec.params.some((p) => p.name === name && p.env)) brk[name] = text;
        }
        await this.cdp.load(spec.program);
        log(`generate: ${spec.label} (${spec.program})`);
        const wav = await applyGenerator(this.cdp, spec, node.state?.values || {}, { brk, data: node.data, sampleRate: this.sampleRate });
        return { kind: 'audio', bytes: wav, dur: wavDuration(wav) };
      }
      case 'breakpoint': {
        const bp = node.bp || {};
        const pts = parseBrk(bp.text);
        return { kind: 'breakpoint', ...axisFlags(bp), pts: pts.length >= 2 ? pts : [[0, 0.5], [1, 0.5]] };
      }
      case 'output': {
        const i = await get('in');
        if (!i) throw new Error('Output has nothing connected to its input');
        return i;
      }
      case 'pvocAnalyse': {
        const i = await get('in');
        if (!i || i.kind !== 'audio') throw new Error('PVOC Analyse needs an audio input');
        // Analysed at the patch's spectral settings (Options ▸ Spectral analysis).
        const ana = (await this.cdp.process('pvoc', pvocAnalArgs(getPvoc()), conformChannels(i.bytes, 'mono'), { outExt: 'ana' })).bytes;
        return { kind: 'spectral', bytes: ana, dur: i.dur };
      }
      case 'pvocResynth': {
        const i = await get('in');
        if (!i || i.kind !== 'spectral') throw new Error('PVOC Resynthesise needs a spectral input');
        const wav = (await this.cdp.process('pvoc', ['synth', '$IN', '$OUT'], i.bytes, { inExt: 'ana' })).bytes;
        return { kind: 'audio', bytes: wav, dur: i.dur };
      }
      case 'transform': {
        const eff = byId[node.effectId];
        if (!eff) throw new Error('unknown effect ' + node.effectId);
        const a = await get('in'), b = await get('in2'), bank = await get('bank');
        const brk = await this._gatherBrk(patch, node, eff, (a && a.dur) || 1, memo);
        // pipeline effects (pitch octmove/altharms) are audio-in → audio-out
        // despite domain:'spectral': applyEffect's pipeline branch does its own
        // pvoc analysis internally, so they run through the sound path.
        return eff.domain === 'spectral' && !eff.pipeline ? this._transformSpectral(node, eff, a, b, brk) : this._transformSound(node, eff, a, b, brk, bank);
      }
      case 'pick': {
        const i = await get('in');
        if (!i || i.kind !== 'bank') throw new Error('Pick needs a bank input (a multi-output effect)');
        if (!i.outputs.length) throw new Error('Pick: the bank is empty');
        const idx = Math.max(0, Math.min(i.outputs.length - 1, (Number(node.state?.values?.index) || 1) - 1));
        const bytes = i.outputs[idx];
        return { kind: 'audio', bytes, dur: wavDuration(bytes) };
      }
      case 'gather': {
        const outputs = [], names = [];
        for (const p of node.inPorts || []) {
          const r = await get(p.name);
          if (r && r.kind === 'audio') { outputs.push(r.bytes); names.push(`${p.name}.wav`); }
        }
        if (!outputs.length) throw new Error('Gather has no connected sounds');
        return { kind: 'bank', outputs, names };
      }
      case 'rawTransform': return this._raw(node, await get('in'), await get('in2'));
      case 'spatialBinauralPanner': return this._spatialBinauralPanner(patch, node, await get('in'), memo);
      case 'spatialVbap': return this._spatialVbap(patch, node, await get('in'), memo);
      case 'spatialHoaEncode': return this._spatialHoaEncode(patch, node, await get('in'), memo);
      case 'spatialHoaRotate': return this._spatialHoaRotate(patch, node, await get('in'), memo);
      case 'spatialHoaBinaural': return this._spatialHoaBinaural(node, await get('in'));
      case 'spatialHoaDecode': return this._spatialHoaDecode(node, await get('in'));
      case 'spatialRoom': return this._spatialRoom(patch, node, await get('in'), memo);
      case 'spatialConvolver': return this._spatialConvolver(node, await get('in'), await get('ir'));
      case 'faust':
      case 'csound': {
        // I/O is whatever the compiled code declares: with no audio inputs it's a
        // generator (renders `dur`); otherwise an effect. The code may declare
        // several separate input cables (Faust's cdp_inputs, Csound's "inN.wav")
        // — gather them all in port order.
        const ins = [];
        for (const p of node.inPorts || []) {
          const r = await get(p.name);
          if (r && r.kind === 'audio') ins.push(r);
        }
        const dur = Number(node.state?.values?.dur) || 3;
        const refDur = (ins[0] && ins[0].dur) || dur;   // scale time-normalised envelopes
        const mod = await this._faustEnvs(patch, node, { params: node.params || [] }, refDur, memo);
        log(`${node.type}: ${node.codeKind || node.faustKind || 'dsp'}`);
        // sampleRate only applies when there are no inputs (generator); for an
        // effect the renderer adopts the input file's rate and ignores this.
        const render = node.type === 'csound' ? renderCsound : renderFaust;
        const wav = await render({ code: node.code, values: node.state?.values || {}, mod, dur, inputWavs: ins.map((i) => i.bytes), sampleRate: this.sampleRate });
        return { kind: 'audio', bytes: wav, dur: wavDuration(wav) };
      }
      default: throw new Error('cannot run node type ' + node.type);
    }
  }

  // Resolve any breakpoint windows cabled into a transform's per-parameter ports,
  // scaling each to that parameter's range and the input duration.
  async _gatherBrk(patch, node, eff, dur, memo) {
    const out = {};
    for (const port of node.paramPorts || []) {
      const e = inEdge(patch, node.id, port.name);
      if (!e) continue;
      const r = await this._resolve(patch, e.from.node, memo, e.from.port);
      if (!r || r.kind !== 'breakpoint') continue;
      const name = port.name.slice('param:'.length);
      const p = (eff.params || []).find((q) => q.name === name);
      if (p) out[name] = envToBrk(r.pts, envParam(node, p), dur, r);
    }
    return out;
  }

  // Resolve a code (Faust/Csound) node's envelopes to {paramName: [[tSec,value],…]}
  // (real units), combining inline state.envs with breakpoint windows cabled to its
  // param ports (cabled wins, matching the CDP path). The renderers sample these
  // per block (Faust) / per k-cycle (Csound).
  async _faustEnvs(patch, node, spec, dur, memo) {
    const out = {};
    for (const [k, e] of Object.entries(node.state?.envs || {})) {
      if (!e || !e.text || !e.text.trim()) continue;
      const p = (spec.params || []).find((q) => q.name === k);
      out[k] = envToPoints(parseBrk(e.text), p, dur, e);
    }
    for (const port of node.paramPorts || []) {
      const ed = inEdge(patch, node.id, port.name);
      if (!ed) continue;
      const r = await this._resolve(patch, ed.from.node, memo, ed.from.port);
      if (!r || r.kind !== 'breakpoint') continue;
      const name = port.name.slice('param:'.length);
      const p = (spec.params || []).find((q) => q.name === name);
      if (p) out[name] = envToPoints(r.pts, p, dur, r);
    }
    return out;
  }

  // Merge a node's inline envelopes (state.envs: {name:{vnorm,tnorm,tunit,text}})
  // with cabled breakpoints (connectedBrk wins). envToBrk resolves each envelope's
  // normalised/tempo axes to the real seconds & values CDP expects.
  _mergeBrk(node, params, dur, connectedBrk) {
    const brk = {};
    for (const [k, e] of Object.entries(node.state?.envs || {})) {
      if (!e || !e.text || !e.text.trim()) continue;
      const p = (params || []).find((q) => q.name === k);
      brk[k] = envToBrk(parseBrk(e.text), envParam(node, p), dur, e);
    }
    Object.assign(brk, connectedBrk || {});
    return brk;
  }

  // Sound-domain transform: audio in -> audio out, via applyEffect (handles
  // mono-split / derive / data / pipeline / two-input / mixfile-chain internally).
  // Multi-input effects (variadicInputs / mixChain.multiInput) can take a bank on
  // their 'bank' port: with 'in' also cabled the whole bank becomes extra.inputs;
  // bank-only wiring uses leaf 0 as the main input and the rest as extras, so
  // e.g. partition → rejoin works over a single cable. multiOut effects return a
  // bank instead of audio.
  async _transformSound(node, eff, inp, inp2, connectedBrk, bank) {
    const takesBank = eff.variadicInputs || (eff.mixChain && eff.mixChain.multiInput);
    const bankWavs = (takesBank && bank && bank.kind === 'bank') ? bank.outputs : [];
    const extra = {};
    if (!inp && bankWavs.length) {
      inp = { bytes: bankWavs[0], dur: wavDuration(bankWavs[0]) };
      extra.inputs = bankWavs.slice(1);
    } else if (bankWavs.length) {
      extra.inputs = bankWavs;
    }
    if (!inp || !inp.bytes) throw new Error(`${eff.label}: connect an audio source to its input`);
    const brk = this._mergeBrk(node, eff.params, (inp && inp.dur) || 1, connectedBrk);
    if (Object.keys(brk).length) extra.brk = brk;
    if (eff.inputs >= 2) extra.in2 = (inp2 && inp2.bytes) || inp.bytes;
    // Any analysis applyEffect makes on the way (pitch pipelines, pitch-derived
    // data, spectral effects wrapped in anal → synth) uses the patch's settings.
    extra.pvoc = getPvoc();
    await this.cdp.load(...programsFor(eff));
    log(`run: ${eff.label} (${eff.program})`);
    const out = await applyEffect(this.cdp, eff, node.state.values || {}, inp.bytes, extra);
    if (eff.multiOut) return { kind: 'bank', outputs: out.outputs, names: out.names };
    // dur from the actual output: effects like tangent/crumble set their own length
    return { kind: 'audio', bytes: out, dur: wavDuration(out) };
  }

  // Spectral-domain transform: spectral in -> spectral out, run directly on .ana
  // (no pvoc round-trip — analysis/synthesis are separate PVOC nodes).
  async _transformSpectral(node, eff, inp, inp2, connectedBrk) {
    if (!inp || inp.kind !== 'spectral') throw new Error(`${eff.label}: needs a spectral input — add a PVOC Analyse node`);
    const merged = this._mergeBrk(node, eff.params, (inp && inp.dur) || 1, connectedBrk);
    const vals = { ...(node.state?.values || {}) };
    const brkInputs = {};
    for (const [name, t] of Object.entries(merged)) {
      const path = `/brk_${name}.brk`;
      brkInputs[path] = new TextEncoder().encode(t);
      vals[name] = path;
    }
    const args = buildArgs(eff, vals).map((a) =>
      a === '$IN' ? '/in.ana' : a === '$IN2' ? '/in2.ana' : a === '$OUT' ? '/out.ana' : a === '$DATA' ? '/data.txt' : a);
    const inputs = { '/in.ana': inp.bytes, ...brkInputs };
    if (eff.inputs >= 2) inputs['/in2.ana'] = (inp2 && inp2.bytes) || inp.bytes;
    if (eff.data) { const d = eff.data(vals); inputs['/data.txt'] = typeof d === 'string' ? new TextEncoder().encode(d) : d; }
    await this.cdp.load(...programsFor(eff));
    log(`run: ${eff.label} (spectral)`);
    const res = await this.cdp.run(eff.program, args, { inputs, outputs: ['/out.ana'] });
    const out = res.outputs['/out.ana'];
    if (!out) throw new Error(`${eff.label} produced no output (exit ${res.exitCode}).\n${res.stderr || res.stdout}`.trim());
    return { kind: 'spectral', bytes: out, dur: inp.dur };
  }

  async _spatialVbap(patch, node, inp, memo) {
    if (!inp || !inp.bytes) throw new Error('VBAP: connect an audio source to its input');
    const s = node.spatial || {};
    const automation = await this._faustEnvs(patch, node, { params: SPATIAL_POSITION_PARAMS }, inp.dur || 1, memo);
    log('spatial: VBAP panner');
    const bytes = await renderVbapGestureWav(inp.bytes, {
      layout: s.layout || 'stereo',
      speakerText: s.speakerText,
      dimension: Number(s.dimension ?? 0),
      azimuth: Number(node.state?.values?.azimuth ?? 0),
      elevation: Number(node.state?.values?.elevation ?? 0),
      automation,
      updateIntervalMs: Number(s.updateIntervalMs ?? 10),
    });
    return { kind: 'audio', bytes, dur: inp.dur };
  }

  async _spatialBinauralPanner(patch, node, inp, memo) {
    if (!inp || !inp.bytes) throw new Error('Binaural Panner: connect an audio source to its input');
    const s = node.spatial || {};
    const automation = await this._faustEnvs(patch, node, { params: SPATIAL_POSITION_PARAMS }, inp.dur || 1, memo);
    log('spatial: binaural panner');
    const bytes = await renderBinauralPannerWav(inp.bytes, {
      hrirUrl: s.hrirUrl,
      azimuth: Number(node.state?.values?.azimuth ?? 0),
      elevation: Number(node.state?.values?.elevation ?? 0),
      automation,
      updateIntervalMs: s.updateIntervalMs == null ? undefined : Number(s.updateIntervalMs),
    });
    return { kind: 'audio', bytes, dur: wavDuration(bytes) };
  }

  async _spatialHoaEncode(patch, node, inp, memo) {
    if (!inp || !inp.bytes) throw new Error('HOA Encode: connect an audio source to its input');
    const s = node.spatial || {};
    const automation = await this._faustEnvs(patch, node, { params: SPATIAL_POSITION_PARAMS }, inp.dur || 1, memo);
    log('spatial: HOA encode');
    const bytes = await renderHoaEncodeGestureWav(inp.bytes, {
      order: Number(s.order ?? 1),
      norm: Number(s.norm ?? 1),
      azimuth: Number(node.state?.values?.azimuth ?? 0),
      elevation: Number(node.state?.values?.elevation ?? 0),
      automation,
    });
    return { kind: 'audio', bytes, dur: inp.dur };
  }

  async _spatialRoom(patch, node, inp, memo) {
    if (!inp || !inp.bytes) throw new Error('Room: connect an audio source to its input');
    const s = node.spatial || {};
    const v = node.state?.values || {};
    const automation = await this._faustEnvs(patch, node, { params: SPATIAL_ROOM_PARAMS }, inp.dur || 1, memo);
    log('spatial: room simulation');
    const res = await renderRoomWav(inp.bytes, {
      dims: [s.length, s.width, s.height], material: s.material,
      listener: [s.listenerX, s.listenerY, s.listenerZ],
      srcX: v.srcX, srcY: v.srcY, srcZ: v.srcZ, automation,
      order: Number(s.order ?? 1), norm: Number(s.norm ?? 1), irTime: Number(s.irTime ?? 0.5),
    });
    if (res.irTime < res.requestedIrTime - 1e-3)
      log(`room: reverb tail shortened to ${res.irTime.toFixed(2)} s (memory limit for this room size and HOA order; a bigger room or lower order allows more)`);
    if (res.moving) log('room: moving source — early reflections follow it, the late tail is from its average position');
    return { kind: 'audio', bytes: res.wav, dur: wavDuration(res.wav) };
  }

  async _spatialConvolver(node, inp, ir) {
    if (!inp || !inp.bytes) throw new Error('Convolver: connect an audio source to its input');
    if (!ir || !ir.bytes) throw new Error('Convolver: connect an impulse response to its IR input');
    const s = node.spatial || {};
    const res = await renderConvolutionWav(inp.bytes, ir.bytes, { wet: Number(s.wet ?? 1), dry: Number(s.dry ?? 0), normalise: s.normalise !== 0 });
    log(`convolve: ${res.routing.label}${res.resampled ? ' (IR resampled to the input rate)' : ''}`);
    return { kind: 'audio', bytes: res.wav, dur: wavDuration(res.wav) };
  }

  async _spatialHoaDecode(node, inp) {
    if (!inp || !inp.bytes) throw new Error('HOA Decode: connect an HOA source to its input');
    const s = node.spatial || {};
    log('spatial: HOA decode SAD');
    const bytes = await renderHoaDecodeSadWav(inp.bytes, {
      layout: s.layout || 'stereo',
      speakerText: s.speakerText,
      order: s.order,
      norm: Number(s.norm ?? 1),
    });
    return { kind: 'audio', bytes, dur: inp.dur };
  }

  async _spatialHoaRotate(patch, node, inp, memo) {
    if (!inp || !inp.bytes) throw new Error('HOA Rotate: connect an HOA source to its input');
    const s = node.spatial || {};
    const automation = await this._faustEnvs(patch, node, { params: SPATIAL_ROTATION_PARAMS }, inp.dur || 1, memo);
    log('spatial: HOA rotate');
    const bytes = await renderHoaRotateGestureWav(inp.bytes, {
      order: s.order,
      rollPitchYaw: Number(s.rollPitchYaw ?? 0),
      yaw: Number(node.state?.values?.yaw ?? 0),
      pitch: Number(node.state?.values?.pitch ?? 0),
      roll: Number(node.state?.values?.roll ?? 0),
      automation,
    });
    return { kind: 'audio', bytes, dur: inp.dur };
  }

  async _spatialHoaBinaural(node, inp) {
    if (!inp || !inp.bytes) throw new Error('HOA Binaural: connect an HOA source to its input');
    const s = node.spatial || {};
    log('spatial: HOA binaural');
    const bytes = await renderHoaBinauralSadWav(inp.bytes, {
      order: s.order,
      norm: Number(s.norm ?? 1),
      hrirUrl: s.hrirUrl,
    });
    return { kind: 'audio', bytes, dur: wavDuration(bytes) };
  }

  // Raw CLI node: mirrors main.js runRaw using the node's program/args/data and the
  // resolved upstream audio. Supports $IN/$IN2/$ANA/$ANA2/$OUT/$OUTANA/$DATA.
  async _raw(node, inp, inp2) {
    const cdp = this.cdp;
    const { program, args = '$IN $OUT', data = '' } = node.raw || {};
    const inWav = inp && inp.bytes;
    if (!inWav) throw new Error(`${program}: connect an audio source to its input`);
    const in2Wav = (inp2 && inp2.bytes) || inWav;
    const tokens = args.trim().split(/\s+/).filter(Boolean);
    const inputs = {};
    let outPath = null, outAna = null;
    const analyse = async (wav) => (await cdp.process('pvoc', pvocAnalArgs(getPvoc()), conformChannels(wav, 'mono'), { outExt: 'ana' })).bytes;
    if (tokens.includes('$ANA')) inputs['/in.ana'] = await analyse(inWav);
    if (tokens.includes('$ANA2')) inputs['/in2.ana'] = await analyse(in2Wav);
    const mapped = tokens.map((t) => {
      switch (t) {
        case '$IN': inputs['/in.wav'] = inWav; return '/in.wav';
        case '$IN2': inputs['/in2.wav'] = in2Wav; return '/in2.wav';
        case '$OUT': outPath = '/out.wav'; return '/out.wav';
        case '$ANA': return '/in.ana';
        case '$ANA2': return '/in2.ana';
        case '$OUTANA': outAna = '/out.ana'; return '/out.ana';
        case '$DATA': inputs['/data.txt'] = new TextEncoder().encode(data); return '/data.txt';
        default: return t;
      }
    });
    log(`run: ${program} ${mapped.join(' ')}`);
    const res = await cdp.run(program, mapped, { inputs, outputs: [outPath, outAna].filter(Boolean) });
    if (res.stderr && res.stderr.trim()) log(res.stderr.trim());
    let wav = outPath && res.outputs[outPath];
    if (!wav && outAna && res.outputs[outAna]) {
      wav = (await cdp.process('pvoc', ['synth', '$IN', '$OUT'], res.outputs[outAna], { inExt: 'ana' })).bytes;
    }
    if (!wav || wav.length <= 44) throw new Error(`${program}: produced no audio (exit ${res.exitCode}) — check the args`);
    return { kind: 'audio', bytes: wav, dur: wavDuration(wav) };
  }
}
