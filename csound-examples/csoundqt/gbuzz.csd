<CsoundSynthesizer>
<CsOptions>

</CsOptions>
<CsInstruments>
; gbuzz — CsoundQt examples: McCurdy Collection/SoundGenerators/gbuzz.csd
; Author: Iain McCurdy. Licence: GPL-3.0 or LGPL-2.1 (CsoundQt examples), used here under LGPL-2.1-or-later.
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

sr		= 44100		;SAMPLE RATE
ksmps	= 16			;NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls	= 2			;NUMBER OF CHANNELS (2=STEREO)
0dbfs	= 1			;MAXIMUM SOUND INTENSITY LEVEL REGARDLESS OF BIT DEPTH


gicos	ftgen	0, 0, 65536, 9, 1, 1, 90				;FUNCTION TABLE THAT STORES A SINGLE CYCLE OF A COSINE WAVE
giExp1	ftgen	0, 0, 129, -25, 0, 1.0, 128, 2000.0	;TABLE FOR EXP SLIDER


; ---- parameters (were GUI controls): automatable in the node ----
chn_k "Amplitude", 1, 2, 0.284, 0, 1   ; Amplitude
chn_k "AmpMult", 1, 2, 0, 0, 2   ; Amplitude Multiplier CC#1
chn_k "LowestHarm", 1, 1, 5, 1, 100   ; Lowest Harmonic :
chn_k "Frequency", 1, 2, 0.51, 0, 1   ; Oscillator Frequency
chn_k "Harmonics", 1, 1, 9, 1, 100   ; No. of Harmonics :

instr	10	;GUI
	gkamp	chnget	"Amplitude"
	kfreq	chnget	"Frequency"
	gkfreq	tablei	kfreq, giExp1, 1
			chnset gkfreq, "Frequency_Value"
	gkmul	chnget	"AmpMult"
	gklh		chnget	"LowestHarm"
	gkharm	chnget	"Harmonics"
endin

instr	1	;MIDI INPUT INSTRUMENT
	icps		cpsmidi										;READ CYCLES PER SECOND VALUE FROM MIDI INPUT
	iamp		ampmidi	1									;READ IN A NOTE VELOCITY VALUE FROM THE MIDI INPUT
	kamp		=		iamp * gkamp

	;PITCH BEND===========================================================================================================================================================
	iSemitoneBendRange=	2									;PITCH BEND RANGE IN SEMITONES
	imin		=		0									;EQUILIBRIUM POSITION
	imax		=		iSemitoneBendRange * .0833333				;MAX PITCH DISPLACEMENT (IN oct FORMAT)
	kbend	pchbend	imin, imax							;PITCH BEND VARIABLE (IN oct FORMAT)
	koct		=		octcps(icps)
	kfreq	=		cpsoct(koct + kbend)
	;=====================================================================================================================================================================

	iporttime	=		0.05									;PORTAMENTO TIME VARIABLE
	kporttime	linseg	0,0.001,iporttime,1,iporttime				;CREATE A RAMPING UP FUNCTION TO REPRESENT PORTAMENTO TIME
	kmulp	portk	gkmul, kporttime						;APPLY PORTAMENTO SMOOTHING

	;OUTPUT	OPCODE	AMPLITUDE | FREQUENCY | NO.OF_HARMONICS | LOWEST_HARMONIC | POWER | FUNCTION_TABLE
	asig		gbuzz 	kamp,        kfreq,        gkharm,            gklh,       kmulp,       gicos
	aenv		linsegr	0,0.01,1,0.01,0						;ANTI-CLICK ENVELOPE
			outch 1, asig * aenv
			outch 2, asig * aenv ;SEND AUDIO OUTPUT TO THE SPEAKERS
endin

instr	2	;GUZZ INSTRUMENT
	iporttime	=		0.05									;PORTAMENTO TIME VARIABLE
	kporttime	linseg	0,0.001,iporttime,1,iporttime				;CREATE A RAMPING UP FUNCTION TO REPRESENT PORTAMENTO TIME
	kmul		portk	gkmul, kporttime						;APPLY PORTAMENTO SMOOTHING

	;OUTPUT	OPCODE	AMPLITUDE | FREQUENCY | NO.OF_HARMONICS | LOWEST_HARMONIC | POWER | FUNCTION_TABLE
	asig		gbuzz 	gkamp,        gkfreq,        gkharm,            gklh,       kmul,       gicos
	aenv		linsegr	0,0.01,1,0.01,0						;ANTI-CLICK ENVELOPE
			outch 1, asig * aenv
			outch 2, asig * aenv ;SEND AUDIO OUTPUT TO THE SPEAKERS
endin
</CsInstruments>
<CsScore>
;INSTR | START | DURATION
i 10		0.0	   3600	;GUI
; (was the "ON / OFF (MIDI)" button)
i 2 0.1 -1
</CsScore>
</CsoundSynthesizer>
