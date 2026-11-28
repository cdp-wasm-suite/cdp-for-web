// Which full-screen audio view (if any) currently covers the desktop.
//
// Both pop-outs — the waveform navigator (waveform-editor.js) and the envelope
// editor (bpf-editor.js) — are single-instance overlays that stop short of the
// app's bottom transport bar. While one is up, that bar and the spacebar must
// drive *its* audio rather than the patch's Output (see toggleTransport in
// patcher.js), so the live instance publishes itself here.
//
// A view registers with setActiveView(api) on open and setActiveView(null, api)
// on close; passing the api on close makes it a no-op if another view has since
// taken over, so a late teardown can't clear someone else's registration.
//
// The api must expose { togglePlay(), isPlaying() }.

let current = null;

export function setActiveView(api, closing = null) {
  if (closing && current !== closing) return;   // a newer view already owns the slot
  current = api;
}

export const activeView = () => current;
