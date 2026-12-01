<CsoundSynthesizer>
<CsOptions>
</CsOptions>
<CsInstruments>
; Just Intonation — CsoundQt examples: Miscellaneous/Just_Intonation.csd
; Author: unknown. Licence: GPL-3.0 or LGPL-2.1 (CsoundQt examples), used here under LGPL-2.1-or-later.
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

sr = 44100
ksmps = 128
nchnls = 2
0dbfs = 1

instr 1  ; Equal temperament
; p4 in pitch class
xtratim 0.3
aenv linenr 0.4, 0.01, 0.3, 0.01
aout oscili aenv, cpspch(p4), 1
outch 1, aout*p5
outch 2, aout*(1-p5)
endin

instr 2  ; Just intonation
; p4 in interval fraction
xtratim 0.3
aenv linenr 0.4, 0.01, 0.3, 0.01
aout oscili aenv, p4 * cpspch(8.00), 1
outch 1, aout*p5
outch 2, aout*(1-p5)
endin


</CsInstruments>
<CsScore>
f 1 0 1024 10 1
; Equal tempered
i 1 0 3 8.00 0
i . 0 . 9.00 1
i . + . 8.00 0
i . ^+0 . 8.07 1
i . + . 8.00 0
i . ^+0 . 8.04 1
i . + . 8.00 0
i . ^+0 . 8.10 1
i . + . 8.00 0
i . ^+0 . 8.04 1
i . ^+0 . 8.07 0
i . ^+0 . 8.10 1
i . + . 8.00 1
i . ^+0 . 8.04 1
i . ^+0 . 8.07 0
i . ^+0 . 8.10 0
s
; Now with just intonation

i 2 0 3 [1/1] 0
i . 0 . [2/1] 1
i . + . [1/1] 0
i . ^+0 . [3/2] 1
i . + . [1/1] 0
i . ^+0 . [5/4] 1
i . + . [1/1] 0
i . ^+0 . [7/4] 1
i . + . [1/1] 0
i . ^+0 . [5/4] 1
i . ^+0 . [3/2] 0
i . ^+0 . [7/4] 1
i . + . [1/1] 1
i . ^+0 . [5/4] 1
i . ^+0 . [3/2] 0
i . ^+0 . [7/4] 0
e
</CsScore>
</CsoundSynthesizer>
