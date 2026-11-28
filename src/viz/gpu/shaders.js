// GLSL ES 3.00 sources for the GPU waveform / spectrogram renderer.
//
// Both fragment shaders are ports of the CPU renderers they replace —
// `drawWaveform` in waveform-worker.js and `renderSpectrogramLane` in
// spectrogram.js — and must stay that way: the fallback path still runs the JS
// versions, and a diff between the two outputs is the regression test.
//
// Two conventions to keep straight:
//
//  * gl_FragCoord.y counts UP from the bottom of the drawing buffer, while every
//    y in the CPU code counts DOWN from the top. Each shader starts by flipping
//    it into `py`, the CPU code's coordinate. Get that wrong by one and the
//    ordered-dither pattern shifts a row — subtle, and visible side by side.
//  * The waveform draws under a dpr transform in the CPU path, so its geometry is
//    CSS pixels scaled by `uDpr`; the spectrogram works in raw device pixels,
//    because its 1-bit dither has to land on exact device pixels.
//
// Neither shader derives the frequency axis or the viewport mapping itself. Those
// come in as small lookup tables built by the same JS the CPU path uses (see
// rowBinTable in spectrogram.js), which keeps the two renderers from drifting and
// keeps driver pow/log approximations out of the picture.

// A fullscreen triangle straight from gl_VertexID — no attribute buffers, and no
// vertex array state beyond an empty VAO.
export const VERT = `#version 300 es
void main() {
  vec2 p = vec2(float((gl_VertexID << 1) & 2), float(gl_VertexID & 2));
  gl_Position = vec4(p * 2.0 - 1.0, 0.0, 1.0);
}
`;

// ---- waveform ---------------------------------------------------------------
// uPeaks is an RG32F texture, one texel per CSS column per channel: r = the
// column's minimum sample, g = its maximum, filled by the same
// peaksForViewport()/sincReconstruct() the CPU renderer uses.
//
// CSS columns, not device columns, on purpose. Sampling per device pixel would be
// nearly free here and would resolve more detail — but it also makes the waveform
// visibly lighter through the middle zoom range (each bar spans half as many
// samples, so it is shorter), and this is a performance change, not a restyling
// of a deliberately 1-bit UI. So the column grid stays exactly as it was and the
// shader simply rasterises it at device resolution.
export const WAVE_FRAG = `#version 300 es
precision highp float;
precision highp sampler2D;

uniform vec2  uSize;      // drawing buffer, device pixels
uniform float uDpr;
uniform int   uCols;      // peak columns (CSS pixels across)
uniform int   uNumCh;
uniform vec3  uInk;
uniform vec3  uPaper;
uniform sampler2D uPeaks;

out vec4 outColor;

void main() {
  float fy = uSize.y - 1.0 - floor(gl_FragCoord.y);   // top-down device row
  float cssH = uSize.y / uDpr;
  float laneH = cssH / float(uNumCh);
  int c = clamp(int(floor(((fy + 0.5) / uDpr) / laneH)), 0, uNumCh - 1);

  float top = float(c) * laneH;
  float mid = top + laneH * 0.5;

  int col = clamp(int(gl_FragCoord.x / uDpr), 0, uCols - 1);
  vec2 mm = texelFetch(uPeaks, ivec2(col, c), 0).rg;
  // ampToY(), viewport.js: 92% of the lane half-height, so peaks clear the border.
  float a = (mid - mm.g * (laneH * 0.5) * 0.92) * uDpr;
  float b = (mid - mm.r * (laneH * 0.5) * 0.92) * uDpr;
  if (b - a < uDpr) b = a + uDpr;                     // always at least 1 CSS px tall

  float shade = -1.0;                                 // < 0 means paper
  if (fy + 0.5 >= a && fy + 0.5 <= b) shade = 1.0;

  // Zero line (solid) and, above lanes 1+, the lane separator at 30% — both are
  // 1 CSS px tall fillRects in the CPU path, hence the uDpr-tall bands here.
  float zero = floor(mid + 0.5) * uDpr;
  if (fy >= zero && fy < zero + uDpr) shade = 1.0;
  if (c > 0) {
    float sep = floor(top + 0.5) * uDpr;
    if (fy >= sep && fy < sep + uDpr) shade = max(shade, 0.3);
  }

  outColor = vec4(shade < 0.0 ? uPaper : mix(uPaper, uInk, shade), 1.0);
}
`;

// ---- spectrogram ------------------------------------------------------------
// Drawn one lane at a time, scissored to that lane's device rows, so the shader
// needs no lane search and the row table can be indexed directly.
//
// uMags is an R16F 2D-array texture of STFT magnitudes normalised into [0,1] over
// uQuantSpan dB below the peak. An array rather than a plain 2D texture because
// nFrames routinely exceeds MAX_TEXTURE_SIZE — a long file at 87.5% overlap runs
// to hundreds of thousands of frames — so frame f lives at row `f & (uChunk-1)`
// of layer `f >> uChunkShift`.
//
// uRowBins is an RG32I table, one texel per lane row per channel, holding the
// (lo, hi) bin span that row averages: rowBinTable() from spectrogram.js,
// uploaded verbatim.
export const SPEC_FRAG = `#version 300 es
precision highp float;
precision highp int;
precision highp sampler2DArray;
precision highp isampler2D;

uniform vec2  uSize;         // drawing buffer, device pixels
uniform int   uTop;          // this lane's first device row (top-down)
uniform int   uLane;         // this lane's channel index, for the row table
uniform vec3  uInk;
uniform vec3  uPaper;
uniform sampler2DArray uMags;
uniform isampler2D     uRowBins;
uniform int   uNFrames;
uniform int   uChunk;        // frames per array layer (a power of two)
uniform int   uChunkShift;   // log2(uChunk)
uniform float uVpStartF;     // viewport start, in STFT frames
uniform float uVpSpanF;      // viewport span, in STFT frames
uniform float uQuantFloor;   // dB at texel value 0
uniform float uQuantSpan;    // dB across the texels' 0..1 range
uniform float uMaxDb;
uniform float uDynRange;
uniform float uBayer[64];

out vec4 outColor;

float magAt(int frame, int bin) {
  int layer = frame >> uChunkShift;
  return texelFetch(uMags, ivec3(bin, frame - (layer << uChunkShift), layer), 0).r;
}

void main() {
  int px = int(gl_FragCoord.x);
  int py = int(uSize.y) - 1 - int(gl_FragCoord.y);
  int r = py - uTop;

  int frame = clamp(int(floor(uVpStartF + (float(px) / uSize.x) * uVpSpanF)), 0, uNFrames - 1);
  ivec2 bb = texelFetch(uRowBins, ivec2(r, uLane), 0).rg;   // already clamped and capped to 8

  int span = bb.y - bb.x + 1;
  float s = 0.0;
  for (int k = 0; k < 9; k++) {          // the cap guarantees at most 9 bins
    if (k >= span) break;
    s += magAt(frame, bb.x + k);
  }
  // The stored value is affine in dB, so averaging it is averaging dB. Exact.
  float db = uQuantFloor + (s / float(span)) * uQuantSpan;

  float m = min((db - (uMaxDb - uDynRange)) / uDynRange, 1.0);
  outColor = vec4(m > uBayer[(py & 7) * 8 + (px & 7)] ? uInk : uPaper, 1.0);
}
`;
