<CsoundSynthesizer>
<CsOptions>

</CsOptions>
<CsInstruments>
; crunch — CsoundQt examples: McCurdy Collection/PhysicalModels/crunch.csd
; Author: Iain McCurdy. Licence: GPL-3.0 or LGPL-2.1 (CsoundQt examples), used here under LGPL-2.1-or-later.
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

sr		= 44100	;SAMPLE RATE
ksmps	= 100	;NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls	= 2		;NUMBER OF CHANNELS (2=STEREO)
0dbfs	= 1		;MAXIMUM AMPLITUDE REGARDLESS OF BIT DEPTH


;TABLES FOR EXP SLIDER
giExp1		ftgen	0, 0, 129, -25, 0, 0.001, 128, 1.0


; ---- parameters (were GUI controls): automatable in the node ----
chn_k "Amplitude", 1, 2, 0.608, 0, 1   ; Amplitude
chn_k "dettack", 1, 2, 0.336, 0, 1   ; idettack (i-rate)
chn_k "Num", 1, 2, 502.00005, 0.0001, 1000   ; Number of Particles (i-rate)
chn_k "Damp", 1, 2, -1.0004, -5, 0.05   ; Damping (i-rate)
chn_k "EnergyFB", 1, 2, 0, 0, 1   ; Energy Feedback (i-rate)

instr	10	;GUI
	ktrig	metro	10
	if (ktrig == 1)	then
		gkamp		chnget	"Amplitude"
		kdettack		chnget	"dettack"
		gkdettack		tablei	kdettack, giExp1, 1
					chnset gkdettack, "dettack_Value"
		gknum		chnget	"Num"
		gkdamp		chnget	"Damp"
		gkmaxshake	chnget 	"EnergyFB"
	endif
endin

instr	1
	kSwitch		changed	gkamp, gkdettack, gknum, gkdamp, gkmaxshake		;GENERATE A MOMENTARY '1' PULSE IN OUTPUT 'kSwitch' IF ANY OF THE SCANNED INPUT VARIABLES CHANGE. (OUTPUT 'kSwitch' IS NORMALLY ZERO)
	if kSwitch=1	then
		reinit	BEGIN
	endif

	BEGIN:
	acrunch	crunch	i(gkamp), i(gkdettack) , i(gknum), i(gkdamp), i(gkmaxshake)
			rireturn
			outch 1, acrunch
			outch 2, acrunch
endin
</CsInstruments>
<CsScore>
;INSTR | START | DURATION 
i 10		0	   3600	;GUI
; (was the "Crunch !" button)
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
