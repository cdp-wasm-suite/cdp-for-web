<CsoundSynthesizer>
<CsOptions>

</CsOptions>
<CsInstruments>
; buzz — CsoundQt examples: McCurdy Collection/SoundGenerators/buzz.csd
; Author: Iain McCurdy. Licence: GPL-3.0 or LGPL-2.1 (CsoundQt examples), used here under LGPL-2.1-or-later.
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

sr		= 44100		;SAMPLE RATE
ksmps	= 32			;NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls	= 2			;NUMBER OF CHANNELS (2=STEREO)
0dbfs	= 1			;MAXIMUM SOUND INTENSITY LEVEL REGARDLESS OF BIT DEPTH


gisine	ftgen	0, 0, 4096, 10, 1					;FUNCTION TABLE THAT STORES A SINGLE CYCLE OF A SINE WAVE
giExp1	ftgen	0, 0, 129, -25, 0, 1.0, 128, 5000.0	;TABLE FOR EXP SLIDER


; ---- parameters (were GUI controls): automatable in the node ----
chn_k "Amplitude", 1, 2, 0.492, 0, 1   ; Amplitude
chn_k "Frequency", 1, 2, 0.568, 0, 1   ; Oscillator Frequency
chn_k "Harmonics", 1, 1, 1, 1, 80   ; No. of Harmonics CC#1 :

instr	10	;GUI
	gkamp		chnget	"Amplitude"
	kfreq		chnget	"Frequency"
	gkfreq		tablei	kfreq, giExp1, 1
				chnset gkfreq, "Frequency_Value"
	gkharm		chnget	"Harmonics"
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

	;OUTPUT	OPCODE	AMPLITUDE | FREQUENCY | NO.OF HARMONICS | FUNCTION_TABLE
	asig		buzz		kamp,        kfreq,    int(gkharm),           gisine
	aenv		linsegr	0,0.01,1,0.01,0								;ANTI-CLICK ENVELOPE
			outch 1, asig*aenv
			outch 2, asig*aenv ;SEND AUDIO OUTPUT TO THE SPEAKERS
endin

instr	2	;BUZZ INSTRUMENT
	;OUTPUT	OPCODE	AMPLITUDE | FREQUENCY | NO.OF HARMONICS | FUNCTION_TABLE
	asig		buzz		gkamp,        gkfreq,    int(gkharm),		gisine
	aenv		linsegr	0,0.01,1,0.01,0								;ANTI-CLICK ENVELOPE
			outch 1, asig*aenv
			outch 2, asig*aenv ;SEND AUDIO OUTPUT TO THE SPEAKERS
endin
</CsInstruments>
<CsScore>
;INSTR | START | DURATION
i 10		0.0	   3600	;GUI
; (was the "ON / OFF (MIDI)" button)
i 2 0.1 -1
</CsScore>
</CsoundSynthesizer>
