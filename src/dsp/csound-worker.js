// Dedicated worker hosting the Csound engine (csound-wasm) and the offline
// render loop, so a long render never freezes the UI. The engine script is a
// classic (non-module) emscripten build, and module workers have no
// importScripts(), so it is fetched and run with an indirect eval — a classic
// script at global scope, which is what it expects (see csound-render.js).
//
// Protocol: { id, op: 'probe'|'render', ... } in →
//   probe:  { id, nIn, nOut, ksmps } | render: { id, wav }   (wav transferred)
//   errors: { id, error, compileError?, opError?, fatal? } — compileError marks
//   bad Csound code, opError a failed render on a working engine; neither set
//   means the engine itself failed to load (the caller falls back to inline).
//   fatal: the wasm engine trapped (e.g. an opcode ran out of memory with an
//   extreme parameter value) and its heap can't be trusted any more — this
//   worker closes itself and the caller starts a fresh one.
import { bootCsound, probeCsound, renderCsoundSync, CSOUND_ENGINE_URL } from './csound-render.js';

let engineP = null;
const engine = () => (engineP ||= fetch(CSOUND_ENGINE_URL)
  .then((r) => { if (!r.ok) throw new Error(`Csound engine not found (${r.status})`); return r.text(); })
  .then((src) => bootCsound(src, (code) => (0, eval)(code)))
  .catch((e) => { engineP = null; throw e; }));

self.onmessage = async (e) => {
  const { id, op } = e.data;
  let Module;
  try { Module = await engine(); }
  catch (ex) { postMessage({ id, error: 'Csound engine failed to load: ' + (ex?.message || ex) }); return; }
  try {
    if (op === 'probe') {
      postMessage({ id, ...probeCsound(Module, e.data.code) });
    } else {
      const wav = renderCsoundSync(Module, e.data);
      // FS.readFile returns a view on a fresh buffer — safe to transfer.
      postMessage({ id, wav }, [wav.buffer]);
    }
  } catch (ex) {
    const fatal = isTrap(ex);
    postMessage({ id, error: String(ex?.message || ex), compileError: !fatal && !!ex?.compileError, opError: !fatal && !ex?.compileError, fatal });
    if (fatal) self.close();
  }
};

// A WebAssembly trap (RuntimeError: memory access out of bounds, unreachable…)
// or an emscripten abort leaves the engine's memory in an unknown state.
function isTrap(ex) {
  return (typeof WebAssembly !== 'undefined' && ex instanceof WebAssembly.RuntimeError)
    || /memory access out of bounds|unreachable|table index is out of bounds|Aborted\(|abort\(/i.test(String(ex?.message || ex));
}
