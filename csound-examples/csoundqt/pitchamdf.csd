<CsoundSynthesizer>
<CsOptions>

</CsOptions>
<CsInstruments>
; pitchamdf — CsoundQt examples: McCurdy Collection/LiveAudioIn/pitchamdf.csd
; Author: Iain McCurdy. Licence: GPL-3.0 or LGPL-2.1 (CsoundQt examples), used here under LGPL-2.1-or-later.
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

sr 		= 44100	;SAMPLE RATE
ksmps 	= 64		;NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls 	= 2		;NUMBER OF CHANNELS (2=STEREO)
0dbfs	= 1		;MAXIMUM AMPLITUDE REGARDLESS OF BIT DEPTH


giExp10000	ftgen	0, 0, 129, -25, 0, 20.0, 128, 10000.0	;TABLE FOR EXP SLIDER


; ---- parameters (were GUI controls): automatable in the node ----
chn_k "Max_Freq", 1, 2, 0.552, 0, 1   ; Maximum Frequency (cps)
chn_k "Input_Gain", 1, 2, 1, 0, 2   ; Input Gain
chn_k "Gate_Threshold", 1, 2, 0.0198, 0, 0.3   ; Gate Threshold
chn_k "Min_Freq", 1, 2, 0.268, 0, 1   ; Minimum Frequency (cps)

instr	10	;GUI
	klimit	init	0
	idelta	=	10.0

	ktrig	metro	10
	if (ktrig == 1)	then
		gkInGain		chnget 	"Input_Gain"
		gkGateThresh	chnget 	"Gate_Threshold"
		kmincps		chnget 	"Min_Freq"
		gkmincps		tablei	kmincps, giExp10000, 1
		kmaxcps		chnget 	"Max_Freq"
		gkmaxcps		tablei	kmaxcps, giExp10000, 1

	if gkmincps > gkmaxcps - idelta then
		gkmincps	=	gkmaxcps - idelta
		klimit	=	1
	else
		klimit	=	0
	endif
					chnset gkmincps, "Min_Freq_Value"
					chnset gkmaxcps, "Max_Freq_Value"
					chnset klimit, "Limit"
	endif
endin

instr	1
	aL			inch		1									;READ FIRST/LEFT AUDIO INPUT TO THE COMPUTER
	aL			=		aL * gkInGain							;RESCALE AUDIO SIGNAL USING INPUT GAIN CONTROL

	;;;;;;;;;AUDIO GATE;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
	afollow 		follow2 	aL, .0001, .03							;CREATE A AMPLITUDE FOLLOWING UNIPOLAR SIGNAL
	kfollow		downsamp	afollow								;DOWNSAMPLE TO CREATE A K-RATE VERSION OF THE AMPLITUDE FOLLOWING SIGNAL
	kgate		=		(kfollow<gkGateThresh?0:1)				;CREATE A GATE SIGNAL (EITHER 1 OR ZERO DEPENDING UPON COMPARISON WITH THE THRESHOLD VALUE
	kgateport		port		kgate,.01								;SMOOTH THE OPENING AND CLOSING OF THE GATE TO PREVENT CLICKS
	aL			=		aL*kgateport							;APPLY THE GATING SIGNAL
	;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

	;CREATE A PITCH TRACKING VARIABLE AND AN AMPLITUDE TRACKING VARIABLE USING THE 'pitchamdf' OPCODE - IMPROVED RESULTS CAN BE ACHIEVED BY FIRST ATTENUATING THE AMPLITUDE OF THE INPUT SIGNAL, YOU WILL NOTICE THAT 'aL' IS FIRST DIVIDED BY 10
	kSwitch		changed	gkmincps, gkmaxcps						;GENERATE A MOMENTARY '1' PULSE IN OUTPUT 'kSwitch' IF ANY OF THE SCANNED INPUT VARIABLES CHANGE. (OUTPUT 'kSwitch' IS NORMALLY ZERO)
	if 	kSwitch=1	then											;IF A CHANGE HAS BEEN DETECTED...
				reinit	UPDATE								;BEGIN A REINITIALISATION PASS BEGINNING AT LABEL 'UPDATE'
	endif													;END OF CONDITIONAL BRANCHING

	UPDATE:													;LABEL
	kcps, krms 	pitchamdf	aL, i(gkmincps), i(gkmaxcps)				;TRACK PITCH AND RMS
				rireturn										;END OF INITIALISATION PASS

	arms			interp	krms*10								;RECALIBRATE THE AMPLITUDE FOLLOWING SIGNAL UPWARDS - ALSO INTERPOLATE TO CREATE AN A-RATE SIGNAL TO PREVENT CLICKS AS THE AMPLITUDE FLUCTUATES
	asig			oscili	1, kcps, 1							;CREATE A SYNTHESIZED TONE THAT MIMICS THE FREQUENCY AND AMPLITUDE ATTRIBUTES OF THE INPUT SIGNAL
	ares 		gain 	asig, krms
				outch 1, ares
				outch 2, ares ;SEND THE SYNTHESIZED TONE TO THE OUTPUTS

	;;;;;;;;UPDATE METERS;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;	
	ktrigger		metro	20									;UPDATE RATE FOR METERS
	if	kgate = 0	then											;IF GATE IS ON...
		krms	=	0											;SET RMS TO MINIMUM - THIS IS TO PREVENT ERRATIC METER MOVEMENT WHEN GATE IS ON
		kcps	=	20											;SET CPS TO MINIMUM - THIS IS TO PREVENT ERRATIC METER MOVEMENT WHEN GATE IS ON
	endif													;END OF CONDITIONAL BRANCHING

	if	ktrigger = 1	then
				chnset krms, "rms";UPDATE GUI METERS
				chnset log10(kcps), "cps";UPDATE GUI METERS
	endif
	;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
endin
</CsInstruments>
<CsScore>
f 1 0 1024 10 1 .2 .15 .1 .2 .1 .05 .02 .01		;A RICH TONE - USED BY THE PITCH TRACKING SYNTHESIZER
f 2 0 131072 10 1							;A SINE WAVE

;INSTR | START | DURATION
i 10		0	   3600	;GUI AND AUDIO INPUTS
; (was the "On / Off" button)
i1 0.1 -1
</CsScore>
</CsoundSynthesizer>
