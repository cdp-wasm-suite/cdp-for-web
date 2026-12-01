<CsoundSynthesizer>
<CsOptions>

</CsOptions>
<CsInstruments>
; stix — CsoundQt examples: McCurdy Collection/PhysicalModels/stix.csd
; Author: Iain McCurdy. Licence: GPL-3.0 or LGPL-2.1 (CsoundQt examples), used here under LGPL-2.1-or-later.
; Adapted for cdp-web (GUI controls → chn_k parameters; init-time chnset values → parameter defaults). The original GUI section is not included.

sr		= 44100	;SAMPLE RATE
ksmps	= 100	;NUMBER OF AUDIO SAMPLES IN EACH CONTROL
nchnls	= 2		;NUMBER OF CHANNELS (2=STEREO)
0dbfs	= 1		;MAXIMUM AMPLITUDE REGARDLESS OF BIT DEPTH


giExp1	ftgen	0, 0, 129, -25, 0, 0.001, 128, 1.0	;TABLE FOR EXP SLIDER


; ---- parameters (were GUI controls): automatable in the node ----
chn_k "Amplitude", 1, 2, 0.5, 0, 1   ; Amplitude
chn_k "Dettack", 1, 2, 0.34, 0, 1   ; idettack (i-rate)
chn_k "NbParts", 1, 2, 500, 0.0001, 1000   ; Number of Particles (i-rate)
chn_k "Damping", 1, 2, -1, -5, 0.05   ; Damping (i-rate)
chn_k "EnergyFB", 1, 2, 0, 0, 1   ; Energy Feedback (i-rate)

instr	10	;GUI
	ktrig	metro	10
	if (ktrig == 1)	then
		gkamp		chnget	"Amplitude"
		kdettack		chnget	"Dettack"
		gkdettack		tablei	kdettack, giExp1, 1
					chnset gkdettack, "Dettack_Value"
		gknum		chnget	"NbParts"
		gkdamp		chnget	"Damping"
		gkmaxshake	chnget	"EnergyFB"

	endif
endin

instr	1
	kSwitch		changed	gkamp, gkdettack, gknum, gkdamp, gkmaxshake	;GENERATE A MOMENTARY '1' PULSE IN OUTPUT 'kSwitch' IF ANY OF THE SCANNED INPUT VARIABLES CHANGE. (OUTPUT 'kSwitch' IS NORMALLY ZERO)
	if kSwitch=1	then
		reinit	BEGIN
	endif
	BEGIN:
	astix	stix 		i(gkamp), i(gkdettack) , i(gknum), i(gkdamp), i(gkmaxshake)
			rireturn
			outch 1, astix
			outch 2, astix
endin

instr	2	;INIT
		;cdp-web: chnset 0.5, "Amplitude"   ; (now this parameter's default)
		;cdp-web: chnset 0.34, "Dettack"   ; (now this parameter's default)
		;cdp-web: chnset 500, "NbParts"   ; (now this parameter's default)
		;cdp-web: chnset -1.0, "Damping"   ; (now this parameter's default)
		;cdp-web: chnset 0.0, "EnergyFB"   ; (now this parameter's default)
endin
</CsInstruments>
<CsScore>
;INSTR | START | DURATION 
i 10		0		3600	;GUI
i 2		0		0.1	;INIT
; (was the "Hit !" button)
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
