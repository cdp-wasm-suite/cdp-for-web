<CsoundSynthesizer>
<CsOptions>

</CsOptions>
<CsInstruments>
; guiro — CsoundQt examples: McCurdy Collection/PhysicalModels/guiro.csd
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
chn_k "Amplitude", 1, 2, 0.4, 0, 1   ; Amplitude
chn_k "dettack", 1, 2, 0.34, 0, 1   ; idettack (i-rate)
chn_k "NumbGrooves", 1, 2, 100, 1.01, 100   ; Number of Grooves (i-rate)
chn_k "Damping", 1, 2, 0.47, 0, 0.75   ; Damping (i-rate)
chn_k "EnergyFB", 1, 2, 0, 0, 1   ; Energy Feedback (i-rate)
chn_k "Freq", 1, 2, 0.685, 0, 1   ; Main Resonant Frequency (i-rate)
chn_k "Freq1", 1, 2, 0.812, 0, 1   ; 1st Resonant Frequency (i-rate)

instr	10	;GUI
	ktrig	metro	10
	if (ktrig == 1)	then
		gkamp		chnget	"Amplitude"
		kdettack		chnget	"dettack"
		gkdettack		tablei	kdettack, giExp1, 1
					chnset gkdettack, "dettack_Value"
		gknum		chnget	"NumbGrooves"
		gkdamp		chnget	"Damping"
		gkmaxshake	chnget	"EnergyFB"
		kfreq		chnget	"Freq"
		gkfreq		tablei	kfreq, giExp2, 1
					chnset gkfreq, "Freq_Value"
		kfreq1		chnget	"Freq1"
		gkfreq1		tablei	kfreq1, giExp2, 1
					chnset gkfreq1, "Freq1_Value"
	endif
endin

instr	1	;GUIRO
	aguiro	guiro	gkamp, i(gkdettack), i(gknum), i(gkdamp) , i(gkmaxshake), i(gkfreq) , i(gkfreq1)
			outch 1, aguiro
			outch 2, aguiro
endin

instr	2	;INIT
		;cdp-web: chnset 0.4, "Amplitude"   ; (now this parameter's default)
		;cdp-web: chnset .34, "dettack"   ; (now this parameter's default)
		;cdp-web: chnset 128, "NumbGrooves"   ; (now this parameter's default)
		;cdp-web: chnset .47, "Damping"   ; (now this parameter's default)
		;cdp-web: chnset 0, "EnergyFB"   ; (now this parameter's default)
		;cdp-web: chnset 0.685, "Freq"   ; (now this parameter's default)
		;cdp-web: chnset 0.812, "Freq1"   ; (now this parameter's default)
		endin
</CsInstruments>
<CsScore>
;INSTR | START | DURATION 
i 10		0		3600	;GUI
i  2		0		0.1	;INIT
; (was the "Scrape !" button)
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
