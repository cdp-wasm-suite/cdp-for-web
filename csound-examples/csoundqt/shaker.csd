<CsoundSynthesizer>
<CsOptions>

</CsOptions>
<CsInstruments>
; shaker — CsoundQt examples: McCurdy Collection/PhysicalModels/shaker.csd
; Author: Iain McCurdy. Licence: GPL-3.0 or LGPL-2.1 (CsoundQt examples), used here under LGPL-2.1-or-later.
; Adapted for cdp-web (GUI controls → chn_k parameters; init-time chnset values → parameter defaults). The original GUI section is not included.

sr		= 44100	;SAMPLE RATE
ksmps	= 100	;NUMBER OF AUDIO SAMPLES IN EACH CONTROL
nchnls	= 2		;NUMBER OF CHANNELS (2=STEREO)
0dbfs	= 1		;MAXIMUM AMPLITUDE REGARDLESS OF BIT DEPTH


giExp1	ftgen	0, 0, 129, -25, 0, 0.5, 128, 20000.0		;TABLE FOR EXP SLIDER


; ---- parameters (were GUI controls): automatable in the node ----
chn_k "Amplitude", 1, 2, 0.2, 0, 1   ; Amplitude
chn_k "Frequency", 1, 2, 0.0653, 0, 1   ; Frequency
chn_k "NbBeans", 1, 2, 30, 1, 500   ; Number of Beans
chn_k "Damping", 1, 2, 0.99, 0.98, 1   ; Damping
chn_k "Decay", 1, 2, 0, 0, 1   ; Decay Time (i-rate)
chn_k "NbShakes", 1, 1, 5, 0, 50   ; Number of Shakes
chn_k "OutGain", 1, 2, 0.5, 0, 10   ; Output Gain

instr	10	;GUI
	ktrig	metro	10
	if (ktrig == 1)	then
		gkamp		chnget	"Amplitude"
		kfreq 		chnget	"Frequency"
		gkfreq		tablei	kfreq, giExp1, 1
					chnset gkfreq, "Frequency_Value"
		gkbeans		chnget	"NbBeans"
		gkdamp		chnget	"Damping"
		gkdecay		chnget	"Decay"
		gkoutgain		chnget	"OutGain"
		gktimes 		chnget	"NbShakes"
	endif
endin

instr	1
	kSwitch		changed		gkdecay	;GENERATE A MOMENTARY '1' PULSE IN OUTPUT 'kSwitch' IF ANY OF THE SCANNED INPUT VARIABLES CHANGE. (OUTPUT 'kSwitch' IS NORMALLY ZERO)
	if kSwitch=1	then
		reinit	BEGIN
	endif
	BEGIN:
	ashaker 		shaker 		gkamp, gkfreq, gkbeans, gkdamp, gktimes , i(gkdecay)
				rireturn
				outch 1, ashaker * gkoutgain
				outch 2, ashaker * gkoutgain
endin

instr	2	;INIT
		;cdp-web: chnset 0.2, "Amplitude"   ; (now this parameter's default)
		;cdp-web: chnset 0.0653, "Frequency"   ; (now this parameter's default)
		;cdp-web: chnset 30, "NbBeans"   ; (now this parameter's default)
		;cdp-web: chnset 0.99, "Damping"   ; (now this parameter's default)
		;cdp-web: chnset 5, "NbShakes"   ; (now this parameter's default)
		;cdp-web: chnset 0, "Decay"   ; (now this parameter's default)
		;cdp-web: chnset 0.5, "OutGain"   ; (now this parameter's default)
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
