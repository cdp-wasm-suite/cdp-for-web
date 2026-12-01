import { decodeAudio, encodeWav, conformRate } from 'cdp-wasm';

// The SAF runtime ships in the repo-root saf/ directory. The wasm module is
// resolved against this file; the HRIR URL is user-editable on the nodes, so it
// is document-relative (like any URL typed into the app) and stored that way.
const DEFAULT_MODULE_BASE = '../../saf/saf-hoa-simd.js';
const DEFAULT_HRIR_URL = 'saf/saf-default-hrir.safhrir';
// Patches saved before the move to saf/ carry the old vendored path.
const LEGACY_HRIR_URL = /^(\.\/)?vendor\/saf\/saf-default-hrir\.safhrir$/;

const VBAP_DIM_AUTO = 0;
const VBAP_DIM_2D = 2;
const VBAP_DIM_3D = 3;
const HOA_NORM_N3D = 0;
const HOA_NORM_SN3D = 1;

let modulePromise = null;
const hrirPromises = new Map();

export const SPATIAL_POSITION_PARAMS = [
  {
    name: 'azimuth',
    label: 'Azimuth',
    min: -180,
    max: 180,
    step: 1,
    default: 0,
    env: true,
    help: 'Source azimuth in degrees. Use the ∿ editor or a breakpoint cable for movement.',
  },
  {
    name: 'elevation',
    label: 'Elevation',
    min: -90,
    max: 90,
    step: 1,
    default: 0,
    env: true,
    help: 'Source elevation in degrees. Use the ∿ editor or a breakpoint cable for movement.',
  },
];

export const SPATIAL_ROTATION_PARAMS = [
  {
    name: 'yaw',
    label: 'Yaw',
    min: -180,
    max: 180,
    step: 1,
    default: 0,
    env: true,
    help: 'Rotate the HOA soundfield around the vertical axis, in degrees.',
  },
  {
    name: 'pitch',
    label: 'Pitch',
    min: -180,
    max: 180,
    step: 1,
    default: 0,
    env: true,
    help: 'Rotate the HOA soundfield around the lateral axis, in degrees.',
  },
  {
    name: 'roll',
    label: 'Roll',
    min: -180,
    max: 180,
    step: 1,
    default: 0,
    env: true,
    help: 'Rotate the HOA soundfield around the front/back axis, in degrees.',
  },
];

export function spatialFeatureDisabled() {
  if (globalThis.CDP_DISABLE_SPATIAL_AUDIO === true) return true;
  try {
    if (localStorage.getItem('cdp-web-spatial') === '0') return true;
  } catch {}
  try {
    return new URLSearchParams(location.search).get('spatial') === '0';
  } catch {
    return false;
  }
}

// Left before right (azimuth grows to the left; output channels follow the
// list) — kept in step with the patcher's SPATIAL_LAYOUTS presets.
export function defaultVbapSpeakers(layout = 'stereo') {
  if (layout === 'quad') return new Float32Array([45, 0, -45, 0, 135, 0, -135, 0]);
  if (layout === 'octagon') return new Float32Array([22.5, 0, -22.5, 0, 67.5, 0, -67.5, 0, 112.5, 0, -112.5, 0, 157.5, 0, -157.5, 0]);
  return new Float32Array([30, 0, -30, 0]);
}

export function parseSpeakerLayout(text, fallback = 'stereo') {
  const src = String(text || '').trim();
  if (!src) return defaultVbapSpeakers(fallback);
  const values = src.split(/[\s,;]+/).filter(Boolean).map(Number);
  if (values.length < 4 || values.length % 2 !== 0 || values.some((v) => !Number.isFinite(v))) {
    throw new Error('speaker layout must be azimuth/elevation pairs, e.g. "-30 0, 30 0"');
  }
  return new Float32Array(values);
}

function sortedPoints(points) {
  return (Array.isArray(points) ? points : [])
    .filter((p) => Array.isArray(p) && p.length >= 2 && Number.isFinite(+p[0]) && Number.isFinite(+p[1]))
    .map(([t, v]) => [+t, +v])
    .sort((a, b) => a[0] - b[0]);
}

export function sampleBreakpoint(points, length, sampleRate, fallback = 0) {
  const frames = Math.max(0, length | 0);
  const out = new Float32Array(frames);
  const pts = sortedPoints(points);
  if (!pts.length) {
    out.fill(Number(fallback) || 0);
    return out;
  }
  if (pts.length === 1) {
    out.fill(pts[0][1]);
    return out;
  }
  let seg = 0;
  for (let i = 0; i < frames; i++) {
    const t = i / sampleRate;
    while (seg < pts.length - 2 && t > pts[seg + 1][0]) seg++;
    const a = pts[seg];
    const b = pts[seg + 1];
    if (t <= pts[0][0]) out[i] = pts[0][1];
    else if (t >= pts[pts.length - 1][0]) out[i] = pts[pts.length - 1][1];
    else {
      const frac = (t - a[0]) / Math.max(1.0e-9, b[0] - a[0]);
      out[i] = a[1] + (b[1] - a[1]) * frac;
    }
  }
  return out;
}

export function makeGesture(length, sampleRate, {
  azimuth = 0,
  elevation = 0,
  automation = {},
} = {}) {
  return {
    azi: sampleBreakpoint(automation.azimuth, length, sampleRate, azimuth),
    elev: sampleBreakpoint(automation.elevation, length, sampleRate, elevation),
  };
}

export function makeRotationGesture(length, sampleRate, {
  yaw = 0,
  pitch = 0,
  roll = 0,
  automation = {},
} = {}) {
  return {
    yaw: sampleBreakpoint(automation.yaw, length, sampleRate, yaw),
    pitch: sampleBreakpoint(automation.pitch, length, sampleRate, pitch),
    roll: sampleBreakpoint(automation.roll, length, sampleRate, roll),
  };
}

export async function loadSafSpatialModule({ moduleUrl = null } = {}) {
  if (spatialFeatureDisabled()) {
    throw new Error('SAF spatial audio is disabled');
  }
  const url = moduleUrl || DEFAULT_MODULE_BASE;
  const moduleHref = new URL(url, import.meta.url).href;
  if (!modulePromise || modulePromise.url !== moduleHref) {
    const promise = import(moduleHref).then(({ default: createSaf }) => createSaf({
      locateFile(path) {
        return new URL(path, moduleHref).href;
      },
    }));
    promise.url = moduleHref;
    modulePromise = promise;
  }
  return modulePromise;
}

function viewForBinary(data) {
  if (data instanceof ArrayBuffer) return { buffer: data, byteOffset: 0, byteLength: data.byteLength };
  if (ArrayBuffer.isView(data)) {
    const buffer = data.buffer.slice(data.byteOffset, data.byteOffset + data.byteLength);
    return { buffer, byteOffset: 0, byteLength: buffer.byteLength };
  }
  throw new Error('HRIR asset must be an ArrayBuffer or typed array');
}

function ascii(dataView, offset, length) {
  let out = '';
  for (let i = 0; i < length; i += 1) out += String.fromCharCode(dataView.getUint8(offset + i));
  return out;
}

export function parseSafHrirAsset(data) {
  const src = viewForBinary(data);
  if (src.byteLength < 32) throw new Error('SAF HRIR asset is too small');
  const dv = new DataView(src.buffer, src.byteOffset, src.byteLength);
  if (ascii(dv, 0, 8) !== 'SAFHRIR1') throw new Error('Unsupported SAF HRIR asset format');
  const version = dv.getUint32(8, true);
  const nDirs = dv.getUint32(12, true);
  const hrirLength = dv.getUint32(16, true);
  const sampleRate = dv.getUint32(20, true);
  const nEars = dv.getUint32(24, true);
  const layout = dv.getUint32(28, true);
  if (version !== 1 || nEars !== 2 || layout !== 0) throw new Error('Unsupported SAF HRIR asset version/layout');
  const hrirCount = nDirs * nEars * hrirLength;
  const dirCount = nDirs * 2;
  const hrirByteOffset = src.byteOffset + 32;
  const dirsByteOffset = hrirByteOffset + hrirCount * 4;
  const end = dirsByteOffset + dirCount * 4;
  if (end > src.byteOffset + src.byteLength) throw new Error('Truncated SAF HRIR asset');
  return {
    nDirs,
    hrirLength,
    sampleRate,
    hrirs: new Float32Array(src.buffer, hrirByteOffset, hrirCount),
    dirs: new Float32Array(src.buffer, dirsByteOffset, dirCount),
  };
}

// The bundled HRIRs are measured at one rate (48 kHz); convolving them
// unchanged with audio at another rate stretches their frequency response and
// interaural delays. Resample with a Kaiser-windowed sinc (cut off at the lower
// Nyquist, so downsampling is band-limited). HRIRs are short, so the direct
// O(N·taps) loop is cheap; results are cached per asset and rate.
const resampledHrirs = new WeakMap();

function besselI0(x) {
  let sum = 1, term = 1;
  for (let k = 1; k < 50; k++) {
    term *= (x / (2 * k)) ** 2;
    sum += term;
    if (term < sum * 1e-12) break;
  }
  return sum;
}

function resampleSinc(src, ratio, outLen, halfTaps = 32, beta = 8.6) {
  const out = new Float32Array(outLen);
  const cutoff = Math.min(1, ratio); // relative to the input Nyquist
  const i0Beta = besselI0(beta);
  for (let n = 0; n < outLen; n++) {
    const t = n / ratio;
    const centre = Math.floor(t);
    let acc = 0;
    for (let k = centre - halfTaps + 1; k <= centre + halfTaps; k++) {
      if (k < 0 || k >= src.length) continue;
      const x = t - k;
      const w = Math.abs(x) >= halfTaps ? 0 : besselI0(beta * Math.sqrt(1 - (x / halfTaps) ** 2)) / i0Beta;
      const arg = Math.PI * cutoff * x;
      acc += src[k] * w * cutoff * (arg === 0 ? 1 : Math.sin(arg) / arg);
    }
    // Taps scale with 1/ratio so the filter's gain (sum over taps) is unchanged.
    out[n] = acc / ratio;
  }
  return out;
}

export function resampleHrirAsset(asset, targetRate) {
  const fromRate = Number(asset.sampleRate) || 48000;
  const toRate = Number(targetRate) || fromRate;
  if (toRate === fromRate) return asset;
  let byRate = resampledHrirs.get(asset);
  if (!byRate) resampledHrirs.set(asset, byRate = new Map());
  if (byRate.has(toRate)) return byRate.get(toRate);
  const ratio = toRate / fromRate;
  const inLen = asset.hrirLength;
  const outLen = Math.max(1, Math.round(inLen * ratio));
  const nFilters = asset.nDirs * 2;
  const hrirs = new Float32Array(nFilters * outLen);
  for (let f = 0; f < nFilters; f++) {
    hrirs.set(resampleSinc(asset.hrirs.subarray(f * inLen, (f + 1) * inLen), ratio, outLen), f * outLen);
  }
  const out = { ...asset, hrirLength: outLen, sampleRate: toRate, hrirs };
  byRate.set(toRate, out);
  return out;
}

export async function loadSafHrirAsset(url = DEFAULT_HRIR_URL) {
  const src = !url || LEGACY_HRIR_URL.test(url) ? DEFAULT_HRIR_URL : url;
  const href = new URL(src, globalThis.document?.baseURI || import.meta.url).href;
  if (!hrirPromises.has(href)) {
    hrirPromises.set(href, fetch(href)
      .then((res) => {
        if (!res.ok) throw new Error(`Could not download SAF HRIR asset (${res.status})`);
        return res.arrayBuffer();
      })
      .then(parseSafHrirAsset));
  }
  return hrirPromises.get(href);
}

function mallocFloats(mod, valuesOrLength) {
  const length = typeof valuesOrLength === 'number' ? valuesOrLength : valuesOrLength.length;
  const ptr = mod._malloc(length * 4);
  if (!ptr) throw new Error('SAF wasm allocation failed');
  if (typeof valuesOrLength !== 'number') {
    new Float32Array(mod.HEAPF32.buffer, ptr, length).set(valuesOrLength);
  }
  return ptr;
}

function inferHoaOrder(channelCount) {
  const order = Math.sqrt(channelCount) - 1;
  if (!Number.isInteger(order) || order < 0) {
    throw new Error('HOA channel count must be square: (order + 1)^2');
  }
  return order;
}

export async function renderVbapMonoGesture({
  input,
  azimuth,
  elevation,
  speakers,
  dimension = VBAP_DIM_AUTO,
  updateIntervalSamples = 64,
} = {}) {
  if (!(input instanceof Float32Array)) throw new Error('input must be a Float32Array');
  if (!(azimuth instanceof Float32Array) || azimuth.length !== input.length) throw new Error('azimuth must match input length');
  if (!(elevation instanceof Float32Array) || elevation.length !== input.length) throw new Error('elevation must match input length');
  if (!(speakers instanceof Float32Array) || speakers.length < 4 || speakers.length % 2 !== 0) throw new Error('speakers must be Float32Array azimuth/elevation pairs');
  if (![VBAP_DIM_AUTO, VBAP_DIM_2D, VBAP_DIM_3D].includes(Number(dimension))) throw new Error('VBAP dimension must be 0, 2, or 3');

  const mod = await loadSafSpatialModule();
  const nSamples = input.length;
  const nSpeakers = speakers.length / 2;
  const ptrs = [];
  try {
    const inputPtr = mallocFloats(mod, input); ptrs.push(inputPtr);
    const aziPtr = mallocFloats(mod, azimuth); ptrs.push(aziPtr);
    const elevPtr = mallocFloats(mod, elevation); ptrs.push(elevPtr);
    const speakersPtr = mallocFloats(mod, speakers); ptrs.push(speakersPtr);
    const outPtr = mallocFloats(mod, nSamples * nSpeakers); ptrs.push(outPtr);

    const result = mod._safw_vbap_pan_mono_gesture(
      inputPtr,
      aziPtr,
      elevPtr,
      nSamples,
      speakersPtr,
      nSpeakers,
      outPtr,
      Number(dimension),
      Math.max(1, updateIntervalSamples | 0),
    );
    if (result < 0) throw new Error(`SAF VBAP render failed (${result})`);

    const outHeap = new Float32Array(mod.HEAPF32.buffer, outPtr, nSamples * nSpeakers);
    return Array.from({ length: nSpeakers }, (_, ch) => outHeap.slice(ch * nSamples, (ch + 1) * nSamples));
  } finally {
    for (const ptr of ptrs.reverse()) mod._free(ptr);
  }
}

export async function renderHoaEncodeGesture({
  input,
  azimuth,
  elevation,
  order = 1,
  norm = HOA_NORM_SN3D,
} = {}) {
  if (!(input instanceof Float32Array)) throw new Error('input must be a Float32Array');
  if (!(azimuth instanceof Float32Array) || azimuth.length !== input.length) throw new Error('azimuth must match input length');
  if (!(elevation instanceof Float32Array) || elevation.length !== input.length) throw new Error('elevation must match input length');
  const mod = await loadSafSpatialModule();
  const hoaOrder = Math.max(0, Math.min(mod._safw_max_order(), Number(order) | 0));
  const nSamples = input.length;
  const nSH = mod._safw_order_to_nsh(hoaOrder);
  const ptrs = [];
  try {
    const inputPtr = mallocFloats(mod, input); ptrs.push(inputPtr);
    const aziPtr = mallocFloats(mod, azimuth); ptrs.push(aziPtr);
    const elevPtr = mallocFloats(mod, elevation); ptrs.push(elevPtr);
    const outPtr = mallocFloats(mod, nSamples * nSH); ptrs.push(outPtr);
    const result = mod._safw_encode_mono_hoa_gesture(
      inputPtr,
      aziPtr,
      elevPtr,
      nSamples,
      hoaOrder,
      outPtr,
      Number(norm),
    );
    if (result < 0) throw new Error(`SAF HOA encode failed (${result})`);
    const outHeap = new Float32Array(mod.HEAPF32.buffer, outPtr, nSamples * nSH);
    return Array.from({ length: nSH }, (_, ch) => outHeap.slice(ch * nSamples, (ch + 1) * nSamples));
  } finally {
    for (const ptr of ptrs.reverse()) mod._free(ptr);
  }
}

export async function renderHoaDecodeSad({
  channels,
  speakers,
  order = null,
  norm = HOA_NORM_SN3D,
} = {}) {
  if (!Array.isArray(channels) || !channels.length || !(channels[0] instanceof Float32Array)) {
    throw new Error('channels must be Float32Array[]');
  }
  if (!(speakers instanceof Float32Array) || speakers.length < 4 || speakers.length % 2 !== 0) {
    throw new Error('speakers must be Float32Array azimuth/elevation pairs');
  }
  const mod = await loadSafSpatialModule();
  const nSamples = channels[0].length;
  if (!channels.every((ch) => ch.length === nSamples)) throw new Error('HOA channels must have equal lengths');
  const hoaOrder = order == null ? inferHoaOrder(channels.length) : Number(order);
  if (!Number.isInteger(hoaOrder) || hoaOrder < 0) throw new Error('HOA order must be a non-negative integer');
  const nSH = mod._safw_order_to_nsh(hoaOrder);
  if (channels.length !== nSH) throw new Error(`HOA order ${hoaOrder} expects ${nSH} channels, got ${channels.length}`);

  const nSpeakers = speakers.length / 2;
  const ptrs = [];
  try {
    const inputPtr = mallocFloats(mod, nSamples * nSH); ptrs.push(inputPtr);
    const inputHeap = new Float32Array(mod.HEAPF32.buffer, inputPtr, nSamples * nSH);
    for (let ch = 0; ch < nSH; ch++) inputHeap.set(channels[ch], ch * nSamples);
    const speakersPtr = mallocFloats(mod, speakers); ptrs.push(speakersPtr);
    const outPtr = mallocFloats(mod, nSamples * nSpeakers); ptrs.push(outPtr);
    const result = mod._safw_decode_hoa_sad(
      inputPtr,
      nSamples,
      hoaOrder,
      speakersPtr,
      nSpeakers,
      outPtr,
      Number(norm),
    );
    if (result < 0) throw new Error(`SAF HOA decode failed (${result})`);
    const outHeap = new Float32Array(mod.HEAPF32.buffer, outPtr, nSamples * nSpeakers);
    return Array.from({ length: nSpeakers }, (_, ch) => outHeap.slice(ch * nSamples, (ch + 1) * nSamples));
  } finally {
    for (const ptr of ptrs.reverse()) mod._free(ptr);
  }
}

export async function renderHoaRotateGesture({
  channels,
  yaw,
  pitch,
  roll,
  order = null,
  rollPitchYaw = 0,
} = {}) {
  if (!Array.isArray(channels) || !channels.length || !(channels[0] instanceof Float32Array)) {
    throw new Error('channels must be Float32Array[]');
  }
  const mod = await loadSafSpatialModule();
  const nSamples = channels[0].length;
  if (!channels.every((ch) => ch.length === nSamples)) throw new Error('HOA channels must have equal lengths');
  if (!(yaw instanceof Float32Array) || yaw.length !== nSamples) throw new Error('yaw must match input length');
  if (!(pitch instanceof Float32Array) || pitch.length !== nSamples) throw new Error('pitch must match input length');
  if (!(roll instanceof Float32Array) || roll.length !== nSamples) throw new Error('roll must match input length');
  const hoaOrder = order == null ? inferHoaOrder(channels.length) : Number(order);
  if (!Number.isInteger(hoaOrder) || hoaOrder < 0) throw new Error('HOA order must be a non-negative integer');
  const nSH = mod._safw_order_to_nsh(hoaOrder);
  if (channels.length !== nSH) throw new Error(`HOA order ${hoaOrder} expects ${nSH} channels, got ${channels.length}`);

  const ptrs = [];
  try {
    const inputPtr = mallocFloats(mod, nSamples * nSH); ptrs.push(inputPtr);
    const inputHeap = new Float32Array(mod.HEAPF32.buffer, inputPtr, nSamples * nSH);
    for (let ch = 0; ch < nSH; ch++) inputHeap.set(channels[ch], ch * nSamples);
    const yawPtr = mallocFloats(mod, yaw); ptrs.push(yawPtr);
    const pitchPtr = mallocFloats(mod, pitch); ptrs.push(pitchPtr);
    const rollPtr = mallocFloats(mod, roll); ptrs.push(rollPtr);
    const outPtr = mallocFloats(mod, nSamples * nSH); ptrs.push(outPtr);
    const result = mod._safw_rotate_hoa_gesture(
      inputPtr,
      yawPtr,
      pitchPtr,
      rollPtr,
      nSamples,
      hoaOrder,
      outPtr,
      Number(rollPitchYaw) ? 1 : 0,
    );
    if (result < 0) throw new Error(`SAF HOA rotate failed (${result})`);
    const outHeap = new Float32Array(mod.HEAPF32.buffer, outPtr, nSamples * nSH);
    return Array.from({ length: nSH }, (_, ch) => outHeap.slice(ch * nSamples, (ch + 1) * nSamples));
  } finally {
    for (const ptr of ptrs.reverse()) mod._free(ptr);
  }
}

export async function renderHoaBinauralSad({
  channels,
  hrirAsset,
  order = null,
  norm = HOA_NORM_SN3D,
} = {}) {
  if (!Array.isArray(channels) || !channels.length || !(channels[0] instanceof Float32Array)) {
    throw new Error('channels must be Float32Array[]');
  }
  if (!hrirAsset || !(hrirAsset.hrirs instanceof Float32Array) || !(hrirAsset.dirs instanceof Float32Array)) {
    throw new Error('hrirAsset must be a parsed SAF HRIR asset');
  }
  const mod = await loadSafSpatialModule();
  const nSamples = channels[0].length;
  if (!channels.every((ch) => ch.length === nSamples)) throw new Error('HOA channels must have equal lengths');
  const hoaOrder = order == null ? inferHoaOrder(channels.length) : Number(order);
  if (!Number.isInteger(hoaOrder) || hoaOrder < 0) throw new Error('HOA order must be a non-negative integer');
  const nSH = mod._safw_order_to_nsh(hoaOrder);
  if (channels.length !== nSH) throw new Error(`HOA order ${hoaOrder} expects ${nSH} channels, got ${channels.length}`);
  const nDirs = Number(hrirAsset.nDirs) | 0;
  const hrirLength = Number(hrirAsset.hrirLength) | 0;
  if (hrirAsset.hrirs.length !== nDirs * 2 * hrirLength || hrirAsset.dirs.length !== nDirs * 2) {
    throw new Error('Invalid SAF HRIR asset dimensions');
  }
  const outNSamples = mod._safw_binaural_output_len(nSamples, hrirLength);
  if (outNSamples <= 0) throw new Error('SAF binaural output length failed');

  const ptrs = [];
  try {
    const inputPtr = mallocFloats(mod, nSamples * nSH); ptrs.push(inputPtr);
    const inputHeap = new Float32Array(mod.HEAPF32.buffer, inputPtr, nSamples * nSH);
    for (let ch = 0; ch < nSH; ch++) inputHeap.set(channels[ch], ch * nSamples);
    const hrirPtr = mallocFloats(mod, hrirAsset.hrirs); ptrs.push(hrirPtr);
    const dirsPtr = mallocFloats(mod, hrirAsset.dirs); ptrs.push(dirsPtr);
    const outPtr = mallocFloats(mod, outNSamples * 2); ptrs.push(outPtr);
    const result = mod._safw_decode_hoa_binaural_sad(
      inputPtr,
      nSamples,
      hoaOrder,
      hrirPtr,
      dirsPtr,
      nDirs,
      hrirLength,
      outPtr,
      outNSamples,
      Number(norm),
    );
    if (result < 0) throw new Error(`SAF HOA binaural decode failed (${result})`);
    const outHeap = new Float32Array(mod.HEAPF32.buffer, outPtr, outNSamples * 2);
    return [
      outHeap.slice(0, outNSamples),
      outHeap.slice(outNSamples, outNSamples * 2),
    ];
  } finally {
    for (const ptr of ptrs.reverse()) mod._free(ptr);
  }
}

export async function renderBinauralMonoGesture({
  input,
  azimuth,
  elevation,
  hrirAsset,
  updateIntervalSamples = 128,
} = {}) {
  if (!(input instanceof Float32Array)) throw new Error('input must be a Float32Array');
  if (!(azimuth instanceof Float32Array) || azimuth.length !== input.length) throw new Error('azimuth must match input length');
  if (!(elevation instanceof Float32Array) || elevation.length !== input.length) throw new Error('elevation must match input length');
  if (!hrirAsset || !(hrirAsset.hrirs instanceof Float32Array) || !(hrirAsset.dirs instanceof Float32Array)) {
    throw new Error('hrirAsset must be a parsed SAF HRIR asset');
  }
  const mod = await loadSafSpatialModule();
  const nSamples = input.length;
  const nDirs = Number(hrirAsset.nDirs) | 0;
  const hrirLength = Number(hrirAsset.hrirLength) | 0;
  if (hrirAsset.hrirs.length !== nDirs * 2 * hrirLength || hrirAsset.dirs.length !== nDirs * 2) {
    throw new Error('Invalid SAF HRIR asset dimensions');
  }
  const outNSamples = mod._safw_binaural_output_len(nSamples, hrirLength);
  if (outNSamples <= 0) throw new Error('SAF binaural output length failed');
  if (typeof mod._safw_binauralise_mono_interp_ps_gesture !== 'function') {
    throw new Error('SAF module is missing the phase-simplified binaural panner ABI');
  }

  const ptrs = [];
  try {
    const inputPtr = mallocFloats(mod, input); ptrs.push(inputPtr);
    const aziPtr = mallocFloats(mod, azimuth); ptrs.push(aziPtr);
    const elevPtr = mallocFloats(mod, elevation); ptrs.push(elevPtr);
    const hrirPtr = mallocFloats(mod, hrirAsset.hrirs); ptrs.push(hrirPtr);
    const dirsPtr = mallocFloats(mod, hrirAsset.dirs); ptrs.push(dirsPtr);
    const outPtr = mallocFloats(mod, outNSamples * 2); ptrs.push(outPtr);
    const result = mod._safw_binauralise_mono_interp_ps_gesture(
      inputPtr,
      aziPtr,
      elevPtr,
      nSamples,
      hrirPtr,
      dirsPtr,
      nDirs,
      hrirLength,
      outPtr,
      outNSamples,
      Math.max(1, updateIntervalSamples | 0),
      Number(hrirAsset.sampleRate) || 48000,
    );
    if (result < 0) throw new Error(`SAF binaural panner failed (${result})`);
    const outHeap = new Float32Array(mod.HEAPF32.buffer, outPtr, outNSamples * 2);
    return [
      outHeap.slice(0, outNSamples),
      outHeap.slice(outNSamples, outNSamples * 2),
    ];
  } finally {
    for (const ptr of ptrs.reverse()) mod._free(ptr);
  }
}

export async function renderVbapGestureWav(inputWav, options = {}) {
  const decoded = decodeAudio(inputWav);
  const mono = decoded.channelData[options.inputChannel || 0] || new Float32Array(decoded.length);
  const speakers = options.speakers || parseSpeakerLayout(options.speakerText, options.layout);
  const gesture = options.gesture || makeGesture(decoded.length, decoded.sampleRate, options);
  const updateIntervalSamples = options.updateIntervalSamples ??
    Math.max(1, Math.round((options.updateIntervalMs ?? 10) * decoded.sampleRate / 1000));
  const channelData = await renderVbapMonoGesture({
    input: mono,
    azimuth: gesture.azi,
    elevation: gesture.elev,
    speakers,
    dimension: options.dimension ?? VBAP_DIM_AUTO,
    updateIntervalSamples,
  });
  return encodeWav({ sampleRate: decoded.sampleRate, channelData });
}

export async function renderBinauralPannerWav(inputWav, options = {}) {
  const decoded = decodeAudio(inputWav);
  const mono = decoded.channelData[options.inputChannel || 0] || new Float32Array(decoded.length);
  const hrirAsset = resampleHrirAsset(options.hrirAsset || await loadSafHrirAsset(options.hrirUrl), decoded.sampleRate);
  const gesture = options.gesture || makeGesture(decoded.length, decoded.sampleRate, options);
  const updateIntervalSamples = options.updateIntervalSamples ??
    (options.updateIntervalMs == null
      ? 128
      : Math.max(1, Math.round(Number(options.updateIntervalMs) * decoded.sampleRate / 1000)));
  const channelData = await renderBinauralMonoGesture({
    input: mono,
    azimuth: gesture.azi,
    elevation: gesture.elev,
    hrirAsset,
    updateIntervalSamples,
  });
  return encodeWav({ sampleRate: decoded.sampleRate, channelData });
}

export async function renderHoaEncodeGestureWav(inputWav, options = {}) {
  const decoded = decodeAudio(inputWav);
  const mono = decoded.channelData[options.inputChannel || 0] || new Float32Array(decoded.length);
  const gesture = options.gesture || makeGesture(decoded.length, decoded.sampleRate, options);
  const channelData = await renderHoaEncodeGesture({
    input: mono,
    azimuth: gesture.azi,
    elevation: gesture.elev,
    order: options.order ?? 1,
    norm: options.norm ?? HOA_NORM_SN3D,
  });
  return encodeWav({ sampleRate: decoded.sampleRate, channelData });
}

export async function renderHoaDecodeSadWav(inputWav, options = {}) {
  const decoded = decodeAudio(inputWav);
  const speakers = options.speakers || parseSpeakerLayout(options.speakerText, options.layout);
  const channelData = await renderHoaDecodeSad({
    channels: decoded.channelData,
    speakers,
    order: options.order == null || options.order === '' ? null : Number(options.order),
    norm: options.norm ?? HOA_NORM_SN3D,
  });
  return encodeWav({ sampleRate: decoded.sampleRate, channelData });
}

export async function renderHoaRotateGestureWav(inputWav, options = {}) {
  const decoded = decodeAudio(inputWav);
  const gesture = options.gesture || makeRotationGesture(decoded.length, decoded.sampleRate, options);
  const channelData = await renderHoaRotateGesture({
    channels: decoded.channelData,
    yaw: gesture.yaw,
    pitch: gesture.pitch,
    roll: gesture.roll,
    order: options.order == null || options.order === '' ? null : Number(options.order),
    rollPitchYaw: options.rollPitchYaw ?? 0,
  });
  return encodeWav({ sampleRate: decoded.sampleRate, channelData });
}

export async function renderHoaBinauralSadWav(inputWav, options = {}) {
  const decoded = decodeAudio(inputWav);
  const hrirAsset = resampleHrirAsset(options.hrirAsset || await loadSafHrirAsset(options.hrirUrl), decoded.sampleRate);
  const channelData = await renderHoaBinauralSad({
    channels: decoded.channelData,
    hrirAsset,
    order: options.order == null || options.order === '' ? null : Number(options.order),
    norm: options.norm ?? HOA_NORM_SN3D,
  });
  return encodeWav({ sampleRate: decoded.sampleRate, channelData });
}

// ---- shoebox room (SAF image-source model) ----------------------------------
// Source position as fractions of the room, so automation stays valid when the
// room is resized. The listener faces the front wall (+X); azimuth follows
// SAF: Y grows to the listener's left.
export const SPATIAL_ROOM_PARAMS = [
  { name: 'srcX', label: 'Source X', min: 0, max: 1, step: 0.01, default: 0.7, env: true,
    help: 'Source position from the back wall (0) to the front wall (1) — the listener faces the front.' },
  { name: 'srcY', label: 'Source Y', min: 0, max: 1, step: 0.01, default: 0.5, env: true,
    help: 'Source position from the right wall (0) to the left wall (1).' },
  { name: 'srcZ', label: 'Source Z', min: 0, max: 1, step: 0.01, default: 0.5, env: true,
    help: 'Source height from the floor (0) to the ceiling (1).' },
];

// Absorption per octave band, 125 Hz – 8 kHz, applied to all six surfaces.
// Typical published coefficients for the named finishes, rounded.
export const ROOM_MATERIALS = {
  concrete: { label: 'Concrete / tile', abs: [0.01, 0.01, 0.02, 0.02, 0.02, 0.03, 0.04] },
  stone: { label: 'Stone hall', abs: [0.02, 0.02, 0.03, 0.04, 0.05, 0.05, 0.06] },
  plaster: { label: 'Plaster room', abs: [0.10, 0.08, 0.05, 0.04, 0.04, 0.05, 0.06] },
  wood: { label: 'Wooden room', abs: [0.15, 0.11, 0.10, 0.07, 0.06, 0.07, 0.08] },
  living: { label: 'Furnished living room', abs: [0.20, 0.25, 0.30, 0.35, 0.40, 0.45, 0.50] },
  studio: { label: 'Treated studio', abs: [0.40, 0.60, 0.80, 0.85, 0.85, 0.85, 0.85] },
};
const ROOM_LOWEST_BAND = 125;
const ROOM_MAX_BANDS = 7;
// A moving source re-renders its early reflections as it moves (cost grows
// with the cube of this span); the diffuse rest comes from a static render at
// the path's average position. The two partition the image sources exactly.
export const ROOM_EARLY_S = 0.08;
const ROOM_BLOCK = 512;

// Octave bands the sample rate allows: the top band edge must stay below
// Nyquist, and SAF's filterbank takes 1 band or 3+.
function roomBands(sampleRate) {
  let n = ROOM_MAX_BANDS;
  while (n > 1 && ROOM_LOWEST_BAND * 2 ** (n - 1.5) >= sampleRate / 2) n--;
  return n === 2 ? 1 : n;
}

function roomAbsorption(material, nBands) {
  const abs = (ROOM_MATERIALS[material] || ROOM_MATERIALS.plaster).abs;
  // with fewer bands the top one covers everything above it: use the mean
  const bands = nBands === 1 ? [abs.reduce((a, b) => a + b, 0) / abs.length] : abs.slice(0, nBands);
  const out = new Float32Array(nBands * 6);
  for (let b = 0; b < nBands; b++) out.fill(bands[b], b * 6, b * 6 + 6);
  return out;
}

const clamp01 = (v) => Math.max(0, Math.min(1, Number(v) || 0));

// input: mono Float32Array. dims [L, W, H] m; listener [x, y, z] fractions;
// path {x, y, z}: per-sample fractions (Float32Array) or numbers.
// Returns { channels: ACN HOA Float32Array[], irTime, requestedIrTime, moving }.
export async function renderRoom({
  input, sampleRate, dims = [8, 6, 3], material = 'plaster', listener = [0.3, 0.5, 0.5],
  path = { x: 0.7, y: 0.5, z: 0.5 }, order = 1, norm = HOA_NORM_SN3D, irTime = 0.5,
} = {}) {
  if (!(input instanceof Float32Array)) throw new Error('input must be a Float32Array');
  const mod = await loadSafSpatialModule();
  const fs = sampleRate, n = input.length;
  const L = Math.max(1, Number(dims[0]) || 8), W = Math.max(1, Number(dims[1]) || 6), H = Math.max(1, Number(dims[2]) || 3);
  const hoaOrder = Math.max(0, Math.min(7, Number(order) | 0));
  const nSH = (hoaOrder + 1) ** 2;
  const nBands = roomBands(fs);
  const requested = Math.max(0.02, Number(irTime) || 0.5);
  const moving = ['x', 'y', 'z'].some((k) => path[k] instanceof Float32Array);
  const at = (k, i) => clamp01(path[k] instanceof Float32Array ? path[k][Math.min(i, path[k].length - 1)] : path[k]);
  const mean = (k) => {
    if (!(path[k] instanceof Float32Array)) return clamp01(path[k]);
    let sum = 0; for (const v of path[k]) sum += clamp01(v); return sum / Math.max(1, path[k].length);
  };
  const ptrs = [];
  const alloc = (arrOrLen) => { const p = mallocFloats(mod, arrOrLen); ptrs.push(p); return p; };
  try {
    const dimsPtr = alloc(new Float32Array([L, W, H]));
    const irFit = mod._safw_roomsim_fit_time(dimsPtr, hoaOrder, nBands, requested);
    const rirLen = mod._safw_roomsim_rir_len(fs, irFit);
    const outLen = n + rirLen - 1;
    const absPtr = alloc(roomAbsorption(material, nBands));
    const recPtr = alloc(new Float32Array([clamp01(listener[0]) * L, clamp01(listener[1]) * W, clamp01(listener[2]) * H]));
    const inPtr = alloc(input);
    const outPtr = alloc(nSH * outLen);
    const staticAt = (src, minTime, dst) => {
      const srcPtr = alloc(new Float32Array(src));
      const rc = mod._safw_roomsim_render_static(inPtr, n, fs, dimsPtr, absPtr, nBands, ROOM_LOWEST_BAND, srcPtr, recPtr,
        hoaOrder, minTime, irFit, dst, outLen, Number(norm));
      if (rc < 0) throw new Error(`SAF room simulation failed (${rc})`);
    };
    if (!moving) {
      staticAt([at('x', 0) * L, at('y', 0) * W, at('z', 0) * H], 0, outPtr);
    } else {
      // early reflections follow the path (input padded with the tail) ...
      const early = Math.min(ROOM_EARLY_S, irFit);
      const padded = new Float32Array(outLen); padded.set(input);
      const sx = new Float32Array(outLen), sy = new Float32Array(outLen), sz = new Float32Array(outLen);
      for (let i = 0; i < outLen; i++) { sx[i] = at('x', i) * L; sy[i] = at('y', i) * W; sz[i] = at('z', i) * H; }
      const padPtr = alloc(padded), sxPtr = alloc(sx), syPtr = alloc(sy), szPtr = alloc(sz);
      const rc = mod._safw_roomsim_render_moving(padPtr, outLen, fs, dimsPtr, absPtr, nBands, ROOM_LOWEST_BAND,
        sxPtr, syPtr, szPtr, recPtr, hoaOrder, early, ROOM_BLOCK, outPtr, Number(norm));
      if (rc < 0) throw new Error(`SAF room simulation failed (${rc})`);
      // ... and the late part comes from the path's average position
      if (irFit > early) {
        const latePtr = alloc(nSH * outLen);
        staticAt([mean('x') * L, mean('y') * W, mean('z') * H], early, latePtr);
        const o = new Float32Array(mod.HEAPF32.buffer, outPtr, nSH * outLen);
        const l = new Float32Array(mod.HEAPF32.buffer, latePtr, nSH * outLen);
        for (let i = 0; i < o.length; i++) o[i] += l[i];
      }
    }
    const heap = new Float32Array(mod.HEAPF32.buffer, outPtr, nSH * outLen);
    const channels = Array.from({ length: nSH }, (_, ch) => heap.slice(ch * outLen, (ch + 1) * outLen));
    return { channels, irTime: irFit, requestedIrTime: requested, moving };
  } finally {
    for (const p of ptrs.reverse()) mod._free(p);
  }
}

// automation: { srcX: [[tSec, frac], …], … } (from the node's envelopes/cables).
export async function renderRoomWav(inputWav, options = {}) {
  const decoded = decodeAudio(inputWav);
  const mono = decoded.channelData[options.inputChannel || 0] || new Float32Array(decoded.length);
  const auto = options.automation || {};
  const sr = decoded.sampleRate;
  const axis = (name, value) => (auto[name] && auto[name].length ? sampleBreakpoint(auto[name], mono.length, sr, value) : Number(value));
  const res = await renderRoom({
    input: mono, sampleRate: sr, dims: options.dims, material: options.material, listener: options.listener,
    path: { x: axis('srcX', options.srcX ?? 0.7), y: axis('srcY', options.srcY ?? 0.5), z: axis('srcZ', options.srcZ ?? 0.5) },
    order: options.order ?? 1, norm: options.norm ?? HOA_NORM_SN3D, irTime: options.irTime ?? 0.5,
  });
  return { wav: encodeWav({ sampleRate: sr, channelData: res.channels }), irTime: res.irTime, requestedIrTime: res.requestedIrTime, moving: res.moving };
}

// ---- convolution (SAF partitioned convolvers) ---------------------------------
// How an IR's channels are applied, from the two channel counts:
//   IR 1 ch            the one IR on every input channel
//   IR ch == input ch  channel by channel
//   input 1 ch, IR N   mono in -> N out (a stereo reverb, a SAF Room HOA RIR…)
//   input 2, IR 4      true stereo: IR channels L→L, L→R, R→L, R→R
export function convolutionRouting(nIn, nIr) {
  if (nIr === 1) return { mode: 'shared', nOut: nIn, label: nIn === 1 ? 'mono' : `same IR on all ${nIn} channels` };
  if (nIr === nIn) return { mode: 'perChannel', nOut: nIn, label: `${nIn} channels, one IR each` };
  if (nIn === 1) return { mode: 'matrix', nOut: nIr, label: `mono → ${nIr} channels` };
  if (nIn === 2 && nIr === 4) return { mode: 'trueStereo', nOut: 2, label: 'true stereo (LL LR RL RR)' };
  throw new Error(`Convolver: a ${nIr}-channel IR doesn't fit a ${nIn}-channel input — use a mono IR, one IR channel per input channel, a mono input, or a 4-channel true-stereo IR with a stereo input`);
}

function nextPow2(n) { let p = 1; while (p < n) p <<= 1; return p; }

// input / ir: Float32Array[] channels at the same rate. normalise: scale the
// IR so its loudest output channel has unit energy (white noise in keeps its
// level). Returns { channels, routing }.
export async function convolve({ input, ir, wet = 1, dry = 0, normalise = true } = {}) {
  const nIn = input.length, nIr = ir.length;
  if (!nIn || !nIr) throw new Error('Convolver: empty input or IR');
  const routing = convolutionRouting(nIn, nIr);
  const n = input[0].length, fl = ir[0].length;
  if (!n || !fl) throw new Error('Convolver: empty input or IR');
  const nOut = routing.nOut;
  // filters as SAF wants them: per channel (nOut x fl) or a matrix (nOut x nIn x fl)
  const perChannel = routing.mode !== 'matrix' && routing.mode !== 'trueStereo';
  const filters = new Float32Array((perChannel ? nOut : nOut * nIn) * fl);
  if (routing.mode === 'shared') for (let c = 0; c < nOut; c++) filters.set(ir[0], c * fl);
  else if (routing.mode === 'perChannel') for (let c = 0; c < nOut; c++) filters.set(ir[c], c * fl);
  else if (routing.mode === 'matrix') for (let o = 0; o < nOut; o++) filters.set(ir[o], o * fl);
  else for (let k = 0; k < 4; k++) { const i = k >> 1, o = k & 1; filters.set(ir[k], (o * nIn + i) * fl); }
  let gain = Number(wet);
  if (normalise) {
    let peak = 0;
    for (let o = 0; o < nOut; o++) {
      let e = 0;
      const span = perChannel ? 1 : nIn;
      for (let j = o * span * fl; j < (o + 1) * span * fl; j++) e += filters[j] * filters[j];
      peak = Math.max(peak, e);
    }
    if (peak > 0) gain /= Math.sqrt(peak);
  }
  const mod = await loadSafSpatialModule();
  const yLen = mod._safw_convolve_len(n, fl);
  // offline, so no latency to save: one partition (hop >= IR) is the fastest
  const hop = Math.min(65536, Math.max(1024, nextPow2(fl)));
  const ptrs = [];
  try {
    const flatIn = new Float32Array(nIn * n);
    for (let c = 0; c < nIn; c++) flatIn.set(input[c], c * n);
    const inPtr = mallocFloats(mod, flatIn); ptrs.push(inPtr);
    const hPtr = mallocFloats(mod, filters); ptrs.push(hPtr);
    const outPtr = mallocFloats(mod, nOut * yLen); ptrs.push(outPtr);
    const rc = mod._safw_convolve(inPtr, n, nIn, hPtr, fl, nOut, perChannel ? 1 : 0, hop, outPtr, yLen);
    if (rc < 0) throw new Error(`SAF convolution failed (${rc})`);
    const heap = new Float32Array(mod.HEAPF32.buffer, outPtr, nOut * yLen);
    const channels = Array.from({ length: nOut }, (_, c) => {
      const y = heap.slice(c * yLen, (c + 1) * yLen);
      if (gain !== 1) for (let i = 0; i < yLen; i++) y[i] *= gain;
      // dry: straight through where input and output channels correspond
      const d = Number(dry);
      if (d) { const src = nIn === nOut ? input[c] : nIn === 1 ? input[0] : null; if (src) for (let i = 0; i < n; i++) y[i] += d * src[i]; }
      return y;
    });
    return { channels, routing };
  } finally {
    for (const p of ptrs.reverse()) mod._free(p);
  }
}

// IR resampled to the input's rate if they differ. Returns { wav, routing, resampled }.
export async function renderConvolutionWav(inputWav, irWav, options = {}) {
  const decoded = decodeAudio(inputWav);
  const irDecoded = decodeAudio(conformRate(irWav, decoded.sampleRate));
  const resampled = decodeAudio(irWav).sampleRate !== decoded.sampleRate;
  const res = await convolve({ input: decoded.channelData, ir: irDecoded.channelData, ...options });
  return { wav: encodeWav({ sampleRate: decoded.sampleRate, channelData: res.channels }), routing: res.routing, resampled };
}

export const VBAP_DIMENSIONS = {
  auto: VBAP_DIM_AUTO,
  horizontal2d: VBAP_DIM_2D,
  triplet3d: VBAP_DIM_3D,
};

export const HOA_NORMS = {
  n3d: HOA_NORM_N3D,
  sn3d: HOA_NORM_SN3D,
};

export const SAF_DEFAULT_HRIR_URL = DEFAULT_HRIR_URL;
