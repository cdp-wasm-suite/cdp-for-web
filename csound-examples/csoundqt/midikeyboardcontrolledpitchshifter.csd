<CsoundSynthesizer>
<CsOptions>

</CsOptions>
<CsInstruments>
; MIDIKeyboard Controlled Pitch Shifter — CsoundQt examples: McCurdy Collection/LiveAudioIn/MIDIKeyboardControlledPitchShifter.csd
; Author: Iain McCurdy. Licence: GPL-3.0 or LGPL-2.1 (CsoundQt examples), used here under LGPL-2.1-or-later.
; Adapted for cdp-web (GUI controls → chn_k parameters; MIDI keyboard → ;@note phrase). The original GUI section is not included.

sr 		= 44100	;SAMPLE RATE
ksmps 	= 16		;NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls 	= 2		;NUMBER OF CHANNELS (2=STEREO)
0dbfs	= 1		;MAXIMUM AMPLITUDE REGARDLESS OF BIT DEPTH


giExp10	ftgen	0, 0, 129, -25, 0, 0.001, 128, 10.0	;TABLE FOR EXP SLIDER


; ---- parameters (were GUI controls): automatable in the node ----
chn_k "Wet", 1, 2, 1, 0, 1   ; Wet Signal Level
chn_k "Attack", 1, 2, 0.5, 0, 1   ; Attack Time
chn_k "Release", 1, 2, 0.5, 0, 1   ; Release Time
chn_k "Grain_Size", 1, 2, 0.39430708, 0.001, 1   ; Grain Size in Seconds (Used by Pitch Shifter)
chn_k "Feedback", 1, 2, 0.386, 0, 1   ; Feedback
chn_k "Dry", 1, 2, 0, 0, 1   ; Dry Signal Level
chn_k "Amplitude", 1, 2, 1, 0, 2   ; Output Amplitude

; Played from a MIDI keyboard in the original. These notes are played
; into it instead — edit them freely: ;@note start dur key velocity
;@note  0.10  0.35  60 96
;@note  0.50  0.35  64 100
;@note  0.90  0.35  67 104
;@note  1.30  0.35  72 110
;@note  1.80  1.40  60 90
;@note  1.80  1.40  67 90
;@note  1.80  1.40  76 90

instr	10	;GUI
	ktrig	metro	10
	if (ktrig == 1)	then

		gkdlt		chnget	"Grain_Size"
		gkfeedback	chnget	"Feedback"
		kdry			chnget	"Dry"
		gkwet		chnget	"Wet"
		katt			chnget	"Attack"
		gkatt		tablei	katt, giExp10, 1
					chnset gkatt, "Attack_Value"
		krel			chnget	"Release"
		gkrel		tablei	krel, giExp10, 1
					chnset gkrel, "Release_Value"
		gkamp		chnget	"Amplitude"
	endif

	;AUDIO INPUT
	gasigL inch 1
	gasigR inch 2
				outch 1, gasigL * kdry
				outch 2, gasigR * kdry
endin

instr	1	; PITCH SHIFTER
	ioct		octmidi

	;PITCH BEND===========================================================================================================================================================
	iSemitoneBendRange	= 2										;PITCH BEND RANGE IN SEMITONES (WILL BE DEFINED FURTHER LATER) - SUGGESTION - THIS COULD BE CONTROLLED BY AN FLTK COUNTER
	imin				= 0										;EQUILIBRIUM POSITION
	imax 		=		iSemitoneBendRange * .0833333				;MAX PITCH DISPLACEMENT (IN oct FORMAT)
	kbend		pchbend	imin, imax							;PITCH BEND VARIABLE (IN oct FORMAT)
	koct			=		ioct + kbend
	;=====================================================================================================================================================================
	
	;MIDI INPUT============================================================================================================================================================
	;OUTPUT        OPCODE  CHANNEL | CC.NUMBER | MIN | MAX
	kdlt			ctrl7	1,          1,      0,    1				;READ IN MIDI CONTROLLER
	ktrig		changed	kdlt									;IF THE VARIABLE 'kptr' CHANGES FROM ITS PREVIOUS VALUE,
															;I.E. IF THE MIDI SLIDER IS MOVED THEN THE VARIABLE ktrig WILL ASSUME THE VALUE '1', OTHERWISE IT WILL BE ZERO.
	kdlt			scale	kdlt, 1, 0.001							;RESCALE VARIABLE

	if ktrig = 1 then
				chnset kdlt, "Grain_Size";UPDATE WIDGET WHEN A TRIGGER IS RECEIVED
	endif
	;======================================================================================================================================================================

	;SET UP FUNCTION TO MODULATE DELAY TIME VARIABLE AND ENVELOPING FUNCTION=============================================================================================== 
	iporttime		=		0.1									;PORTAMENTO TIME
	kporttime		linseg	0,0.001,iporttime,1,iporttime				;CREATE A RAMPING UP FUNCTION THAT WILL BE USED FOR PORTAMENTO TIME
	kdlt			portk	gkdlt, kporttime						;APPLY PORTAMENTO
	adlt			interp	kdlt									;CREATE AN INTEROLATED A-RATE VERSION OF K-RATE VARIABLE
	kratio		=		cpsoct(koct)/cpsoct(8)					;RATIO OF NEW FREQ TO A DECLARED BASE FREQUENCY (MIDDLE C)
	krate		=		(kratio-1)/kdlt						;SUBTRACT 1/1 SPEED	
	aphase1		phasor	-krate								;MOVING PHASE 1-0
	aphase2		phasor	-krate, 0.5							;MOVING PHASE 1-0 - PHASE OFFSET BY 180 DEGREES (.5 RADIANS)	
	agate1		tablei	aphase1, 1, 1, 0, 1						;WINDOW FUNC =HALF SINE
	agate2		tablei	aphase2, 1, 1, 0, 1						;WINDOW FUNC =HALF SINE
	;======================================================================================================================================================================
	
	;LEFT CHANNEL===========================================================================================================================================================
	aignore		delayr	1									;ALLOC DELAY LINE
	adelsig1		deltap3	aphase1 * adlt							;VARIABLE TAP
	aGatedSig1	=		adelsig1 * agate1						;GATE 1ST SIGNAL
				delayw	gasigL + (aGatedSig1 * gkfeedback)			; WRITE AUDIO TO THE BEGINNING OF THE DELAY BUFFER
	
	aignore		delayr	1									;ALLOC DELAY LINE
	adelsig2		deltap3	aphase2 * adlt							;VARIABLE TAP
	aGatedSig2	=		adelsig2 * agate2						;GATE 2ND SIGNAL
				delayw	gasigL + (aGatedSig2 * gkfeedback)			;WRITE AUDIO TO THE BEGINNING OF THE DELAY BUFFER
	
	aGatedMixL	=		(aGatedSig1 + aGatedSig2) * .5			;MIX AND ATTENUATE
	;=======================================================================================================================================================================

	;RIGHT CHANNEL==========================================================================================================================================================
	aignore		delayr	1									;ALLOC DELAY LINE
	adelsig3		deltap3	aphase1 * adlt							;VARIABLE TAP
	aGatedSig3	=		adelsig3 * agate1						;GATE 1ST SIGNAL
				delayw	gasigR + (aGatedSig3 * gkfeedback)			; WRITE AUDIO TO THE BEGINNING OF THE DELAY BUFFER
	
	aignore		delayr	1									;ALLOC DELAY LINE
	adelsig4		deltap3	aphase2 * adlt							;VARIABLE TAP
	aGatedSig4	=		adelsig4 * agate2						;GATE 2ND SIGNAL
				delayw	gasigR + (aGatedSig4 * gkfeedback)			;WRITE AUDIO TO THE BEGINNING OF THE DELAY BUFFER
	
	aGatedMixR	=		(aGatedSig3 + aGatedSig4) * .5			;MIX AND ATTENUATE
	;=======================================================================================================================================================================

	iatt			init	i(gkatt)									;CONVERT ATTACK AND RELEASE CONTROLS TO I-RATE AND MAKE AVAILABLE AT I-TIME BY USING INIT
	irel			init	i(gkrel)       							;CONVERT ATTACK AND RELEASE CONTROLS TO I-RATE AND MAKE AVAILABLE AT I-TIME BY USING INIT
	
	kenv			expsegr	0.001, iatt, 1, irel, 0.001				;AMPLITUDE ENVELOPE IS CREATED
				outch 1, aGatedMixL * kenv * gkwet * gkamp
				outch 2, aGatedMixR * kenv *gkwet * gkamp
endin
</CsInstruments>
<CsScore>
f 1 0 1025 9 0.5 1 0	;HALF SINE  WINDOW FUNCTION USED FOR AMPLITUDE ENVELOPING

;INSTR | START | DURATION
i 10		0	   3600	;GUI AND AUDIO INPUTS
</CsScore>
</CsoundSynthesizer>
