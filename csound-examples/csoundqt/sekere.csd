<CsoundSynthesizer>
<CsOptions>

</CsOptions>
<CsInstruments>
; sekere — CsoundQt examples: McCurdy Collection/PhysicalModels/sekere.csd
; Author: Iain McCurdy. Licence: GPL-3.0 or LGPL-2.1 (CsoundQt examples), used here under LGPL-2.1-or-later.
; Adapted for cdp-web (GUI controls → chn_k parameters; init-time chnset values → parameter defaults). The original GUI section is not included.

sr		= 44100	;SAMPLE RATE
ksmps	= 100	;NUMBER OF AUDIO SAMPLES IN EACH CONTROL
nchnls	= 2		;NUMBER OF CHANNELS (2=STEREO)
0dbfs	= 1		;MAXIMUM AMPLITUDE REGARDLESS OF BIT DEPTH


giExp1	ftgen	0, 0, 129, -25, 0, 0.001, 128, 1.0		;TABLE FOR EXP SLIDER


; ---- parameters (were GUI controls): automatable in the node ----
chn_k "Amplitude", 1, 2, 0.7, 0, 1   ; Amplitude
chn_k "Dettack", 1, 2, 0.4, 0, 1   ; idettack (i-rate)
chn_k "Number", 1, 2, 64, 0.0001, 100   ; Number (i-rate)
chn_k "Damping", 1, 2, 0.5, 0, 1   ; Damping (i-rate)
chn_k "EnergyFB", 1, 2, 0, 0, 1   ; Energy Feedback (i-rate)

instr	10	;GUI
	ktrig	metro	10
	if (ktrig == 1)	then
		gkamp		chnget	"Amplitude"
		kdettack		chnget	"Dettack"
		gkdettack		tablei	kdettack, giExp1, 1
					chnset gkdettack, "Dettack_Value"
		gknum		chnget	"Number"
		gkdamp		chnget	"Damping"
		gkmaxshake	chnget	"EnergyFB"
	endif
endin

instr	1
	kSwitch		changed		gkamp, gkdettack, gknum, gkdamp, gkmaxshake
	if kSwitch=1	then
		reinit	BEGIN
	endif
	BEGIN:
	asekere		sekere 		i(gkamp), i(gkdettack) , i(gknum), i(gkdamp) , i(gkmaxshake)
				rireturn
				outch 1, asekere
				outch 2, asekere
endin

instr	2	;INIT
		;cdp-web: chnset 0.7, "Amplitude"   ; (now this parameter's default)
		;cdp-web: chnset 0.4, "Dettack"   ; (now this parameter's default)
		;cdp-web: chnset 64, "Number"   ; (now this parameter's default)
		;cdp-web: chnset .5, "Damping"   ; (now this parameter's default)
		;cdp-web: chnset 0, "EnergyFB"   ; (now this parameter's default)
endin
</CsInstruments>
<CsScore>
;INSTR | START | DURATION 
i 10		0		3600	;GUI

i 2		0		0.1	;INIT
; (was the "Shake !" button)
i 1 0.1 1
i 1 1.1 1
i 1 2.1 1
i 1 3.1 1
i 1 4.1 1
i 1 5.1 1
i 1 6.1 1
i 1 7.1 1
i 1 8.1 1
i 1 9.1 1
i 1 10.1 1
i 1 11.1 1
</CsScore>
</CsoundSynthesizer>
