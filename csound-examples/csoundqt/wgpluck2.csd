<CsoundSynthesizer>
<CsOptions>

</CsOptions>
<CsInstruments>
; wgpluck2 — CsoundQt examples: McCurdy Collection/PhysicalModels/wgpluck2.csd
; Author: Iain McCurdy. Licence: GPL-3.0 or LGPL-2.1 (CsoundQt examples), used here under LGPL-2.1-or-later.
; Adapted for cdp-web (GUI controls → chn_k parameters; init-time chnset values → parameter defaults). The original GUI section is not included.

sr		= 44100	;SAMPLE RATE
ksmps	= 100	;NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls	= 2		;NUMBER OF CHANNELS (2=STEREO)
0dbfs	= 1		;MAXIMUM AMPLITUDE REGARDLESS OF BIT DEPTH


gisine	ftgen	0, 0, 131072, 10, 1						;SINE WAVE (USED FOR VIBRATO)
giExp1	ftgen	0, 0, 129, -25, 0, 20.0, 128, 3000.0		;TABLE FOR EXP SLIDER
giExp2	ftgen	0, 0, 129, -25, 0, 0.01, 128, 100.0		;TABLE FOR EXP SLIDER


; ---- parameters (were GUI controls): automatable in the node ----
chn_k "Pluck", 1, 2, 0.98, 0, 1   ; Pluck Position (i-rate)
chn_k "Pick", 1, 2, 0.1, 0, 1   ; Pick-up Position (k-rate)
chn_k "Refl", 1, 2, 0.6, 0.001, 0.999   ; Coefficient of Reflection
chn_k "Pitch", 1, 2, 0.3213, 0, 1   ; Pitch in CPS
chn_k "Gain", 1, 2, 0.4, 0, 1   ; Output Gain

instr	2	;GUI
	ktrig	metro	10
	if (ktrig == 1)	then
		gkplk		chnget	"Pluck"
		gkpick		chnget	"Pick"
		gkrefl		chnget	"Refl"
		kcps			chnget	"Pitch"
		gkcps		tablei	kcps, giExp1, 1
					chnset gkcps, "Pitch_Value"
		koutgain		chnget	"Gain"
		gkoutgain		tablei	koutgain, giExp2, 1
					chnset gkoutgain, "Gain_Value"
	endif
endin

instr	1	;MIDI ACTIVATED INSTRUMENT
	icps		cpsmidi														;FREQUENCY IS READ FROM INCOMING MIDI NOTE
	iamp		ampmidi	1													;AMPLITUDE IS READ FROM INCOMING MIDI NOTE

	apluck 	wgpluck2    	i(gkplk), iamp, icps, gkpick, gkrefl
	aenv		linsegr		1, 3600, 1, 0.1, 0									;CREATE AN AMPLITUDE ENVELOPE. THIS WILL BE USED TO PREVENT CLICKS.
			outch 1, apluck * aenv * gkoutgain
			outch 2, apluck * aenv * gkoutgain
endin

instr	3
	iamp	=		1
	apluck 	wgpluck2    	i(gkplk), iamp, i(gkcps), gkpick, gkrefl
	aenv		linsegr		1, 3600, 1, 0.1, 0									;CREATE AN AMPLITUDE ENVELOPE. THIS WILL BE USED TO PREVENT CLICKS.
			outch 1, apluck * aenv * gkoutgain
			outch 2, apluck * aenv * gkoutgain
endin

instr	4	;INIT
		;cdp-web: chnset .98, "Pluck"   ; (now this parameter's default)
		;cdp-web: chnset .1, "Pick"   ; (now this parameter's default)
		;cdp-web: chnset .6, "Refl"   ; (now this parameter's default)
		;cdp-web: chnset 0.3213, "Pitch"   ; (now this parameter's default)
		;cdp-web: chnset 0.4, "Gain"   ; (now this parameter's default)
endin
</CsInstruments>
<CsScore>
;INSTR | START | DURATION 
i 2		0		3600		;GUI
i 4		0		0.1		;INIT
; (was the "On / Off (MIDI)" button)
i 3 0.1 -1
</CsScore>
</CsoundSynthesizer>
