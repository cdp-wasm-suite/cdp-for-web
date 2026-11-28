> **⚠ WORK IN PROGRESS** — this documentation is a work in progress

<!-- Overlay of cdp-wasm's docs/guide/spectral-pvoc.md. The library page explains
     the automatic anal → synth wrapping and the JavaScript API for the analysis
     settings; in the app the spectral domain is explicit (PVOC Analyse /
     Resynthesise nodes and spectral cables) and the settings live in the Options
     menu. Keep the opening section and the settings table in step with upstream. -->
# PVOC/Spectral

Many CDP programs — `blur`, `morph`, `stretch spectrum`, `formants`, `focus`,
`hilite`, `glisten`, the spectral side of `repitch`/`pitch` — do **not** work on a
waveform. They work on a **phase-vocoder analysis** of the sound: a stream of
short overlapping windows, each holding the amplitude and frequency of every
spectral channel. This is what lets these effects reach inside the sound and
manipulate its evolving spectrum directly.

In native CDP you produce that analysis yourself:

```
pvoc anal 1 in.wav in.ana      # waveform  -> analysis file (.ana)
blur blur in.ana out.ana 10    # process the spectrum
pvoc synth out.ana out.wav     # analysis  -> waveform
```

## In the patcher

The same three steps are three nodes. **PVOC ▸ PVOC Analyse** turns an audio
cable into a spectral one, spectral processes chain on spectral cables, and
**PVOC ▸ PVOC Resynthesise** turns the result back into audio:

```
Source → PVOC Analyse → Blur → Spectral stretch → PVOC Resynthesise → Output
```

Nothing is resynthesised between spectral processes, so a long spectral chain is
analysed once and resynthesised once, as it would be at the command line.

- **Spectral data is mono.** A phase-vocoder analysis is single-channel, so PVOC
  Analyse mixes a stereo source to mono. To keep stereo, split the channels and
  run a spectral chain on each.
- **Two-input spectral processes** (`morph`, `combine`, `formants vocode`) take
  two spectral cables — analyse each sound with its own PVOC Analyse node.
- A few processes that need an analysis only on the way to something else (the
  `pitch`/`repitch` pitch tools, `psow`, `tweet`) take audio in and give audio
  out, and analyse internally.

## Analysis settings: points and overlap

The first decision in any spectral work is how the sound is analysed, because it
fixes the trade between frequency and time resolution for everything downstream.
`pvoc anal` has two controls, and **Options ▸ Spectral analysis** sets both:

| Setting | `pvoc anal` flag | Values | Default | Effect |
|---|---|---|---|---|
| Analysis points | `-c` | 64 – 8192, powers of two | 1024 | The spectrum has `points / 2 + 1` channels, each `sample rate / points` Hz wide. More points resolve frequency more finely and time more coarsely. |
| Window overlap | `-o` | 1 – 4 | 3 | The analysis window is 4, 2, 1 or ½ × `points` samples long (for 1–4), and windows are an eighth of a window apart. Higher values give shorter windows, more of them. |

At 48 kHz the default is 513 channels 47 Hz wide, with a window every 128 samples
(2.7 ms). Low, dense or slowly evolving material often wants more points (4096:
12 Hz channels); percussive material wants fewer, or a higher overlap. 8192 is
the most a CDP `.ana` file can hold.

**It is one setting for the whole patch.** Every analysis uses it — each PVOC
Analyse node (which shows the current values), the `$ANA` and `$ANA2` files of a
Raw process node, and the internal analysis of the audio-in/audio-out pitch
tools — so the two inputs of a morph or vocode always match. Changing it marks
every result stale; render again to hear the difference (or leave **Auto
Render** on).

The setting is **saved with the patch** — in `.cdp` files and share links — and
is part of the undo history. A patch that doesn't carry one (every patch made
before the setting existed) loads at the defaults and sounds as it always did; a
new patch starts at the defaults.

Resynthesis needs no setting: PVOC Resynthesise reads the analysis size from the
spectral data it is given.

**Extremes.** Ranges counted in analysis windows or channels are not yet
adjusted in the sliders, so at an unusual setting a value near the end of such a
range (blur's window count on a very short sound, `specfold`'s channel group at
64 points) can be refused by CDP — the log shows its message. Very small
analyses are valid for `pvoc` but too coarse for some programs: `specfnu`,
`specross` and `suppress` need enough channels to find formants or a pitch.

See also: [Breakpoint envelopes](breakpoints.md) · [Mono effects & channels](mono-and-channels.md).
