<CsoundSynthesizer>
<CsOptions>

</CsOptions>
<CsInstruments>
; dripwater — CsoundQt examples: McCurdy Collection/PhysicalModels/dripwater.csd
; Author: Iain McCurdy. Licence: GPL-3.0 or LGPL-2.1 (CsoundQt examples), used here under LGPL-2.1-or-later.
; Adapted for cdp-web (GUI controls → chn_k parameters; init-time chnset values → parameter defaults). The original GUI section is not included.

sr		= 44100	;SAMPLE RATE
ksmps	= 100	;NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls	= 2		;NUMBER OF CHANNELS (2=STEREO)
0dbfs	= 1		;MAXIMUM AMPLITUDE REGARDLESS OF BIT DEPTH


;TABLES FOR EXP SLIDER
giExp1		ftgen	0, 0, 129, -25, 0, 0.001, 128, 1.0
giExp2		ftgen	0, 0, 129, -25, 0, 200.0, 128, 8000.0


; ---- parameters (were GUI controls): automatable in the node ----
chn_k "Amplitude", 1, 2, 0.2, 0, 1   ; Amplitude
chn_k "dettack", 1, 2, 0.34, 0, 1   ; idettack (i-rate)
chn_k "Num", 1, 2, 10, 0.0001, 100   ; Number of Drips (i-rate)
chn_k "Damp", 1, 2, 0, 0, 2   ; Damping (i-rate)
chn_k "EnergyFB", 1, 2, 0, 0, 1   ; Energy Feedback (i-rate)
chn_k "Freq", 1, 2, 0.22, 0, 1   ; Main Resonant Frequency (i-rate)
chn_k "Freq1", 1, 2, 0.298, 0, 1   ; 1st Resonant Frequency (i-rate)
chn_k "Freq2", 1, 2, 0.359, 0, 1   ; 2nd Resonant Frequency (i-rate)
chn_k "DripSpeed", 1, 2, 0.5, 0.1, 2   ; Drip Speed (i-rate)

instr	10	;GUI
	ktrig	metro	10
	if (ktrig == 1)	then
		gkamp		chnget	"Amplitude"
		kdettack		chnget	"dettack"
		gkdettack		tablei	kdettack, giExp1, 1
					chnset gkdettack, "dettack_Value"
		gknum		chnget	"Num"
		gkdamp		chnget	"Damp"
		gkmaxshake	chnget	"EnergyFB"
		kfreq		chnget	"Freq"
		gkfreq		tablei	kfreq, giExp2, 1
					chnset gkfreq, "Freq_Value"
		kfreq1		chnget	"Freq1"
		gkfreq1		tablei	kfreq1, giExp2, 1
					chnset gkfreq1, "Freq1_Value"
		kfreq2		chnget	"Freq2"
		gkfreq2		tablei	kfreq2, giExp2, 1
					chnset gkfreq2, "Freq2_Value"
		gktimedelta	chnget	"DripSpeed"
	endif
endin

instr	1	;TRIGGERS RECURRENT DRIPPING
	;	 			ktrigger, kmintim,    kmaxnum, kinsnum, kwhen, kdur
		schedkwhen 	    1,   gktimedelta,    0,       2,      0,    -1
endin

instr	2	;DRIPWATER INSTRUMENT
	adripwater 	dripwater 	gkamp, i(gkdettack) , i(gknum), i(gkdamp) , i(gkmaxshake), i(gkfreq) , i(gkfreq1), i(gkfreq2)
				outch 1, adripwater
				outch 2, adripwater
endin

instr	3	;INIT
		;cdp-web: chnset 0.2, "Amplitude"   ; (now this parameter's default)
		;cdp-web: chnset 0.34, "dettack"   ; (now this parameter's default)
		;cdp-web: chnset 10, "Num"   ; (now this parameter's default)
		;cdp-web: chnset 0, "Damp"   ; (now this parameter's default)
		;cdp-web: chnset 0, "EnergyFB"   ; (now this parameter's default)
		;cdp-web: chnset 0.22, "Freq"   ; (now this parameter's default)
		;cdp-web: chnset 0.298, "Freq1"   ; (now this parameter's default)
		;cdp-web: chnset 0.359, "Freq2"   ; (now this parameter's default)
		;cdp-web: chnset .5, "DripSpeed"   ; (now this parameter's default)
endin
</CsInstruments>
<CsScore>
;INSTR | START | DURATION 
i 10		0	   3600	;GUI
i 3		0		0.1	;INIT
; (was the "Turn the Tap On/Off" / "Single Drip" buttons)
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
i 2 1.1 1
i 2 2.1 1
i 2 3.1 1
i 2 4.1 1
i 2 5.1 1
i 2 6.1 1
i 2 7.1 1
i 2 8.1 1
i 2 9.1 1
i 2 10.1 1
i 2 11.1 1
i 2 12.1 1
</CsScore>
</CsoundSynthesizer>
