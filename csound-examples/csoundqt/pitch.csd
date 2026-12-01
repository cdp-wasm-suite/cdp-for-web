<CsoundSynthesizer>
<CsOptions>

</CsOptions>
<CsInstruments>
; pitch — CsoundQt examples: McCurdy Collection/LiveAudioIn/pitch.csd
; Author: Iain McCurdy. Licence: GPL-3.0 or LGPL-2.1 (CsoundQt examples), used here under LGPL-2.1-or-later.
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

sr 		= 44100	;SAMPLE RATE
ksmps 	= 16		;NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls 	= 2		;NUMBER OF CHANNELS (2=STEREO)
0dbfs	= 1		;MAXIMUM AMPLITUDE REGARDLESS OF BIT DEPTH


; ---- parameters (were GUI controls): automatable in the node ----
chn_k "Upper", 1, 2, 11.02, 4, 14   ; Upper Pitch Detection Limit (oct)
chn_k "Update", 1, 2, 0.00991, 0.001, 0.1   ; Update Period (seconds)
chn_k "Threshold", 1, 2, -0.46, -90, 20   ; Threshold of Detection (db)
chn_k "Lower", 1, 2, 4, 4, 14   ; Lower Pitch Detection Limit (oct)
chn_k "Divisions", 1, 1, 120, 1, 120   ; Octave Divisions
chn_k "Conformations", 1, 1, 10, 1, 100   ; Conformations
chn_k "Decimations", 1, 1, 6, 1, 100   ; Octave Decimations
chn_k "Starting", 1, 2, 7, 4, 14   ; Starting Pitch of Tracker (oct)
chn_k "Q_Filters", 1, 2, 10, 0, 50   ; Q of Filters
chn_k "Harmonics", 1, 1, 10, 1, 50   ; No of Harmonics
chn_k "Skip", 1, 1, 0, 0, 1   ; Skip Initialisation
chn_k "Rolloff", 1, 2, 0.750662, 0.001, 0.99   ; Rolloff

instr	1	;GUI	;(ALWAYS ON - SEE SCORE) PLAYS FILE AND SENSES FADER MOVEMENT AND RESTARTS INSTR 2 FOR I-RATE CONTROLLERS

	klimit	init	0
	idelta	=	0.1

	ktrig	metro	10
	if (ktrig == 1)	then
		gkskip		chnget	"Skip"

		gkupdte		chnget 	"Update"
		gklo			chnget 	"Lower"
		gkhi			chnget 	"Upper"

		if gklo > gkhi - idelta then
			gklo	=	gkhi - idelta
			klimit	=	1
		else
			klimit	=	0
		endif
					chnset gklo, "Lower_Value"
					chnset klimit, "Limit"

		gkdbthresh	chnget 	"Threshold"
		gkstrt		chnget 	"Starting"
		gkq			chnget 	"Q_Filters"
		gkrolloff		chnget 	"Rolloff"

		gkfrqs		chnget  "Divisions"
		gkconf		chnget  "Conformations"
		gkocts		chnget  "Decimations"
		gknptls		chnget  "Harmonics"
	endif

	kSwitch	changed		gkupdte, gklo, gkhi, gkdbthresh, gkfrqs, gkconf, gkstrt, gkocts, gkq, gknptls, gkrolloff		;GENERATE A MOMENTARY '1' PULSE IN OUTPUT 'kSwitch' IF ANY OF THE SCANNED INPUT VARIABLES CHANGE. (OUTPUT 'kSwitch' IS NORMALLY ZERO)
	;					ITRIGGER | IMINTIM | IMAXNUM | IINSNUM | IWHEN | IDUR (-1 MEANS A NOTE OF INFINITE DURATION)
			schedkwhen	kSwitch,    0,        0,        2,        0,      -1									;RESTART INSTRUMENT 2 WITH A SUSTAINED (HELD) NOTE WHENEVER kSwitch=1
endin

instr	2
	aL inch 1
	aR inch 2 ;READ STEREO INPUT TO THE COMPUTER

	;CREATE A PITCH TRACKING VARIABLE AND AN AMPLITUDE TRACKING VARIABLE USING THE 'pitch' OPCODE - IMPROVED RESULTS CAN BE ACHIEVED BY FIRST ATTENUATING THE AMPLITUDE OF THE INPUT SIGNAL, YOU WILL NOTICE THAT 'aL' IS FIRST DIVIDED BY 50
	koct, kamp	pitch	aL/50, i(gkupdte), i(gklo), i(gkhi), i(gkdbthresh), i(gkfrqs), i(gkconf), i(gkstrt), i(gkocts), i(gkq), i(gknptls), i(gkrolloff), i(gkskip)
	kamp			port		kamp, 0.01								;SMOOTH OUT DISCONTINUITIES IN THE AMPLITUDE PARAMETER STREAM

	aamp			interp	kamp/500									;RECALIBRATE THE AMPLITUDE FOLLOWING SIGNAL - ALSO INTERPOLATE TO CREATE AN A-RATE SIGNAL TO PREVENT CLICKS AS THE AMPLITUDE FLUCTUATES
	asig			oscili	aamp, cpsoct(koct), 1						;CREATE A SYNTHESIZED TONE THAT MIMICS THE FREQUENCY AND AMPLITUDE ATTRIBUTES OF THE INPUT SIGNAL
				outch 1, asig
				outch 2, asig ;SEND THE STNTHESIZED TONE TO THE OUTPUTS
endin
</CsInstruments>
<CsScore>
f 1 0 1024 10 1 .2 .15 .1 .2 .1 .05 .02 .01		;A RICH TONE - USED BY THE PITCH TRACKING SYNTHESIZER
f 2 0 131072 10 1							;A SINE WAVE

;INSTR | START | DURATION
i 1		 0	   3600		;GUI (THIS ALSO KEEPS PERFORMANCE GOING)
</CsScore>
</CsoundSynthesizer>
