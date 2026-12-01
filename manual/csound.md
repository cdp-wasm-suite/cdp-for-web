> **⚠ WORK IN PROGRESS** — this documentation is a work in progress
# Csound nodes

[**Csound**](https://csound.com) is one of the oldest and deepest languages for
sound — an *orchestra* of instruments built from ~1,500 opcodes, played by a
*score*. A Csound node runs Csound 7 in the browser and renders your code to a
sound file inside the patch, with the same cables, breakpoints and rendering as
the CDP and Faust nodes.

Because a Csound score is a program, this is the place to **script whole
sounds**: an instrument can loop, `schedule` hundreds of events, draw on
`random`, and compose a gesture, cloud or sequence that is rendered straight to
a file — then carried on through CDP.

There are two to choose from (in **Generate** and **Process**) — really the same
device seeded with different starter code:

- **Csound generator** — starts from a synth or scripted-score preset.
- **Csound effect** — starts from a processing preset.

You can also **drop a `.csd` (or `.orc`) file onto the desktop**; it becomes a
Csound device seeded with that code.

## Writing and running

1. **Pick a preset** to seed the editor, then edit freely — a full `.csd`, or
   just an orchestra (it is then played as `i1 0 $DUR`).
2. Press **Compile** (or **⌘/Ctrl + Enter** in the code editor, which also
   plays the result). Errors are shown with their line marked.
3. **Render** — a generator renders **Duration** seconds; an effect processes
   whatever sound is cabled into it, for that sound's length.

The engine (about 29 MB) loads the first time a Csound node is used, and all
compiling and rendering happens in the background.

## Conventions

The node takes care of rate, file format and I/O, so a `.csd` written for the
command line mostly just works. What the device adds:

| In your code | What it means |
| --- | --- |
| `$DUR` | The render length in seconds — in the orchestra and the score (`i1 0 $DUR`). |
| `nchnls = 2` | The number of output channels. |
| `in`, `ins`, `inch` … | Read the first input cable — using one makes the node an **effect**. |
| `"in2.wav"`, `"in3.wav"` … | Further input cables, read by name: `aB[] diskin2 "in2.wav"` (an array output takes any channel count). Each one referenced adds an input. |
| `chn_k "name", 1, 2, default, min, max ; Label` | An automatable parameter (see below). |
| `; @group Name` | Starts a section: the `chn_k` parameters after it are shown under a collapsible header in the node. |
| `;@note start dur key vel` | A note played into the orchestra as MIDI — for instruments written for a keyboard (`cpsmidi`, `ampmidi`, `madsr` …). One comment line per note; times in seconds. |

The session sample rate replaces the orchestra's `sr`, and output/input/format
flags in `<CsOptions>` (`-o`, `-i`, `-W`, `-r` …) are ignored; other options
there, such as `--ksmps=64`, still apply.

A **mono effect** (`nchnls = 1`, `nchnls_i = 1`) fed a stereo file processes
each channel independently, like the CDP and Faust effects. With `nchnls_i = 2`
a mono input feeds both channels.

## Parameters and envelopes

Every input control channel declared with `chn_k` becomes a node parameter with
a slider **and** a breakpoint input ○:

```csound
chn_k "cutoff", 1, 2, 1200, 40, 18000   ; Cutoff (Hz)
;      name    in  lin default min  max    label

instr 1
  kcut chnget "cutoff"
  ...
```

With more than a dozen parameters the node shows them in sections (from
`; @group` lines) and opens only the first few — click a header to show or
hide its controls; the choice is saved with the patch. A section opens by
itself when one of its parameters is cabled. (Faust devices do the same with
`hgroup`/`vgroup`/`tgroup`.)

The arguments after the name are Csound's own: mode `1` (input), type `2`
(linear; `1` makes an integer slider), then default, minimum and maximum. The
comment becomes the parameter's label. Envelopes update the channel **every
k-cycle**, so read it at k-rate (`chnget` into a `k` variable) to follow one;
an `i`-rate read takes the value at the note's start.

## Presets

**Generators:** Decaying sine · FM bell · Plucked string · Filtered noise ·
Grain cloud (scheduled) · Arpeggio (scripted score).

**Effects:** Ring modulator · Resonant low-pass · Echo · Reverb (reverbsc) ·
Distortion · Spectral blur + shift · Ring mod (external carrier) · Crossfade A/B.

### Example libraries

Below the built-ins, the **Presets ▾** menu has two libraries of ported
examples, by category — about 170 in all:

- **CsoundQt examples** — Iain McCurdy's collection (as adapted for CsoundQt),
  Joachim Heintz's live pieces and haikus, Stockhausen's *Studie II* and more.
  LGPL-2.1.
- **Cabbage examples (Iain McCurdy)** — filters, delays, reverbs, spectral
  processors, physical models, synths and procedural sounds.
  **CC BY-NC-SA 4.0: non-commercial use only.**

Each was adapted to run in the device: its on-screen controls became `chn_k`
parameters, keyboard instruments got a short `;@note` phrase, and its header
names the author, the original file, the licence and what was changed. Some
originals offer a *test file* input or live input switches — in cdp-web the
cabled sound is the live input. A few examples couldn't be ported (they need
mouse interaction, data files, or a sound file chosen in their own GUI).

The two scripted generators show the idea: *Grain cloud* is an instrument that
fires grain events with `schedulek` at a rate you can automate; *Arpeggio*
writes its whole note list at the start with a `while` loop. For the language,
see the [Csound manual](https://csound.com/docs/manual/index.html).

Csound is used through [csound-wasm](https://github.com/gogins/csound-wasm)
by Michael Gogins et al. — both LGPL-2.1+.
