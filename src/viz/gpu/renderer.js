// Backend selection for the editor's GPU wave layer.
//
// The editor only ever talks to the object this returns, and every method on it
// is "upload some immutable data", "set a scalar" or "draw this viewport" —
// nothing WebGL-typed crosses the boundary. That is deliberate: a WebGPU backend
// is the same file shape behind the same interface, and it can replace the two
// texture uploads with mapped buffers without the editor noticing.
//
// Returns null whenever the GPU path should not be used, in which case the editor
// keeps the worker + ImageBitmap renderer it has always had. That fallback is the
// code that ships today, not a new untested path, which is what makes it safe to
// decline for any reason at all.

import { createWebGL2Renderer } from './webgl2.js';

// Three ways to turn the GPU path off without a rebuild, in order of how likely
// each is to be reached:
//   ?wfxgpu=0                      one-off, for A/B and the visual diff
//   localStorage cdp-web-wfx-gpu   sticky, for a user on a machine where it misbehaves
//   window.CDP_DISABLE_WFX_GPU     for host WebViews (see host-bridge.js) — the VST's
//                                  CEF and the Ableton extension's WKWebView are the
//                                  least-tested surfaces and cannot pass a query string
export function gpuDisabled() {
  try {
    if (new URLSearchParams(location.search).get('wfxgpu') === '0') return true;
  } catch {}
  if (typeof window !== 'undefined' && window.CDP_DISABLE_WFX_GPU) return true;
  try {
    if (localStorage.getItem('cdp-web-wfx-gpu') === '0') return true;
  } catch {}
  return false;
}

export function createRenderer(opts = {}) {
  if (gpuDisabled()) return null;
  if (typeof document === 'undefined') return null;
  let allowSoftware = false;
  try {
    // Headless benchmarking runs on SwiftShader, where the GPU path is expected
    // to be slower — but its main-thread cost is still what we want to measure.
    allowSoftware = new URLSearchParams(location.search).get('wfxgpusoft') === '1';
  } catch {}
  try {
    return createWebGL2Renderer({ ...opts, allowSoftware });
  } catch (e) {
    console.warn('[wfx] GPU renderer unavailable:', e && e.message);
    return null;
  }
}
