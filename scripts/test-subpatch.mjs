// test-subpatch.mjs — sub-patchers, headlessly: the encapsulate / de-encapsulate
// plans (src/core/subpatch.js) and the GraphRunner on nested graphs
// (src/core/graph.js). The runner tests use nodes that need no CDP engine
// (sources, breakpoints, Gather, Pick, Output), so this runs in a second.
//
//   node scripts/test-subpatch.mjs

// DOM stub must be the first import — see scripts/dom-stub.mjs.
import './dom-stub.mjs';

import assert from 'node:assert/strict';
import { encodeWav, decodeAudio } from 'cdp-wasm';
import { GraphRunner, validateConnection } from '../src/core/graph.js';
import { planEncapsulate, planDeencapsulate, applyEncapsulate, applyDeencapsulate, subPorts, nextIoName } from '../src/core/subpatch.js';

let pass = 0;
const test = async (name, fn) => {
  try { await fn(); pass++; console.log(`✓ ${name}`); }
  catch (e) { console.error(`✗ ${name}\n  ${e.stack || e.message}`); process.exitCode = 1; }
};

// ---- fixtures -----------------------------------------------------------------
const tone = (freq, n = 2000, rate = 44100) => {
  const a = new Float32Array(n);
  for (let i = 0; i < n; i++) a[i] = 0.25 * Math.sin((2 * Math.PI * freq * i) / rate);
  return encodeWav({ sampleRate: rate, channelData: [a] });
};
const W1 = tone(220), W2 = tone(330), W3 = tone(440, 1500);
const src = (id, wav, y = 0) => ({ id, type: 'source', x: 0, y, source: { wav }, inPorts: [], outPort: { name: 'out', kind: 'audio' } });
const gather = (id, n = 2, y = 0) => ({ id, type: 'gather', x: 300, y, inPorts: Array.from({ length: n }, (_, i) => ({ name: 'in' + (i + 1), kind: 'audio' })), outPort: { name: 'out', kind: 'bank' } });
const pick = (id, index = 1, y = 0) => ({ id, type: 'pick', x: 600, y, state: { values: { index } }, inPorts: [{ name: 'in', kind: 'bank' }], outPort: { name: 'out', kind: 'audio' } });
const output = (id = 'out') => ({ id, type: 'output', x: 900, y: 0, inPorts: [{ name: 'in', kind: 'audio', accepts: ['audio', 'bank'] }], outPort: null });
const E = (f, fp, t, tp) => ({ from: { node: f, port: fp }, to: { node: t, port: tp } });
const kindOf = (data) => (e) => {
  const n = data.nodes.find((x) => x.id === e.from.node);
  return (n.outPorts || [n.outPort]).find((p) => p.name === e.from.port).kind;
};
const minter = (prefix = 'm') => { let i = 0; return () => `${prefix}${++i}`; };
// Plain data → the live shape the runner reads.
const live = (data) => ({ nodes: new Map(data.nodes.map((n) => [n.id, n])), edges: data.edges });
const edgeSet = (edges) => new Set(edges.map((e) => `${e.from.node}:${e.from.port}>${e.to.node}:${e.to.port}`));
const sameBytes = (a, b) => a.length === b.length && a.every((v, i) => v === b[i]);
// A runner that counts how many times each node actually executes.
const counting = () => {
  const r = new GraphRunner(null);
  r.calls = new Map();
  const exec = r._exec.bind(r);
  r._exec = (patch, id, memo, port) => { const k = port != null && patch.nodes.get(id)?.type === 'subpatch' ? `${id}:${port}` : id; r.calls.set(k, (r.calls.get(k) || 0) + 1); return exec(patch, id, memo, port); };
  return r;
};

// a → gather.in1, c → gather.in2, gather → pick → out
const chain = () => ({
  nodes: [src('a', W1, 0), src('c', W2, 200), gather('g'), pick('p', 2), output()],
  edges: [E('a', 'out', 'g', 'in1'), E('c', 'out', 'g', 'in2'), E('g', 'out', 'p', 'in'), E('p', 'out', 'out', 'in')],
});

// ---- plans --------------------------------------------------------------------
await test('encapsulate: one inlet per outside source, one outlet per inside source', () => {
  const d = chain();
  const plan = planEncapsulate(d, ['g', 'p'], kindOf(d));
  assert.equal(plan.ok, true, plan.reason);
  assert.deepEqual(plan.inlets.map((p) => [p.name, p.kind]), [['in1', 'audio'], ['in2', 'audio']]);
  assert.deepEqual(plan.outlets.map((p) => [p.name, p.kind]), [['out1', 'audio']]);
  assert.equal(plan.cut.length, 3);
});

await test('encapsulate → de-encapsulate round trip restores the cables and levels', () => {
  const d = chain();
  const plan = planEncapsulate(d, ['g', 'p'], kindOf(d));
  const nested = applyEncapsulate(d, plan, minter());
  const sub = nested.nodes.find((n) => n.type === 'subpatch');
  assert.deepEqual(sub.inPorts.map((p) => p.name), ['in1', 'in2']);
  assert.deepEqual(sub.outPorts.map((p) => p.name), ['out1']);
  assert.equal(nested.nodes.find((n) => n.id === 'g').parent, sub.id);
  for (const e of nested.edges) {
    const pf = nested.nodes.find((n) => n.id === e.from.node).parent ?? null;
    const pt = nested.nodes.find((n) => n.id === e.to.node).parent ?? null;
    assert.equal(pf, pt, `cable ${e.from.node}→${e.to.node} crosses levels`);
  }
  const back = planDeencapsulate(nested, sub.id);
  assert.equal(back.ok, true, back.reason);
  const flat = applyDeencapsulate(nested, back);
  assert.deepEqual(edgeSet(flat.edges), edgeSet(d.edges));
  assert.deepEqual(flat.nodes.map((n) => n.id).sort(), d.nodes.map((n) => n.id).sort());
  assert.ok(flat.nodes.every((n) => (n.parent ?? null) === null));
});

await test('fan-out from one outside source makes one inlet that fans out inside', () => {
  const d = { nodes: [src('a', W1), gather('g'), output()], edges: [E('a', 'out', 'g', 'in1'), E('a', 'out', 'g', 'in2'), E('g', 'out', 'out', 'in')] };
  const plan = planEncapsulate(d, ['g'], kindOf(d));
  assert.equal(plan.inlets.length, 1);
  assert.equal(plan.add.filter((e) => e.from.node === '$in1').length, 2);
});

await test('refuses an empty selection, an Output and inlets', () => {
  const d = chain();
  assert.equal(planEncapsulate(d, [], kindOf(d)).ok, false);
  assert.match(planEncapsulate(d, ['p', 'out'], kindOf(d)).reason, /Output/);
  const nested = applyEncapsulate(d, planEncapsulate(d, ['g', 'p'], kindOf(d)), minter());
  const inlet = nested.nodes.find((n) => n.type === 'inlet');
  assert.match(planEncapsulate(nested, [inlet.id], kindOf(nested)).reason, /inlets/);
});

await test('refuses a non-convex selection, naming the window', () => {
  // a → g → p → g2 → q → out: selecting g and q leaves p and g2 outside, between them.
  const d = {
    nodes: [src('a', W1), gather('g', 2), pick('p'), { ...gather('g2', 2), x: 700 }, pick('q'), output()],
    edges: [E('a', 'out', 'g', 'in1'), E('g', 'out', 'p', 'in'), E('p', 'out', 'g2', 'in1'), E('g2', 'out', 'q', 'in'), E('q', 'out', 'out', 'in'), E('a', 'out', 'g2', 'in2')],
  };
  d.nodes.find((n) => n.id === 'q').label = 'Pick Q';
  const r = planEncapsulate(d, ['g', 'q'], kindOf(d));
  assert.equal(r.ok, false);
  assert.match(r.reason, /Pick Q/);
  assert.equal(planEncapsulate(d, ['g', 'p', 'g2', 'q'], kindOf(d)).ok, true);
});

await test('a breakpoint cabled to a param becomes a breakpoint inlet', () => {
  const d = {
    nodes: [{ id: 'bp', type: 'breakpoint', x: 0, y: 0, bp: { text: '0 0\n1 1' }, inPorts: [], outPort: { name: 'out', kind: 'breakpoint' } },
      { id: 't', type: 'transform', x: 300, y: 0, inPorts: [{ name: 'in', kind: 'audio' }], paramPorts: [{ name: 'param:x', kind: 'breakpoint' }], outPort: { name: 'out', kind: 'audio' } }],
    edges: [E('bp', 'out', 't', 'param:x')],
  };
  const plan = planEncapsulate(d, ['t'], kindOf(d));
  assert.deepEqual(plan.inlets.map((p) => p.kind), ['breakpoint']);
});

await test('subPorts orders by height; nextIoName fills gaps', () => {
  const kids = [{ type: 'inlet', y: 200, io: { name: 'in1', kind: 'audio' } }, { type: 'inlet', y: 50, name: 'side', io: { name: 'in3', kind: 'bank' } }, { type: 'outlet', y: 0, io: { name: 'out1', kind: 'audio' } }];
  const { inPorts, outPorts } = subPorts(kids);
  assert.deepEqual(inPorts.map((p) => [p.name, p.label]), [['in3', 'side'], ['in1', 'in1']]);
  assert.equal(outPorts.length, 1);
  assert.equal(nextIoName(kids, 'in'), 'in2');
  assert.equal(nextIoName(kids, 'out'), 'out2');
});

// ---- runner on nested graphs ----------------------------------------------------
await test('validateConnection refuses a cable between levels', () => {
  const d = chain();
  const nested = applyEncapsulate(d, planEncapsulate(d, ['g', 'p'], kindOf(d)), minter());
  const v = validateConnection(live(nested), { node: 'a', port: 'out' }, { node: 'p', port: 'in' });
  assert.equal(v.ok, false);
});

await test('a nested graph renders the same as the flat one', async () => {
  const d = chain();
  const flat = await new GraphRunner(null).run(live(d), 'out');
  const nested = applyEncapsulate(d, planEncapsulate(d, ['g', 'p'], kindOf(d)), minter());
  const res = await new GraphRunner(null).run(live(nested), 'out');
  assert.equal(res.kind, 'audio');
  assert.ok(sameBytes(res.bytes, flat.bytes));
  assert.ok(sameBytes(res.bytes, W2));   // Pick item 2 = the second source
});

await test('resolving a sub-patcher without naming a port takes its first output', async () => {
  const d = chain();
  const nested = applyEncapsulate(d, planEncapsulate(d, ['g', 'p'], kindOf(d)), minter());
  const sub = nested.nodes.find((n) => n.type === 'subpatch');
  const res = await new GraphRunner(null)._resolve(live(nested), sub.id, new Map());
  assert.ok(sameBytes(res.bytes, W2));
});

await test('two levels deep renders the same', async () => {
  const d = chain();
  const one = applyEncapsulate(d, planEncapsulate(d, ['g', 'p'], kindOf(d)), minter('m'));
  const sub = one.nodes.find((n) => n.type === 'subpatch');
  const two = applyEncapsulate(one, planEncapsulate(one, ['c', sub.id], kindOf(one)), minter('k'));
  const outer = two.nodes.find((n) => n.type === 'subpatch' && n.id.startsWith('k'));
  assert.equal(two.nodes.find((n) => n.id === sub.id).parent, outer.id);
  const res = await new GraphRunner(null).run(live(two), 'out');
  assert.ok(sameBytes(res.bytes, W2));
  // and both levels come apart again
  const flat1 = applyDeencapsulate(two, planDeencapsulate(two, outer.id));
  const flat2 = applyDeencapsulate(flat1, planDeencapsulate(flat1, sub.id));
  assert.deepEqual(edgeSet(flat2.edges), edgeSet(d.edges));
});

await test('a two-outlet sub-patcher memoises per port', async () => {
  // Inside: two sources, each to its own outlet. Outside: gather takes both.
  const d = { nodes: [src('a', W1, 0), src('c', W2, 200), gather('g'), output()], edges: [E('a', 'out', 'g', 'in1'), E('c', 'out', 'g', 'in2'), E('g', 'out', 'out', 'in')] };
  const nested = applyEncapsulate(d, planEncapsulate(d, ['a', 'c'], kindOf(d)), minter());
  const sub = nested.nodes.find((n) => n.type === 'subpatch');
  assert.deepEqual(sub.outPorts.map((p) => p.name), ['out1', 'out2']);
  const r = counting();
  const res = await r.run(live(nested), 'out');
  assert.equal(res.kind, 'bank');
  assert.ok(sameBytes(res.outputs[0], W1) && sameBytes(res.outputs[1], W2));
  assert.equal(r.calls.get(`${sub.id}:out1`), 1);
  assert.equal(r.calls.get(`${sub.id}:out2`), 1);
  assert.equal(r.calls.get('a'), 1);
  assert.equal(r.calls.get('c'), 1);
});

await test('a fanned-out sub-patcher output runs its inside once', async () => {
  const d = { nodes: [src('a', W1), gather('g'), output()], edges: [E('a', 'out', 'g', 'in1'), E('a', 'out', 'g', 'in2'), E('g', 'out', 'out', 'in')] };
  const nested = applyEncapsulate(d, planEncapsulate(d, ['a'], kindOf(d)), minter());
  const r = counting();
  const res = await r.run(live(nested), 'out');
  assert.equal(res.outputs.length, 2);
  assert.equal(r.calls.get('a'), 1);
});

await test('two audio cables into one inlet are summed', async () => {
  // Flat: a and c both cabled to the Output (implicit mix). Nested: both into one
  // sub-patcher input, wired straight through inlet → outlet.
  const flatData = { nodes: [src('a', W1), src('c', W3), output()], edges: [E('a', 'out', 'out', 'in'), E('c', 'out', 'out', 'in')] };
  const flat = await new GraphRunner(null).run(live(flatData), 'out');
  const nested = {
    nodes: [src('a', W1), src('c', W3), output(),
      { id: 's', type: 'subpatch', x: 0, y: 0, inPorts: [{ name: 'in1', kind: 'audio' }], outPorts: [{ name: 'out1', kind: 'audio' }], outPort: null },
      { id: 'i', type: 'inlet', parent: 's', io: { name: 'in1', kind: 'audio' }, inPorts: [], outPort: { name: 'out', kind: 'audio' } },
      { id: 'o', type: 'outlet', parent: 's', io: { name: 'out1', kind: 'audio' }, inPorts: [{ name: 'in', kind: 'audio' }], outPort: null }],
    edges: [E('a', 'out', 's', 'in1'), E('c', 'out', 's', 'in1'), E('i', 'out', 'o', 'in'), E('s', 'out1', 'out', 'in')],
  };
  const res = await new GraphRunner(null).run(live(nested), 'out');
  assert.ok(sameBytes(res.bytes, flat.bytes));
  assert.equal(decodeAudio(res.bytes).channelData[0].length, 2000);   // the longer of the two
});

await test('a breakpoint inlet reaches a param: port inside', async () => {
  const bp = { id: 'bp', type: 'breakpoint', x: 0, y: 0, bp: { text: '0 0\n1 1', vnorm: true, tnorm: true }, inPorts: [], outPort: { name: 'out', kind: 'breakpoint' } };
  const t = { id: 't', type: 'transform', x: 300, y: 0, state: { values: {} }, inPorts: [{ name: 'in', kind: 'audio' }], paramPorts: [{ name: 'param:x', kind: 'breakpoint' }], outPort: { name: 'out', kind: 'audio' } };
  const eff = { params: [{ name: 'x', min: 0, max: 10 }] };
  const d = { nodes: [bp, t], edges: [E('bp', 'out', 't', 'param:x')] };
  const flat = await new GraphRunner(null)._gatherBrk(live(d), t, eff, 2, new Map());
  const nested = applyEncapsulate(d, planEncapsulate(d, ['t'], kindOf(d)), minter());
  const tn = nested.nodes.find((n) => n.id === 't');
  const brk = await new GraphRunner(null)._gatherBrk(live(nested), tn, eff, 2, new Map());
  assert.deepEqual(brk, flat);
  assert.equal(brk.x, '0.000 0\n2.000 10');
});

await test('an unconnected inlet resolves to nothing', async () => {
  const d = {
    nodes: [src('c', W2), gather('g'), output(),
      { id: 's', type: 'subpatch', inPorts: [{ name: 'in1', kind: 'audio' }], outPorts: [{ name: 'out1', kind: 'audio' }], outPort: null },
      { id: 'i', type: 'inlet', parent: 's', io: { name: 'in1', kind: 'audio' }, inPorts: [], outPort: { name: 'out', kind: 'audio' } },
      { id: 'o', type: 'outlet', parent: 's', io: { name: 'out1', kind: 'audio' }, inPorts: [{ name: 'in', kind: 'audio' }], outPort: null }],
    edges: [E('i', 'out', 'o', 'in'), E('s', 'out1', 'g', 'in1'), E('c', 'out', 'g', 'in2'), E('g', 'out', 'out', 'in')],
  };
  const res = await new GraphRunner(null).run(live(d), 'out');
  assert.equal(res.outputs.length, 1);
  assert.ok(sameBytes(res.outputs[0], W2));
  // …and straight into an Output it is the usual "nothing connected" error
  d.edges = [E('i', 'out', 'o', 'in'), E('s', 'out1', 'out', 'in')];
  await assert.rejects(new GraphRunner(null).run(live(d), 'out'), /nothing connected/);
});

console.log(`\n${pass} passed${process.exitCode ? ', some failed' : ''}`);
