// Check the WebMCP tool definitions against the authoring budgets they declare
// (src/core/webmcp-tools.js): legal unique names, descriptions present and
// within budget, schemas serialisable, read tools annotated read-only. Runs in
// Node (the defs module is deliberately DOM-free); wired into `npm test`.
import assert from 'node:assert/strict';
import { TOOL_DEFS, NAME_MAX, DESC_MAX, PARAM_DESC_MAX } from '../src/core/webmcp-tools.js';

const READ_TOOLS = new Set(['get_patch', 'describe_node', 'search_effects', 'describe_effect', 'list_sounds', 'get_faust', 'get_csound']);

const EXPECTED_TOOLS = [
  'get_patch', 'describe_node', 'search_effects', 'describe_effect', 'list_sounds',
  'load_patch', 'add_node', 'connect', 'disconnect', 'delete_node', 'set_params',
  'get_faust', 'set_faust', 'get_csound', 'set_csound', 'set_source', 'render', 'undo', 'set_spectral', 'arrange',
];
assert.equal(TOOL_DEFS.length, EXPECTED_TOOLS.length, `expected ${EXPECTED_TOOLS.length} tools`);

const names = new Set();
for (const t of TOOL_DEFS) {
  const where = `tool '${t.name}'`;
  assert.match(t.name, new RegExp(`^[a-zA-Z0-9_.-]{1,${NAME_MAX}}$`), `${where}: illegal name`);
  assert.ok(!names.has(t.name), `${where}: duplicate name`);
  names.add(t.name);

  assert.ok(t.title?.length, `${where}: missing title`);
  assert.ok(t.description?.length, `${where}: missing description`);
  assert.ok(t.description.length <= DESC_MAX, `${where}: description ${t.description.length} > ${DESC_MAX} chars`);

  // Schema must be a plain JSON-serialisable JSON-Schema object.
  assert.equal(t.inputSchema?.type, 'object', `${where}: inputSchema.type must be 'object'`);
  assert.deepEqual(JSON.parse(JSON.stringify(t.inputSchema)), t.inputSchema, `${where}: inputSchema not JSON-serialisable`);
  for (const [pname, prop] of Object.entries(t.inputSchema.properties || {})) {
    assert.ok(prop.description?.length, `${where}: param '${pname}' missing description`);
    assert.ok(prop.description.length <= PARAM_DESC_MAX, `${where}: param '${pname}' description ${prop.description.length} > ${PARAM_DESC_MAX} chars`);
  }
  for (const req of t.inputSchema.required || []) {
    assert.ok(t.inputSchema.properties?.[req], `${where}: required '${req}' not in properties`);
  }

  if (READ_TOOLS.has(t.name)) assert.ok(t.annotations?.readOnlyHint, `${where}: read tool missing readOnlyHint`);
  else assert.ok(!t.annotations?.readOnlyHint, `${where}: mutating tool wrongly marked readOnlyHint`);
}

assert.deepEqual([...names], EXPECTED_TOOLS, 'tool list changed or a required tool is not exposed');
const addNode = TOOL_DEFS.find((t) => t.name === 'add_node');
assert.ok(addNode.inputSchema.properties.type.enum.includes('faust'), 'add_node must expose the faust type');
assert.deepEqual(addNode.inputSchema.properties.faustKind.enum, ['generator', 'effect'], 'add_node must expose both Faust kinds');
const setFaust = TOOL_DEFS.find((t) => t.name === 'set_faust');
assert.ok(setFaust.inputSchema.properties.code, 'set_faust must accept source code');
assert.ok(setFaust.inputSchema.properties.preset, 'set_faust must accept presets');
assert.ok(setFaust.inputSchema.properties.compile, 'set_faust must trigger compilation');
assert.ok(addNode.inputSchema.properties.type.enum.includes('csound'), 'add_node must expose the csound type');
assert.deepEqual(addNode.inputSchema.properties.csoundKind.enum, ['generator', 'effect'], 'add_node must expose both Csound kinds');
const setCsound = TOOL_DEFS.find((t) => t.name === 'set_csound');
for (const k of ['code', 'preset', 'compile']) assert.ok(setCsound.inputSchema.properties[k], `set_csound must accept ${k}`);
assert.ok(names.has('arrange'), 'arrange must be exposed');

console.log(`webmcp tools: OK — ${TOOL_DEFS.length} definitions within budgets`);
