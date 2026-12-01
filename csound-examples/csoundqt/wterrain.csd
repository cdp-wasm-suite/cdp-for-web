<CsoundSynthesizer>
<CsOptions>

</CsOptions>
<CsInstruments>
; wterrain — CsoundQt examples: McCurdy Collection/SoundGenerators/wterrain.csd
; Author: Iain McCurdy. Licence: GPL-3.0 or LGPL-2.1 (CsoundQt examples), used here under LGPL-2.1-or-later.
; Adapted for cdp-web (GUI controls → chn_k parameters; init-time chnset values → parameter defaults). The original GUI section is not included.

sr		= 44100		;SAMPLE RATE
ksmps	= 16			;NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls	= 2			;NUMBER OF CHANNELS (2=STEREO)
0dbfs	= 1			;MAXIMUM SOUND INTENSITY LEVEL REGARDLESS OF BIT DEPTH


garvbL		init		0								;INITIALIZE GLOBAL AUDIO REVERB SEND SIGNALS
garvbR		init		0								;INITIALIZE GLOBAL AUDIO REVERB SEND SIGNALS

giKybdScaling	ftgen	0,0,128,5,1,32,1,96,0.4				;KEYBOARD SCALING WHICH WILL BE USED TO PREVENT EXCESSIVE SHRILLNESS IN THE UPPER REGISTER FOR MIDI TRIGGERED NOTES
giExp1		ftgen	0, 0, 129, -25, 0, 1.0, 128, 8000.0	;TABLE FOR EXP SLIDER


; ---- parameters (were GUI controls): automatable in the node ----
chn_k "XRadius", 1, 2, 0.3, 0, 5   ; X Radius (CC#3)
chn_k "YRadius", 1, 2, 0.3, 0, 5   ; Y Radius (CC#4)
chn_k "Freq", 1, 2, 0.666606, 0, 1   ; Frequency
chn_k "XCentre", 1, 2, 0.2, 0, 1   ; X Centre (CC#1)
chn_k "YCentre", 1, 2, 0.7, 0, 1   ; Y Centre (CC#2)
chn_k "Amplitude", 1, 2, 0.4, 0, 1   ; Amplitude
chn_k "Attack", 1, 2, 1.2, 0.01, 10   ; Attack Time
chn_k "Release", 1, 2, 5, 0.01, 10   ; Release Time
chn_k "Reverb", 1, 2, 0.5, 0, 1   ; Reverb Amount
chn_k "XJitter", 1, 2, 0.05, 0, 0.5   ; X Radius Jitter Amount
chn_k "YJitter", 1, 2, 0.05, 0, 0.5   ; Y Radius Jitter Amount
; @group Set 2 1–12
chn_k "2_1", 1, 2, 1, 0, 1   ; 01
chn_k "2_2", 1, 2, 0, 0, 1   ; 01
chn_k "2_3", 1, 2, 0, 0, 1   ; 02
chn_k "2_4", 1, 2, 0, 0, 1   ; 03
chn_k "2_5", 1, 2, 0, 0, 1   ; 04
chn_k "2_6", 1, 2, 0, 0, 1   ; 05
chn_k "2_7", 1, 2, 0, 0, 1   ; 06
chn_k "2_8", 1, 2, 0, 0, 1   ; 07
chn_k "2_9", 1, 2, 0, 0, 1   ; 08
chn_k "2_10", 1, 2, 0, 0, 1   ; 09
chn_k "2_11", 1, 2, 0, 0, 1   ; 10
chn_k "2_12", 1, 2, 0, 0, 1   ; 11
; @group Set 1 1–12
chn_k "1_1", 1, 2, 1, 0, 1   ; 01
chn_k "1_2", 1, 2, 0, 0, 1   ; 01
chn_k "1_3", 1, 2, 0.33, 0, 1   ; 02
chn_k "1_4", 1, 2, 0, 0, 1   ; 03
chn_k "1_5", 1, 2, 0.2, 0, 1   ; 04
chn_k "1_6", 1, 2, 0, 0, 1   ; 05
chn_k "1_7", 1, 2, 0.14, 0, 1   ; 06
chn_k "1_8", 1, 2, 0, 0, 1   ; 07
chn_k "1_9", 1, 2, 0.11, 0, 1   ; 08
chn_k "1_10", 1, 2, 0, 0, 1   ; 09
chn_k "1_11", 1, 2, 0, 0, 1   ; 10
chn_k "1_12", 1, 2, 0, 0, 1   ; 11

instr	10	;GUI
	ktrig	metro	10
	if (ktrig == 1)	then
		;SLIDERS
		kfreq	chnget	"Freq"
		gkfreq	tablei	kfreq, giExp1, 1
				chnset gkfreq, "Freq_Value"
		gkcx		chnget	"XCentre"
		gkcy		chnget	"YCentre"
		gkrx		chnget	"XRadius"
		gkry		chnget	"YRadius"
		gkamp	chnget	"Amplitude"
		gkAtt	chnget	"Attack"
		gkRel	chnget	"Release"
		gkRvbSnd	chnget	"Reverb"
		gkJitX	chnget	"XJitter"
		gkJitY	chnget	"YJitter"
		;X Wave
		gk1_1	chnget	"1_1"
		gk1_2	chnget	"1_2"
		gk1_3	chnget	"1_3"
		gk1_4	chnget	"1_4"
		gk1_5	chnget	"1_5"
		gk1_6	chnget	"1_6"
		gk1_7	chnget	"1_7"
		gk1_8	chnget	"1_8"
		gk1_9	chnget	"1_9"
		gk1_10	chnget	"1_10"
		gk1_11	chnget	"1_11"
		gk1_12	chnget	"1_12"
		;Y Wave
		gk2_1	chnget	"2_1"
		gk2_2	chnget	"2_2"
		gk2_3	chnget	"2_3"
		gk2_4	chnget	"2_4"
		gk2_5	chnget	"2_5"
		gk2_6	chnget	"2_6"
		gk2_7	chnget	"2_7"
		gk2_8	chnget	"2_8"
		gk2_9	chnget	"2_9"
		gk2_10	chnget	"2_10"
		gk2_11	chnget	"2_11"
		gk2_12	chnget	"2_12"
	endif
endin

instr	11	;INIT
	;cdp-web: chnset 0.666606, "Freq"   ; (now this parameter's default)
	;cdp-web: chnset 0.2, "XCentre"   ; (now this parameter's default)
	;cdp-web: chnset 0.7, "YCentre"   ; (now this parameter's default)
	;cdp-web: chnset 0.3, "XRadius"   ; (now this parameter's default)
	;cdp-web: chnset 0.3, "YRadius"   ; (now this parameter's default)
	;cdp-web: chnset 0.4, "Amplitude"   ; (now this parameter's default)
	;cdp-web: chnset 1.2, "Attack"   ; (now this parameter's default)
	;cdp-web: chnset 5.0, "Release"   ; (now this parameter's default)
	;cdp-web: chnset 0.5, "Reverb"   ; (now this parameter's default)
	;cdp-web: chnset 0.05, "XJitter"   ; (now this parameter's default)
	;cdp-web: chnset 0.05, "YJitter"   ; (now this parameter's default)
	;PARTIAL VALUES
	;cdp-web: chnset 1.0, "1_1"   ; (now this parameter's default)
	;cdp-web: chnset 0.0, "1_2"   ; (now this parameter's default)
	;cdp-web: chnset 0.33, "1_3"   ; (now this parameter's default)
	;cdp-web: chnset 0.0, "1_4"   ; (now this parameter's default)
	;cdp-web: chnset 0.2, "1_5"   ; (now this parameter's default)
	;cdp-web: chnset 0.0, "1_6"   ; (now this parameter's default)
	;cdp-web: chnset 0.14, "1_7"   ; (now this parameter's default)
	;cdp-web: chnset 0.0, "1_8"   ; (now this parameter's default)
	;cdp-web: chnset 0.11, "1_9"   ; (now this parameter's default)
	;cdp-web: chnset 0.0, "1_10"   ; (now this parameter's default)
	;cdp-web: chnset 0.0, "1_11"   ; (now this parameter's default)
	;cdp-web: chnset 0.0, "1_12"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "2_1"   ; (now this parameter's default)
	;cdp-web: chnset 0.0, "2_2"   ; (now this parameter's default)
	;cdp-web: chnset 0.0, "2_3"   ; (now this parameter's default)
	;cdp-web: chnset 0.0, "2_4"   ; (now this parameter's default)
	;cdp-web: chnset 0.0, "2_5"   ; (now this parameter's default)
	;cdp-web: chnset 0.0, "2_6"   ; (now this parameter's default)
	;cdp-web: chnset 0.0, "2_7"   ; (now this parameter's default)
	;cdp-web: chnset 0.0, "2_8"   ; (now this parameter's default)
	;cdp-web: chnset 0.0, "2_9"   ; (now this parameter's default)
	;cdp-web: chnset 0.0, "2_10"   ; (now this parameter's default)
	;cdp-web: chnset 0.0, "2_11"   ; (now this parameter's default)
	;cdp-web: chnset 0.0, "2_12"   ; (now this parameter's default)
endin

instr	2	;UPDATE WAVEFORMS
	ktrig	changed	gk1_1, gk1_2, gk1_3, gk1_4, gk1_5, gk1_6, gk1_7, gk1_8, gk1_9, gk1_10, gk1_11, gk1_12, gk2_1, gk2_2, gk2_3, gk2_4, gk2_5, gk2_6, gk2_7, gk2_8, gk2_9, gk2_10, gk2_11, gk2_12	;IF ANY OF THE INPUT VARIABLES CHANGE OUTPUT A MOMENTARY '1' (BANG)
	if ktrig=1 then											;IF ANY OF THE TABLE PARTIAL AMPLITUDE SLIDERS HAS BEEN CHANGED...
		reinit	UPDATE										;BEGIN A REINITIALIZATION PASS FROM LABEL 'UPDATE'
	endif													;END OPF THIS CONDITIONAL BRANCH
	UPDATE:													;A LABEL CALLED 'UPDATE'
	;DEFINE THE TWO GEN 10 FUNCTION TABLES THAT WILL BE USED ON THE WAVE TERRAIN SYNTHESIS
	giwave1	ftgen	1,0,8192,10,i(gk1_1),i(gk1_2),i(gk1_3),i(gk1_4),i(gk1_5),i(gk1_6),i(gk1_7),i(gk1_8),i(gk1_9),i(gk1_10),i(gk1_11),i(gk1_12)
	giwave2	ftgen	2,0,8192,10,i(gk2_1),i(gk2_2),i(gk2_3),i(gk2_4),i(gk2_5),i(gk2_6),i(gk2_7),i(gk2_8),i(gk2_9),i(gk2_10),i(gk2_11),i(gk2_12)
			rireturn											;RETURN FROM REINITIALIZATION PASS
endin

instr 	1
	iporttime			=		0.05								;CREATE A VARIABLE THAT WILL BE USED FOR PORTAMENTO TIME
	kporttime			linseg	0, 0.01, iporttime					;CREATE A VARIABLE THAT WILL BE USED FOR PORTAMENTO TIME

	iMIDIActiveValue	=		1								;IF MIDI ACTIVATED
	iMIDIflag			=		0								;IF GUI ACTIVATED
				mididefault	iMIDIActiveValue, iMIDIflag			;IF NOTE IS MIDI ACTIVATED REPLACE iMIDIflag WITH iMIDIActiveValue 

	if iMIDIflag=1 then											;IF THIS IS A MIDI ACTIVATED NOTE AND MIDI-TO-PITCH SWITCH IS ON...
		icps			cpsmidi									;READ MIDI PITCH VALUES - THIS VALUE CAN BE MAPPED TO GRAIN DENSITY AND/OR PITCH DEPENDING ON THE SETTING OF THE MIDI MAPPING SWITCHES
		inum			notnum									;READ IN MIDI NOTE NUMBER (0-127) - WILL BE USED IN KEYBOARD SCALING
		iamp			ampmidi	1								;READ MIDI AMPLITUDE VALUES
		kfreq		=		icps								;MAP TO MIDI NOTE VALUE TO PITCH (CONVERT TO RATIO: MIDDLE C IS POINT OF UNISON)
		iKybdScale	table	inum, giKybdScaling					;READ IN KEYBOARD SCALING VALUE FROM FUNCTION TABLE - INDEX IS DERIVED FROM MIDI NOTE NUMBER
		iamp			=		iamp * iKybdScale					;APPLY KEYBOARD SCALING TO AMPLITUDE VALUE - THIS IS DONE TO PREVERN EXCESSIVE SHRILLNESS IN THE UPPER REGISTER
	else														;OTHERWISE...
		kfreq		portk	gkfreq, kporttime					;USE THE GUI SLIDER VALUE
		iamp			=		1								;AS THERE IS NO MIDI AMPLITUDE IN AN GUI ACTUATED NOTE IT WILL IN THIS CASE BE JUST GIVEN A VALUE OF '1'
	endif													;END OF THIS CONDITIONAL BRANCH

	kRadEnv	linsegr	0, i(gkAtt), iamp, i(gkRel), 0				;RADIUS ENVELOPE
	
	kcx		portk	gkcx, kporttime							;APPLY PORTAMENTO SMOOTHING TO GUI SLIDER VARIABLE
	kcy		portk	gkcy, kporttime							;APPLY PORTAMENTO SMOOTHING TO GUI SLIDER VARIABLE
	krx		portk	gkrx, kporttime							;APPLY PORTAMENTO SMOOTHING TO GUI SLIDER VARIABLE
	kry		portk	gkry, kporttime							;APPLY PORTAMENTO SMOOTHING TO GUI SLIDER VARIABLE

	krxJit	jspline	gkJitX,1,10								;JITTER SIGNAL
	kryJit	jspline	gkJitY,1,10								;JITTER SIGNAL
	
	asigL	wterrain	gkamp,  kfreq, kcx, kcy, krx*kRadEnv*(1+krxJit), kry*kRadEnv*(1+kryJit), giwave1, giwave2
	asigR	wterrain	gkamp, -kfreq, kcx, kcy, krx*kRadEnv*(1+krxJit), kry*kRadEnv*(1+kryJit), giwave1, giwave2		;RIGHT CHANNEL FREQUENCY IS INVERTED TO CREAT A STEREO EFFECT
	asigL	dcblock	asigL									;BLOCK DC OFFSETS
	asigR	dcblock	asigR									;BLOCK DC OFFSETS

	aenv		expseg	0.001, 0.01, 1,1,1							;DECLICKING AMPLITUDE ENVELOPE
	asigL	=		asigL * aenv								;SCALE AUDIO SIGNAL WITH AMPLITUDE ENVELOPE
	asigR	=		asigR * aenv								;SCALE AUDIO SIGNAL WITH AMPLITUDE ENVELOPE
			outch 1, asigL
			outch 2, asigR ;SEND AUDIO TO OUTPUTS
	garvbL	=		garvbL + (asigL * gkRvbSnd)					;ADD TO GLOBAL AUDIO REVERB CHANNEL (LEFT)
	garvbR	=		garvbR + (asigR * gkRvbSnd)					;ADD TO GLOBAL AUDIO REVERB CHANNEL (RIGHT)
endin

instr	4	;REVERB
	asigL,asigR	reverbsc	garvbL, garvbR, 0.8, 7000
				outch 1, asigL
				outch 2, asigR
				clear	garvbL, garvbR							;CLEAR GLOBAL AUDIO VARIABLES
endin
</CsInstruments>
<CsScore>
;INSTR | START | DURATION
i 10		0.0	   3600	;GUI
i 11		0.0     0.01	;INIT

i 2 0 3600			;UPDATE FUNCTION TABLES
i 4 0 3600			;REVERB
; (was the "On / Off (MIDI)" button)
i 1 0.1 -1
</CsScore>
</CsoundSynthesizer>
