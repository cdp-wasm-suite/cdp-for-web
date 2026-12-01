// Encapsulate / de-encapsulate: the graph surgery behind Edit ▸ Encapsulate and
// Edit ▸ De-encapsulate, as pure functions over plain data so they can be tested
// headlessly (scripts/test-subpatch.mjs). The patcher measures its windows,
// hands this module a plain picture of one level of the patch, and carries the
// returned plan out on the live nodes — re-parenting them rather than
// respawning, so rendered previews and compiled code devices survive.
//
// Data shape (one flat list, as the runner sees it — see graph.js):
//   nodes: [{ id, type, parent, x, y, w?, h?, label?, io? }]
//   edges: [{ from:{node,port}, to:{node,port} }]
//
// Plans refer to the nodes they will create with symbolic ids: '$sub' for the
// new sub-patcher and '$' + port name ('$in1', '$out2') for its inlets and
// outlets. Real ids never start with '$'.

const NOMINAL_W = 220, NOMINAL_H = 120;   // a window's size when it hasn't been measured
const IO_GAP = 90;                         // vertical spacing of the inlet / outlet columns
const TOP = 80;                            // inside, clear of the breadcrumb bar

const sizeOf = (n) => ({ w: n.w || NOMINAL_W, h: n.h || NOMINAL_H });
const labelOf = (n) => n.label || n.name || n.id;
const portKey = (p) => `${p.node}\u0000${p.port}`;
const edgeKey = (e) => `${portKey(e.from)}\u0001${portKey(e.to)}`;

// The bounding box of some nodes, in canvas units.
function bbox(list) {
  let minX = Infinity, minY = Infinity, maxX = -Infinity, maxY = -Infinity;
  for (const n of list) {
    const { w, h } = sizeOf(n);
    minX = Math.min(minX, n.x || 0); minY = Math.min(minY, n.y || 0);
    maxX = Math.max(maxX, (n.x || 0) + w); maxY = Math.max(maxY, (n.y || 0) + h);
  }
  return { minX, minY, maxX, maxY };
}

// Plan the encapsulation of `ids` (one level of the patch) into a new
// sub-patcher. kindOf(edge) gives the kind of the signal a cable carries.
// Returns { ok:false, reason } or
//   { ok:true, scope, ids, pos:{x,y}, moves:{id:{x,y}},
//     inlets:[{name,kind,x,y}], outlets:[{name,kind,x,y}],
//     cut:[edge…], add:[{from,to}…] }
// `cut` holds the very edge objects passed in, so the caller can find them.
export function planEncapsulate(data, ids, kindOf) {
  const byId = new Map(data.nodes.map((n) => [n.id, n]));
  const sel = new Set(ids);
  if (!sel.size) return { ok: false, reason: 'select the windows to put in the sub-patcher first' };
  let scope;
  for (const id of sel) {
    const n = byId.get(id);
    if (!n) return { ok: false, reason: `no window '${id}'` };
    if (n.type === 'output') return { ok: false, reason: 'an Output window can’t go inside a sub-patcher — leave it out of the selection' };
    if (n.type === 'inlet' || n.type === 'outlet') return { ok: false, reason: 'inlets and outlets belong to the sub-patcher they are in — leave them out of the selection' };
    const p = n.parent ?? null;
    if (scope === undefined) scope = p;
    else if (p !== scope) return { ok: false, reason: 'the selected windows are in different sub-patchers' };
  }
  const level = data.edges.filter((e) => (byId.get(e.from.node)?.parent ?? null) === scope);

  // Convexity: a path that leaves the selection and comes back into it would, once
  // the selection is one node, run from that node back into itself — a cycle.
  // Walk forward from everything the selection feeds, through unselected windows
  // only; reaching a selected window again means the selection isn't closed.
  const succ = new Map();
  for (const e of level) (succ.get(e.from.node) || succ.set(e.from.node, []).get(e.from.node)).push(e.to.node);
  const seen = new Set(), stack = [];
  for (const e of level) if (sel.has(e.from.node) && !sel.has(e.to.node)) stack.push({ at: e.to.node, via: e.to.node });
  while (stack.length) {
    const { at, via } = stack.pop();
    if (seen.has(at)) continue;
    seen.add(at);
    for (const next of succ.get(at) || []) {
      if (sel.has(next)) {
        return { ok: false, reason: `“${labelOf(byId.get(next))}” is fed by a chain that leaves the selection through “${labelOf(byId.get(via))}” — add the windows in between, or leave “${labelOf(byId.get(next))}” out` };
      }
      stack.push({ at: next, via });
    }
  }

  // One inlet per distinct outside source port (it fans out inside); one outlet
  // per distinct inside source port (the fan-out stays outside).
  const ins = new Map(), outs = new Map();
  for (const e of level) {
    const fi = sel.has(e.from.node), ti = sel.has(e.to.node);
    if (!fi && ti) {
      const k = portKey(e.from);
      if (!ins.has(k)) ins.set(k, { source: e.from, kind: kindOf(e), targets: [], edges: [] });
      ins.get(k).targets.push(e.to); ins.get(k).edges.push(e);
    } else if (fi && !ti) {
      const k = portKey(e.from);
      if (!outs.has(k)) outs.set(k, { source: e.from, kind: kindOf(e), targets: [], edges: [] });
      outs.get(k).targets.push(e.to); outs.get(k).edges.push(e);
    }
  }
  // Port order on the parent follows the inlets' / outlets' heights inside, so
  // order them by where the windows they serve sit.
  const yOf = (id) => byId.get(id)?.y || 0;
  const inList = [...ins.values()].sort((a, b) => Math.min(...a.targets.map((t) => yOf(t.node))) - Math.min(...b.targets.map((t) => yOf(t.node))));
  const outList = [...outs.values()].sort((a, b) => yOf(a.source.node) - yOf(b.source.node));

  // Inside, the children keep their relative positions, shifted clear of an
  // inlet column on the left; the outlets stand in a column on the right.
  const kids = [...sel].map((id) => byId.get(id));
  const box = bbox(kids);
  const dx = 240 - box.minX, dy = TOP - box.minY;
  const moves = {};
  for (const n of kids) moves[n.id] = { x: Math.round((n.x || 0) + dx), y: Math.round((n.y || 0) + dy) };
  const inlets = inList.map((g, i) => ({ name: 'in' + (i + 1), kind: g.kind, x: 40, y: TOP + i * IO_GAP }));
  const outX = Math.round(box.maxX + dx + 60);
  const outlets = outList.map((g, i) => ({ name: 'out' + (i + 1), kind: g.kind, x: outX, y: TOP + i * IO_GAP }));

  const cut = [], add = [];
  inList.forEach((g, i) => {
    const name = inlets[i].name;
    cut.push(...g.edges);
    add.push({ from: { ...g.source }, to: { node: '$sub', port: name } });
    for (const t of g.targets) add.push({ from: { node: '$' + name, port: 'out' }, to: { ...t } });
  });
  outList.forEach((g, i) => {
    const name = outlets[i].name;
    cut.push(...g.edges);
    add.push({ from: { ...g.source }, to: { node: '$' + name, port: 'in' } });
    for (const t of g.targets) add.push({ from: { node: '$sub', port: name }, to: { ...t } });
  });

  // The new node takes the selection's place: centred on its bounding box.
  const pos = {
    x: Math.max(4, Math.round((box.minX + box.maxX) / 2 - NOMINAL_W / 2)),
    y: Math.max(4, Math.round((box.minY + box.maxY) / 2 - NOMINAL_H / 2)),
  };
  return { ok: true, scope, ids: [...sel], pos, moves, inlets, outlets, cut, add };
}

// Plan taking sub-patcher `subId` apart again: its children move up a level,
// the parent's cables are spliced through the inlets and outlets (including an
// inlet wired straight to an outlet), and the shell and its inlets / outlets go.
// Returns { ok:false, reason } or
//   { ok:true, parent, restored:[id…], remove:[id…], moves:{id:{x,y}},
//     cut:[edge…], add:[{from,to}…], merged }
// `merged` counts spliced cables that came out identical and were laid once —
// the same source cabled to two inlets that feed the same input inside.
export function planDeencapsulate(data, subId) {
  const sub = data.nodes.find((n) => n.id === subId);
  if (!sub || sub.type !== 'subpatch') return { ok: false, reason: 'that window isn’t a sub-patcher' };
  const kids = data.nodes.filter((n) => n.parent === subId);
  const ioById = new Map(kids.filter((n) => n.type === 'inlet' || n.type === 'outlet').map((n) => [n.id, n]));
  const restoredNodes = kids.filter((n) => !ioById.has(n.id));
  const outerIn = data.edges.filter((e) => e.to.node === subId);
  const outerOut = data.edges.filter((e) => e.from.node === subId);
  const inner = data.edges.filter((e) => kids.some((k) => k.id === e.from.node));
  const sourcesOf = (name) => outerIn.filter((e) => e.to.port === name).map((e) => e.from);
  const targetsOf = (name) => outerOut.filter((e) => e.from.port === name).map((e) => e.to);

  const cut = [...outerIn, ...outerOut];
  const add = [], keys = new Set(data.edges.map(edgeKey));
  let merged = 0;
  for (const e of inner) {
    const fromIo = ioById.get(e.from.node), toIo = ioById.get(e.to.node);
    if (!fromIo && !toIo) continue;   // an ordinary inside cable: it moves up with its nodes
    cut.push(e);
    const froms = fromIo ? sourcesOf(fromIo.io?.name) : [e.from];
    const tos = toIo ? targetsOf(toIo.io?.name) : [e.to];
    for (const f of froms) for (const t of tos) {
      const ne = { from: { ...f }, to: { ...t } };
      const k = edgeKey(ne);
      if (keys.has(k)) { merged++; continue; }
      keys.add(k);
      add.push(ne);
    }
  }
  // The children come back where the sub-patcher stood, keeping their layout.
  const moves = {};
  if (restoredNodes.length) {
    const box = bbox(restoredNodes);
    for (const n of restoredNodes) moves[n.id] = { x: Math.round((n.x || 0) - box.minX + (sub.x || 0)), y: Math.round((n.y || 0) - box.minY + (sub.y || 0)) };
  }
  return {
    ok: true, parent: sub.parent ?? null, restored: restoredNodes.map((n) => n.id),
    remove: [subId, ...ioById.keys()], moves, cut, add, merged,
  };
}

// The ports a sub-patcher shows for its inlets / outlets: in the inlets' /
// outlets' top-to-bottom order, labelled with their names.
export function subPorts(children) {
  const byY = (a, b) => (a.y || 0) - (b.y || 0);
  const port = (n) => ({ name: n.io.name, kind: n.io.kind, label: n.label || n.name || n.io.name });
  return {
    inPorts: children.filter((n) => n.type === 'inlet' && n.io).sort(byY).map(port),
    outPorts: children.filter((n) => n.type === 'outlet' && n.io).sort(byY).map(port),
  };
}

// The first free port name with `prefix` ('in' / 'out') among a sub-patcher's
// children: in1, in2, … — a name stays put once given, so cables on the
// parent survive re-ordering and reloads.
export function nextIoName(children, prefix) {
  const used = new Set(children.map((n) => n.io?.name).filter(Boolean));
  for (let i = 1; ; i++) if (!used.has(prefix + i)) return prefix + i;
}

// ---- plain-data application (tests, and anything that edits saved JSON) -----

// Carry an encapsulation plan out on plain data. mint() makes fresh ids.
// Returns { nodes, edges, subId }.
export function applyEncapsulate(data, plan, mint) {
  const subId = mint();
  const sym = new Map([['$sub', subId]]);
  const io = [];
  for (const p of plan.inlets) { const id = mint(); sym.set('$' + p.name, id); io.push({ id, type: 'inlet', parent: subId, x: p.x, y: p.y, io: { name: p.name, kind: p.kind }, inPorts: [], outPort: { name: 'out', kind: p.kind } }); }
  for (const p of plan.outlets) { const id = mint(); sym.set('$' + p.name, id); io.push({ id, type: 'outlet', parent: subId, x: p.x, y: p.y, io: { name: p.name, kind: p.kind }, inPorts: [{ name: 'in', kind: p.kind }], outPort: null }); }
  const sel = new Set(plan.ids);
  const nodes = data.nodes.map((n) => (sel.has(n.id) ? { ...n, parent: subId, ...plan.moves[n.id] } : n));
  const ports = subPorts(io);
  nodes.push({ id: subId, type: 'subpatch', parent: plan.scope, ...plan.pos, inPorts: ports.inPorts, outPorts: ports.outPorts, outPort: null }, ...io);
  const cut = new Set(plan.cut);
  const ref = (p) => ({ node: sym.get(p.node) || p.node, port: p.port });
  const edges = data.edges.filter((e) => !cut.has(e)).concat(plan.add.map((e) => ({ from: ref(e.from), to: ref(e.to) })));
  return { nodes, edges, subId };
}

// Carry a de-encapsulation plan out on plain data. Returns { nodes, edges }.
export function applyDeencapsulate(data, plan) {
  const gone = new Set(plan.remove), back = new Set(plan.restored);
  const nodes = data.nodes.filter((n) => !gone.has(n.id))
    .map((n) => (back.has(n.id) ? { ...n, parent: plan.parent, ...plan.moves[n.id] } : n));
  const cut = new Set(plan.cut);
  const edges = data.edges.filter((e) => !cut.has(e)).concat(plan.add.map((e) => ({ from: { ...e.from }, to: { ...e.to } })));
  return { nodes, edges };
}
