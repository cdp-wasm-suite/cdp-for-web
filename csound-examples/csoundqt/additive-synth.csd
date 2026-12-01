<CsoundSynthesizer>
<CsOptions>
--midi-key-cps=4 --midi-velocity=5
</CsOptions>
<CsInstruments>
; Additive Synth — CsoundQt examples: Synths/Additive_Synth.csd
; Author: unknown. Licence: GPL-3.0 or LGPL-2.1 (CsoundQt examples), used here under LGPL-2.1-or-later.
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

sr = 44100
ksmps = 128
nchnls = 2
0dbfs = 1

maxalloc 1,1  ; Monophonic synth
massign 0, 1

;cdp-web: chn_k "amp1", 3   ; (declared with a range below)
;cdp-web: chn_k "amp10", 3   ; (declared with a range below)
;cdp-web: chn_k "amp11", 3   ; (declared with a range below)
;cdp-web: chn_k "amp12", 3   ; (declared with a range below)
;cdp-web: chn_k "amp2", 3   ; (declared with a range below)
;cdp-web: chn_k "amp3", 3   ; (declared with a range below)
;cdp-web: chn_k "amp4", 3   ; (declared with a range below)
;cdp-web: chn_k "amp5", 3   ; (declared with a range below)
;cdp-web: chn_k "amp6", 3   ; (declared with a range below)
;cdp-web: chn_k "amp7", 3   ; (declared with a range below)
;cdp-web: chn_k "amp8", 3   ; (declared with a range below)
;cdp-web: chn_k "amp9", 3   ; (declared with a range below)
;cdp-web: chn_k "fac1", 3   ; (declared with a range below)
;cdp-web: chn_k "fac10", 3   ; (declared with a range below)
;cdp-web: chn_k "fac11", 3   ; (declared with a range below)
;cdp-web: chn_k "fac12", 3   ; (declared with a range below)
;cdp-web: chn_k "fac2", 3   ; (declared with a range below)
;cdp-web: chn_k "fac3", 3   ; (declared with a range below)
;cdp-web: chn_k "fac4", 3   ; (declared with a range below)
;cdp-web: chn_k "fac5", 3   ; (declared with a range below)
;cdp-web: chn_k "fac6", 3   ; (declared with a range below)
;cdp-web: chn_k "fac7", 3   ; (declared with a range below)
;cdp-web: chn_k "fac8", 3   ; (declared with a range below)
;cdp-web: chn_k "fac9", 3   ; (declared with a range below)
;cdp-web: chn_k "freq", 3   ; (declared with a range below)
chn_k "freq1", 2
chn_k "freq10", 2
chn_k "freq11", 2
chn_k "freq12", 2
chn_k "freq2", 2
chn_k "freq3", 2
chn_k "freq4", 2
chn_k "freq5", 2
chn_k "freq6", 2
chn_k "freq7", 2
chn_k "freq8", 2
chn_k "freq9", 2
;cdp-web: chn_k "level", 1   ; (declared with a range below)
;cdp-web: chn_k "rel", 1   ; (declared with a range below)
;cdp-web: chn_k "reset", 1   ; (declared with a range below)

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "freq", 1, 2, 440, 100, 1500   ; Base Freq
chn_k "level", 1, 2, 0.09, 0, 0.5   ; Level
chn_k "reset", 1, 1, 0, 0, 1   ; Reset Phase
chn_k "rel", 1, 1, 0, 0, 4   ; Level: 0 all harmonics · 1 even harmonics · 2 inharmonic1 · 3 inhar…
; @group amp 1–12
chn_k "amp1", 1, 2, 1, 0, 1   ; 1
chn_k "amp2", 1, 2, 0.5, 0, 1   ; 2
chn_k "amp3", 1, 2, 0.333333, 0, 1   ; 3
chn_k "amp4", 1, 2, 0.25, 0, 1   ; 4
chn_k "amp5", 1, 2, 0.2, 0, 1   ; 5
chn_k "amp6", 1, 2, 0.166667, 0, 1   ; 5
chn_k "amp7", 1, 2, 0.142857, 0, 1   ; 6
chn_k "amp8", 1, 2, 0.125, 0, 1   ; 8
chn_k "amp9", 1, 2, 0.111111, 0, 1   ; 10
chn_k "amp10", 1, 2, 0.1, 0, 1   ; 11
chn_k "amp11", 1, 2, 0.090909, 0, 1   ; 12
chn_k "amp12", 1, 2, 0.083333, 0, 1   ; 12
; @group fac 1–12
chn_k "fac1", 1, 2, 1, 0, 4   ; fac1
chn_k "fac2", 1, 2, 2, 0, 8   ; fac2
chn_k "fac3", 1, 2, 3, 0, 12   ; fac3
chn_k "fac4", 1, 2, 4, 0, 16   ; fac4
chn_k "fac5", 1, 2, 5, 0, 20   ; fac5
chn_k "fac6", 1, 2, 6, 0, 24   ; fac6
chn_k "fac7", 1, 2, 7, 0, 28   ; fac7
chn_k "fac8", 1, 2, 8, 0, 32   ; fac8
chn_k "fac9", 1, 2, 9, 0, 36   ; fac9
chn_k "fac10", 1, 2, 10, 0, 40   ; fac10
chn_k "fac11", 1, 2, 11, 0, 44   ; fac11
chn_k "fac12", 1, 2, 12, 0, 48   ; fac12

instr 1 ; Additive Synth

kgoto skipinit
if p4 != 0 then
	chnset  p4, "freq"
endif
skipinit:

kreset chnget "reset"
kresettrig changed kreset

if kresettrig == 1 then
	if kreset == 1 then
		reinit skipinit
	endif
endif

kamp1  chnget  "amp1"
kamp2  chnget  "amp2"
kamp3  chnget  "amp3"
kamp4  chnget  "amp4"
kamp5  chnget  "amp5"
kamp6  chnget  "amp6"
kamp7  chnget  "amp7"
kamp8  chnget  "amp8"
kamp9  chnget  "amp9"
kamp10  chnget  "amp10"
kamp11  chnget  "amp11"
kamp12  chnget  "amp12"

kfactor1  chnget  "fac1"
kfactor2  chnget  "fac2"
kfactor3  chnget  "fac3"
kfactor4  chnget  "fac4"
kfactor5  chnget  "fac5"
kfactor6  chnget  "fac6"
kfactor7  chnget  "fac7"
kfactor8  chnget  "fac8"
kfactor9  chnget  "fac9"
kfactor10  chnget  "fac10"
kfactor11  chnget  "fac11"
kfactor12  chnget  "fac12"

kfreq chnget "freq"
kfreq portk kfreq, 0.02, i(kfreq) ; Smooth frequency values

kfreq1 = kfreq * kfactor1
kfreq2 = kfreq * kfactor2
kfreq3 = kfreq * kfactor3
kfreq4 = kfreq * kfactor4
kfreq5 = kfreq * kfactor5
kfreq6 = kfreq * kfactor6
kfreq7 = kfreq * kfactor7
kfreq8 = kfreq * kfactor8
kfreq9 = kfreq * kfactor9
kfreq10 = kfreq * kfactor10
kfreq11 = kfreq * kfactor11
kfreq12 = kfreq * kfactor12

aosc1 poscil3 kamp1, kfreq1, 1, 0
aosc2 poscil3 kamp2, kfreq2, 1, 0
aosc3 poscil3 kamp3, kfreq3, 1, 0
aosc4 poscil3 kamp4, kfreq4, 1, 0
aosc5 poscil3 kamp5, kfreq5, 1, 0
aosc6 poscil3 kamp6, kfreq6, 1, 0
aosc7 poscil3 kamp7, kfreq7, 1, 0
aosc8 poscil3 kamp8, kfreq8, 1, 0
aosc9 poscil3 kamp9, kfreq9, 1, 0
aosc10 poscil3 kamp10, kfreq10, 1, 0
aosc11 poscil3 kamp11, kfreq11, 1, 0
aosc12 poscil3 kamp12, kfreq12, 1, 0

chnset  kfreq1, "freq1"
chnset  kfreq2, "freq2"
chnset  kfreq3, "freq3"
chnset  kfreq4, "freq4"
chnset  kfreq5, "freq5"
chnset  kfreq6, "freq6"
chnset  kfreq7, "freq7"
chnset  kfreq8, "freq8"
chnset  kfreq9, "freq9"
chnset  kfreq10, "freq10"
chnset  kfreq11, "freq11"
chnset  kfreq12, "freq12"

asig = aosc1 + aosc2 + aosc3 + aosc4 + aosc5 + aosc6 + aosc7 + aosc8 + aosc9 + aosc10 + aosc11 + aosc12

klevel chnget "level"
outch 1, asig*klevel
outch 2, asig*klevel
endin

instr 99 ; Always on
krel init -1
krel chnget "rel"
kfreq chnget "freq"

ktrig changed krel

if ktrig == 1 then
	if krel == 0 then
		chnset  k(1), "fac1"
		chnset  k(2), "fac2"
		chnset  k(3), "fac3"
		chnset  k(4), "fac4"
		chnset  k(5), "fac5"
		chnset  k(6), "fac6"
		chnset  k(7), "fac7"
		chnset  k(8), "fac8"
		chnset  k(9), "fac9"
		chnset  k(10), "fac10"
		chnset  k(11), "fac11"
		chnset  k(12), "fac12"
	elseif krel == 1 then
		chnset  k(1), "fac1"
		chnset  k(3), "fac2"
		chnset  k(5), "fac3"
		chnset  k(7), "fac4"
		chnset  k(9), "fac5"
		chnset  k(11), "fac6"
		chnset  k(13), "fac7"
		chnset  k(15), "fac8"
		chnset  k(17), "fac9"
		chnset  k(19), "fac10"
		chnset  k(21), "fac11"
		chnset  k(23), "fac12"
	elseif krel == 2 then
		chnset  k(1), "fac1"
		chnset  k(1.22), "fac2"
		chnset  k(1.3), "fac3"
		chnset  k(1.35), "fac4"
		chnset  k(1.45), "fac5"
		chnset  k(1.64), "fac6"
		chnset  k(1.7), "fac7"
		chnset  k(1.78), "fac8"
		chnset  k(1.79), "fac9"
		chnset  k(1.81), "fac10"
		chnset  k(1.91), "fac11"
		chnset  k(1.98), "fac12"
	elseif krel == 3 then
		chnset  k(1), "fac1"
		chnset  k(2.22), "fac2"
		chnset  k(3.3), "fac3"
		chnset  k(4.35), "fac4"
		chnset  k(5.45), "fac5"
		chnset  k(6.64), "fac6"
		chnset  k(7.7), "fac7"
		chnset  k(8.78), "fac8"
		chnset  k(9.79), "fac9"
		chnset  k(10.81), "fac10"
		chnset  k(11.91), "fac11"
		chnset  k(12.98), "fac12"
	elseif krel == 4 then
		chnset  k(1.02), "fac1"
		chnset  k(1.05), "fac2"
		chnset  k(1.12), "fac3"
		chnset  k(1.14), "fac4"
		chnset  k(1.19), "fac5"
		chnset  k(1.21), "fac6"
		chnset  k(1.26), "fac7"
		chnset  k(1.29), "fac8"
		chnset  k(1.32), "fac9"
		chnset  k(1.35), "fac10"
		chnset  k(1.36), "fac11"
		chnset  k(1.39), "fac12"
	endif
endif
endin

instr 100 ; Set amplitude to 1 over partial number
chnset  1/1, "amp1"
chnset  1/2, "amp2"
chnset  1/3, "amp3"
chnset  1/4, "amp4"
chnset  1/5, "amp5"
chnset  1/6, "amp6"
chnset  1/7, "amp7"
chnset  1/8, "amp8"
chnset  1/9, "amp9"
chnset  1/10, "amp10"
chnset  1/11, "amp11"
chnset  1/12, "amp12"
turnoff
endin


</CsInstruments>
<CsScore>
f 1 0 4096 10 1

i 99 0 3600
; (was the "Amp = 1/n" / "Note" buttons)
i100 0.1 1
i1 1.1 -1
</CsScore>
</CsoundSynthesizer>
