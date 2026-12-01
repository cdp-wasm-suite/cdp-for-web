<CsoundSynthesizer>
<CsOptions>

</CsOptions>
<CsInstruments>
; White Noise Pink Noise — CsoundQt examples: McCurdy Collection/SoundGenerators/WhiteNoisePinkNoise.csd
; Author: Iain McCurdy. Licence: GPL-3.0 or LGPL-2.1 (CsoundQt examples), used here under LGPL-2.1-or-later.
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

sr		= 44100		;SAMPLE RATE
ksmps	= 16			;NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls	= 2			;NUMBER OF CHANNELS (2=STEREO)
0dbfs	= 1			;MAXIMUM SOUND INTENSITY LEVEL REGARDLESS OF BIT DEPTH


; ---- parameters (were GUI controls): automatable in the node ----
chn_k "WhiteAmp", 1, 2, 0.3, 0, 1   ; Amplitude
chn_k "Beta", 1, 2, 0, 0, 1   ; Beta
chn_k "PinkAmp", 1, 2, 0.3, 0, 1   ; Amplitude

instr	10	;GUI
	gkwhiteamp	chnget	"WhiteAmp"
	gkbeta		chnget	"Beta"
	gkpinkamp		chnget	"PinkAmp"
endin

instr	1	;WHITE NOISE
	asig 	noise 	gkwhiteamp, gkbeta		;GENERATE WHITE NOISE
			outch 1, asig
			outch 2, asig ;SEND AUDIO SIGNAL TO OUTPUTS
endin

instr	2	;PINK NOISE
	asig		pinkish	gkpinkamp 	    		;GENERATE PINK NOISE
			outch 1, asig
			outch 2, asig ;SEND AUDIO SIGNAL TO OUTPUTS
endin
</CsInstruments>
<CsScore>
;INSTR | START | DURATION
i 10		0.0	   3600	;GUI
; (was the "" / "" buttons)
i 1 0.1 -1
i 2 1.1 -1
</CsScore>
</CsoundSynthesizer>
