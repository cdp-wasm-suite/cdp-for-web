> **⚠ WORK IN PROGRESS** — this documentation is a work in progress
# Spatial audio (SAF)

The **Spatial Audio Framework** section of the Process menu places sounds in
space: panning to headphones or loudspeakers, ambisonic (HOA) encoding,
rotation and decoding, a shoebox room simulator and a convolver. These nodes
are built on [SAF](https://github.com/leomccormack/Spatial_Audio_Framework),
Leo McCormack's C library for spatial audio, compiled to WebAssembly.

SAF is not loaded at startup — only when a SAF node first renders. To hide the
nodes, untick **Options ▸ SAF spatial audio**.

## Directions and channels

**Directions** are in degrees. **Azimuth** 0° is straight ahead and grows
**to the left** (counter-clockwise seen from above, the ambisonic convention):
90° is hard left, −90° hard right, ±180° behind. **Elevation** is 0° at ear
height, +90° straight up, −90° straight down.

**Ambisonics (HOA)** carries a whole sound field in a set of channels rather
than one channel per speaker. The **order** sets the spatial resolution and the
channel count, (order + 1)²: order 1 is 4 channels (first-order B-format),
order 3 is 16, order 7 is 64. Channels are in **ACN** order. **Normalisation**
is **SN3D** by default — together ACN/SN3D is the AmbiX format most ambisonic
tools read; **N3D** is offered where a tool expects it. Nodes that read HOA
infer the order from the channel count when their **Order** box is left blank
(auto), so they only need the normalisation to match.

A typical chain encodes or simulates into HOA, optionally rotates it, then
decodes it once at the end — to headphones with **SAF HOA Binaural**, or to
speakers with **SAF HOA Decode**.

**Loudspeaker layouts** are azimuth/elevation pairs, one per speaker, and the
**output channels follow the order you list them in**. The presets list left
before right, so a stereo result is a normal left/right file:

| Preset | Speakers (channel order) |
|---|---|
| Stereo | 30° L, −30° R |
| Quad | 45° FL, −45° FR, 135° RL, −135° RR |
| Octagon | 22.5° and −22.5°, 67.5° and −67.5°, 112.5° and −112.5°, 157.5° and −157.5° (left/right pairs, front to back) |
| Custom | whatever you type, e.g. `30 0, -30 0, 0 0, 110 0, -110 0` |

Editing the text switches the layout to Custom.

**Moving sources.** Angles and positions have a **∿** envelope like any
automatable parameter, and a breakpoint socket ○ you can cable a
[Breakpoint](guide/breakpoints.md) window into; see
[Breakpoint envelopes](guide/breakpoints.md). Normalised (0–1) breakpoints are
scaled to the parameter's range, so a 0 → 1 ramp on Azimuth sweeps −180° to
180°.

## SAF Binaural Panner

Pans a mono sound around the listener's head for **headphones**: the first
input channel in, a stereo binaural file out.

| Control | What it does |
|---|---|
| HRIR URL | The head-related impulse responses (`.safhrir`) used to place the sound. The default is SAF's built-in KEMAR set, downloaded the first time the node renders. |
| Azimuth, Elevation | Where the sound is. Automate them to move it. |
| Update ms | How often a moving source's position is refreshed. Smaller is smoother and slower to render. |

The output is a little longer than the input — the length of the HRIRs.

## SAF VBAP Panner

Pans a mono sound across a **loudspeaker layout** with vector-base amplitude
panning: the sound is shared between the two (or three) speakers nearest its
direction, with constant power.

| Control | What it does |
|---|---|
| Layout | The speakers — see [Directions and channels](#directions-and-channels). One output channel per speaker. |
| Dimension | **Auto** picks from the layout; **2D** pans between pairs in the horizontal plane; **3D** between triplets, for layouts with height. |
| Azimuth, Elevation | Where the sound is. |
| Update ms | How often a moving source's gains are refreshed. |

## SAF HOA Encode

Encodes a mono sound arriving from one direction into **ambisonics**.

| Control | What it does |
|---|---|
| Order | 0–10; the output has (order + 1)² channels. |
| Norm | ACN/SN3D (AmbiX) or ACN/N3D. |
| Azimuth, Elevation | The direction of the sound. Automate them to move it. |

## SAF HOA Rotate

Rotates a whole ambisonic sound field — every source in it at once — and writes
the same number of channels it reads. Useful for turning a scene, or
counter-rotating it to follow a listener's head.

| Control | What it does |
|---|---|
| Order | Blank to infer from the input's channel count. |
| Rotation | The order the three rotations are applied in: Yaw/Pitch/Roll or Roll/Pitch/Yaw. |
| Yaw | Turns the field left/right, around the vertical axis. |
| Pitch | Tilts it forward/back. |
| Roll | Tilts it side to side. |

Rotation works for either normalisation, so there is no Norm setting.

## SAF HOA Binaural

Decodes an ambisonic sound field to **headphones** — the usual last step of an
HOA chain.

| Control | What it does |
|---|---|
| Order | Blank to infer from the input's channel count. |
| Norm | Must match how the input was encoded (SN3D unless you chose N3D). |
| HRIR URL | As for the Binaural Panner. |

## SAF HOA Decode

Decodes an ambisonic sound field to a **loudspeaker layout**, one output
channel per speaker, with a sampling (SAD) decoder.

| Control | What it does |
|---|---|
| Layout | The speakers — see [Directions and channels](#directions-and-channels). |
| Order | Blank to infer from the input's channel count. |
| Norm | Must match the input. |

For a regular layout use at least as many speakers as HOA channels for the
order, e.g. 4+ for first order; with fewer, lower the order upstream.

## SAF Room

Puts a mono sound in a **shoebox room** and records it with an ambisonic
microphone at the listener: the direct sound plus its reflections off the six
walls, computed with SAF's image-source model. Each surface absorbs per octave
band (125 Hz – 8 kHz), so a room's character comes from its material. The output
is ambisonic — follow it with **SAF HOA Binaural** or **SAF HOA Decode** (or
**SAF HOA Rotate** first).

| Control | What it does |
|---|---|
| Room (m) | Length (back to front), width (right to left) and height. |
| Surfaces | The material on all six surfaces, from bare concrete (very live) to a treated studio (very dry). |
| Reverb (s) | How much of the room's response is modelled — see below. |
| Listener | Where the microphone is, each 0–1 across the room. |
| HOA order, Norm | The ambisonic format of the output. |
| Source X, Y, Z | Where the sound is, each 0–1 across the room. Automate them to move it. |

**Positions** run from 0 to 1 across the room, so they stay inside it when you
resize it. The listener faces the front wall:

| | 0 | 1 |
|---|---|---|
| X | back wall | front wall |
| Y | right wall | left wall |
| Z | floor | ceiling |

A source is kept at least 25 cm from the listener. **Level** is physical: 1 at
1 m, falling with distance, plus the room — a live room can peak well above 1.

**A moving source.** When Source X, Y or Z has an envelope or a cable, the first
80 ms of reflections — where you hear the movement — are re-computed along the
path, and the later, diffuse tail comes from the source's average position.

**Reverb length.** Each reflection is an "image source", and their number grows
with the cube of the reverb time, so the length is capped by memory: more in a
big room, less in a small one and at high HOA orders. When the cap applies the
log says so, e.g. *reverb tail shortened to 0.29 s*. The last quarter of the
modelled response fades out rather than stopping dead. For a long tail in a
small room, render the room once from an impulse and use it with the
[SAF Convolver](#saf-convolver) at a lower order.

## SAF Convolver

**Convolves** the input with an impulse response cabled into its second
(**IR**) input — convolution reverb, speaker cabinets, rooms, or any sound used
as a filter. The IR can be a Source holding an IR file or any rendered sound; a
**SAF Room** output is a ready-made ambisonic room response.

Channels are matched automatically:

| Input | IR | Result |
|---|---|---|
| any | mono | the same IR on every channel |
| N channels | N channels | channel by channel |
| mono | N channels | mono in → N channels out (stereo reverb, ambisonic room) |
| stereo | 4 channels | true stereo: IR channels L→L, L→R, R→L, R→R |

Any other combination is an error that says what fits. An IR at another sample
rate is resampled to the input's.

| Control | What it does |
|---|---|
| Wet | Level of the convolved sound. |
| Dry | Adds the input back, where input and output channels line up. |
| IR level | **Normalised** scales the IR so white noise keeps its level (the loudest output channel has unit energy); **As recorded** uses it as is. |

The output is as long as the input plus the IR.

**Room once, many sounds.** Cable an impulse generator into a SAF Room and
that room into the Convolver's IR input: every sound you convolve with it is
placed in the same room, much faster than running the room on each sound.
