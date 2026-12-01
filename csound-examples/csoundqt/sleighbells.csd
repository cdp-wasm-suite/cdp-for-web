<CsoundSynthesizer>
<CsOptions>

</CsOptions>
<CsInstruments>
; sleighbells — CsoundQt examples: McCurdy Collection/PhysicalModels/sleighbells.csd
; Author: Iain McCurdy. Licence: GPL-3.0 or LGPL-2.1 (CsoundQt examples), used here under LGPL-2.1-or-later.
; Adapted for cdp-web (GUI controls → chn_k parameters; init-time chnset values → parameter defaults). The original GUI section is not included.

sr		= 44100	;SAMPLE RATE
ksmps	= 100	;NUMBER OF AUDIO SAMPLES IN EACH CONTROL
nchnls	= 2		;NUMBER OF CHANNELS (2=STEREO)
0dbfs	= 1		;MAXIMUM AMPLITUDE REGARDLESS OF BIT DEPTH


;TABLES FOR EXP SLIDER
giExp1	ftgen	0, 0, 129, -25, 0, 0.001, 128, 1.0
giExp2	ftgen	0, 0, 129, -25, 0, 200.0, 128, 8000.0


; ---- parameters (were GUI controls): automatable in the node ----
chn_k "Amplitude", 1, 2, 0.6, 0, 1   ; Amplitude
chn_k "Dettack", 1, 2, 0.34, 0, 1   ; idettack (i-rate)
chn_k "NbBells", 1, 2, 23, 0.0001, 100   ; Number of Bells (i-rate)
chn_k "Damping", 1, 2, 0.17, 0, 0.3   ; Damping (i-rate)
chn_k "EnergyFB", 1, 2, 0, 0, 1   ; Energy Feedback (i-rate)
chn_k "Freq", 1, 2, 0.68, 0, 1   ; Main Resonant Frequency (i-rate)
chn_k "Freq1", 1, 2, 0.89, 0, 1   ; 1st Resonant Frequency (i-rate)
chn_k "Freq2", 1, 2, 0.945, 0, 1   ; 2nd Resonant Frequency (i-rate)

instr	10	;GUI
	ktrig	metro	10
	if (ktrig == 1)	then
		gkamp		chnget	"Amplitude"
		kdettack		chnget	"Dettack"						;.001,     1,  -1,    23,   iddettack,    490,    25,     5,   100
		gkdettack		tablei	kdettack, giExp1, 1
					chnset gkdettack, "Dettack_Value"
		gknum		chnget	"NbBells"
		gkdamp		chnget	"Damping"
		gkmaxshake	chnget	"EnergyFB"
		kfreq		chnget	"Freq"						;200,   8000,  -1,    23,   idfreq,       490,    25,     5,   300
		gkfreq		tablei	kfreq, giExp2, 1
					chnset gkfreq, "Freq_Value"
		kfreq1		chnget	"Freq1"						;200,   8000,  -1,    23,   idfreq1,      490,    25,     5,   350
		gkfreq1		tablei	kfreq1, giExp2, 1
					chnset gkfreq1, "Freq1_Value"
		kfreq2		chnget	"Freq2"						;200,   8000,  -1,    23,   idfreq2,      490,    25,     5,   400
		gkfreq2		tablei	kfreq2, giExp2, 1
					chnset gkfreq2, "Freq2_Value"
	endif
endin

instr	1
	kSwitch		changed		gkamp, gkdettack ,gknum ,gkdamp ,gkmaxshake, gkfreq, gkfreq1, gkfreq2	;GENERATE A MOMENTARY '1' PULSE IN OUTPUT 'kSwitch' IF ANY OF THE SCANNED INPUT VARIABLES CHANGE. (OUTPUT 'kSwitch' IS NORMALLY ZERO)
	if kSwitch=1	then
		reinit	BEGIN
	endif
	BEGIN:
	asleighbells	sleighbells	gkamp, i(gkdettack) , i(gknum), i(gkdamp) , i(gkmaxshake), i(gkfreq) , i(gkfreq1), i(gkfreq2)
				rireturn
				outch 1, asleighbells
				outch 2, asleighbells
endin

instr	2	;INIT
		;cdp-web: chnset 0.6, "Amplitude"   ; (now this parameter's default)
		;cdp-web: chnset 0.34, "Dettack"   ; (now this parameter's default)
		;cdp-web: chnset 23, "NbBells"   ; (now this parameter's default)
		;cdp-web: chnset .17, "Damping"   ; (now this parameter's default)
		;cdp-web: chnset 0.0, "EnergyFB"   ; (now this parameter's default)
		;cdp-web: chnset 0.68, "Freq"   ; (now this parameter's default)
		;cdp-web: chnset 0.89, "Freq1"   ; (now this parameter's default)
		;cdp-web: chnset 0.945, "Freq2"   ; (now this parameter's default)
endin
</CsInstruments>
<CsScore>
;INSTR | START | DURATION 
i 10		0		3600	;GUI
i 2		0		0.1	;INIT
; (was the "Jingle !" button)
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
