<CsoundSynthesizer>
<CsOptions>
;-+rtaudio=jack -idac -odac -+jack_client=Csound
</CsOptions>
<CsInstruments>
; Noise Reduction — CsoundQt examples: Miscellaneous/Noise_Reduction.csd
; Author: unknown. Licence: GPL-3.0 or LGPL-2.1 (CsoundQt examples), used here under LGPL-2.1-or-later.
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

sr = 48000
ksmps = 128
nchnls = 1
0dbfs = 1

turnon 1
fsig2  pvsinit   1024, 256, 1024, 0

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "ratio", 1, 2, 0, 0, 1   ; ratio
chn_k "gain", 1, 2, 0.1, 0, 0.1   ; Gain
chn_k "learn", 1, 1, 0, 0, 1   ; Learn

instr 1
klearning init 0
ifftsize = 1024
ioverlap = 256
iwinsize = 1024
iwintype = 0

kratio chnget "ratio"
kgain chnget "gain"
klearn chnget "learn"
kbypass chnget "bypass"

ain inch 1

if kbypass == 1 then
	aout = ain
else
	fsig  pvsanal  ain, ifftsize, ioverlap, iwinsize, iwintype
	ffilt pvstencil fsig, kratio, kgain, 1
	aout  pvsynth  ffilt
endif
	
outch 1, aout

if klearn == 1 then
	krms rms ain
	if krms > 0.00000001 then
		klearning = klearning + 1
		kflag pvsftw fsig, 2
		vaddv  1, 2, 1024
	endif
elseif klearning > 0 then
	vmult 1, 1/klearning, 1024
	klearning = 0
endif

chnset (klearning == 0 ? 0:1), "learning"
endin

instr 2 ;clear mask table
	gin  ftgen  1, 0, 1024, 2, 0
	turnoff
endin

instr 3 ;mask white noise
	gin  ftgen  1, 0, 1024, -7, 0.006, 1024, 0.006
	turnoff
endin

</CsInstruments>
<CsScore>
f 1 0 1024 -7 0.006 1024 0.006
f 2 0 1024 2 0 ;temp amp table
f 0 3600
; (was the "Mask white noise" button)
i3 0.1 1
</CsScore>
</CsoundSynthesizer>
