<CsoundSynthesizer>
<CsOptions>

</CsOptions>
<CsInstruments>
; Harmonic Additive Synthesis1 — CsoundQt examples: McCurdy Collection/AdditiveSynthesis/HarmonicAdditiveSynthesis1.csd
; Author: Iain McCurdy. Licence: GPL-3.0 or LGPL-2.1 (CsoundQt examples), used here under LGPL-2.1-or-later.
; Adapted for cdp-web (GUI controls → chn_k parameters; init-time chnset values → parameter defaults). The original GUI section is not included.

sr		= 48000		;SAMPLE RATE
ksmps	= 64			;NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls	= 2			;NUMBER OF CHANNELS (2=STEREO)
0dbfs	= 1			;MAXIMUM SOUND INTENSITY LEVEL REGARDLESS OF BIT DEPTH


gisine		ftgen	0, 0, 4096, 10, 1				;A SINE WAVE
giExp10000	ftgen	0, 0, 129, -25, 0, 20, 128, 10000	;TABLE FOR EXP SLIDER


; ---- parameters (were GUI controls): automatable in the node ----
chn_k "Fund_Freq", 1, 2, 0.18181818, 0, 1   ; Fundamental (Hertz)
chn_k "Amplitude", 1, 2, 0.31671554, 0, 1   ; Global Amplitude
chn_k "Warp", 1, 2, 1, 0, 2   ; Warp Partial Spacings
chn_k "Rnd", 1, 2, 0, 0, 1   ; Partial Spacings Random Factor
; @group Part Amp 1–10
chn_k "PartAmp1", 1, 2, 0.47760938, 0, 1   ; 1 2 3 4 5 6 7 8 9 10
chn_k "PartAmp2", 1, 2, 0.46315625, 0, 1   ; 1 2 3 4 5 6 7 8 9 10
chn_k "PartAmp3", 1, 2, 0.4264375, 0, 1   ; PartAmp3
chn_k "PartAmp4", 1, 2, 0.416, 0, 1   ; PartAmp4
chn_k "PartAmp5", 1, 2, 0.768, 0, 1   ; PartAmp5
chn_k "PartAmp6", 1, 2, 0.28, 0, 1   ; PartAmp6
chn_k "PartAmp7", 1, 2, 0.836, 0, 1   ; PartAmp7
chn_k "PartAmp8", 1, 2, 0, 0, 1   ; PartAmp8
chn_k "PartAmp9", 1, 2, 0.796, 0, 1   ; PartAmp9
chn_k "PartAmp10", 1, 2, 0.47760938, 0, 1   ; PartAmp10

instr	10	;GUI
	ktrig	metro	10
	if (ktrig == 1)	then
		gkPartAmp1	chnget	"PartAmp1"
		gkPartAmp2	chnget	"PartAmp2"
		gkPartAmp3	chnget	"PartAmp3"
		gkPartAmp4	chnget	"PartAmp4"
		gkPartAmp5	chnget	"PartAmp5"
		gkPartAmp6	chnget	"PartAmp6"
		gkPartAmp7	chnget	"PartAmp7"
		gkPartAmp8	chnget	"PartAmp8"
		gkPartAmp9	chnget	"PartAmp9"
		gkPartAmp10	chnget	"PartAmp10"
		gkfund		chnget	"Fund_Freq"
		gkfund		tablei	gkfund, giExp10000, 1
					chnset gkfund, "Fund_Freq_Value"
		gkamp		chnget	"Amplitude"
		gkwarp		chnget	"Warp"
		gkrnd		chnget	"Rnd"
	endif
endin

instr	2	;PARTIAL SPACINGS RANDOM FACTORS (ALWAYS ON)
	irnd1	gauss	1	;RANDOM FACTORS
	irnd2	gauss	1	;RANDOM FACTORS
	irnd3	gauss	1	;RANDOM FACTORS
	irnd4	gauss	1	;RANDOM FACTORS
	irnd5	gauss	1	;RANDOM FACTORS
	irnd6	gauss	1	;RANDOM FACTORS
	irnd7	gauss	1	;RANDOM FACTORS
	irnd8	gauss	1	;RANDOM FACTORS
	irnd9	gauss	1	;RANDOM FACTORS
	irnd10	gauss	1	;RANDOM FACTORS

	gkrnd1	=	1+(irnd1*gkrnd) 
	gkrnd2	=	1+(irnd2*gkrnd) 
	gkrnd3	=	1+(irnd3*gkrnd) 
	gkrnd4	=	1+(irnd4*gkrnd) 
	gkrnd5	=	1+(irnd5*gkrnd) 
	gkrnd6	=	1+(irnd6*gkrnd) 
	gkrnd7	=	1+(irnd7*gkrnd) 
	gkrnd8	=	1+(irnd8*gkrnd) 
	gkrnd9	=	1+(irnd9*gkrnd) 
	gkrnd10	=	1+(irnd10*gkrnd) 
endin

instr	1	;SYNTHESIS INSTRUMENT
	if p4!=0 then											;MIDI
		ioct			= p4									;READ OCT VALUE FROM MIDI INPUT
		iamp			= p5 * 0.5							;READ IN A NOTE VELOCITY VALUE FROM THE MIDI INPUT
		kamp			= iamp * gkamp							;SET kamp TO MIDI KEY VELOCITY MULTIPLIED BY SLIDER VALUE gkamp

		;PITCH BEND===========================================================================================================================================================
		iSemitoneBendRange = 2								;PITCH BEND RANGE IN SEMITONES (WILL BE DEFINED FURTHER LATER) - SUGGESTION - THIS COULD BE CONTROLLED BY A COUNTER
		imin			= 0									;EQUILIBRIUM POSITION
		imax			= iSemitoneBendRange * .0833333			;MAX PITCH DISPLACEMENT (IN oct FORMAT)
		kbend		pchbend	imin, imax					;PITCH BEND VARIABLE (IN oct FORMAT)
		kfund		=	cpsoct(ioct + kbend)
		;=====================================================================================================================================================================
	else													;GUI
		iporttime		=	0.05								;PORTAMENTO TIME VARIABLE
		kporttime		linseg	0,0.001,iporttime,1,iporttime		;CREATE A RAMPING UP FUNCTION TO REPRESENT PORTAMENTO TIME
		kfund		portk	gkfund, kporttime				;APPLY PORTAMENTO SMOOTHING
		kamp			portk	gkamp, kporttime				;APPLY PORTAMENTO SMOOTHING
	endif

	;SEPARATE OSCILLATORS CREATE EACH OF THE PARTIALS. EACH PARTIAL FOLLOWS THE HARMONIC SERIES 
	;OUTPUT		OPCODE	AMPLITUDE             | FREQUENCY                  	    | FUNCTION_TABLE
	apart1		oscili	kamp*gkPartAmp1,   kfund * gkrnd1, 		             gisine			;FUNDEMENTAL
	apart2		oscili	kamp*gkPartAmp2,  (kfund+(kfund*gkwarp))   * gkrnd2, 	   gisine			;1ST HARMONIC
	apart3		oscili	kamp*gkPartAmp3,  (kfund+(kfund*2*gkwarp)) * gkrnd3,      gisine       	;2ND HARMONIC
	apart4		oscili	kamp*gkPartAmp4,  (kfund+(kfund*3*gkwarp)) * gkrnd4,      gisine       	;3RD HARMONIC
	apart5		oscili	kamp*gkPartAmp5,  (kfund+(kfund*4*gkwarp)) * gkrnd5,      gisine       	;4TH HARMONIC
	apart6		oscili	kamp*gkPartAmp6,  (kfund+(kfund*5*gkwarp)) * gkrnd6,      gisine       	;5TH HARMONIC
	apart7		oscili	kamp*gkPartAmp7,  (kfund+(kfund*6*gkwarp)) * gkrnd7,      gisine       	;6TH HARMONIC
	apart8		oscili	kamp*gkPartAmp8,  (kfund+(kfund*7*gkwarp)) * gkrnd8,      gisine       	;7TH HARMONIC
	apart9		oscili	kamp*gkPartAmp9,  (kfund+(kfund*8*gkwarp)) * gkrnd9,      gisine       	;8TH HARMONIC
	apart10      	oscili	kamp*gkPartAmp10, (kfund+(kfund*9*gkwarp)) * gkrnd10,     gisine       	;9TH HARMONIC
	
	;SUM THE 10 OSCILLATORS:
	amix			sum		apart1,\
						apart2,\
						apart3,\
						apart4,\
						apart5,\
						apart6,\
						apart7,\
						apart8,\
						apart9,\
						apart10
	aenv			linsegr	0,0.01,1,0.1,0				;CREATE AN AMPLITUDE ENVELOPE WITH 'ANTI CLICK' ATTACK AND A RELEASE SEGMENT 
				outch 1, amix*aenv
				outch 2, amix*aenv ;SEND MIXED SIGNAL MULTIPLIED BY THE AMPLITUDE ENVELOPE TO THE OUTPUTS
endin

instr	4	;SET WARP SLIDER TO '1'
	;cdp-web: chnset 1, "Warp"   ; (now this parameter's default)
endin
</CsInstruments>
<CsScore>
i 2 0 3600	;PARTIAL SPACINGS RANDOM FACTORS INSTRUMENTS PLAY A NOTE FOR 1 HOUR (AND KEEPS PERFORMANCE GOING)
i 10 0 3600	;GUI
; (was the "ON : GUI OFF : MIDI" button)
i 1 0.1 -1
</CsScore>
</CsoundSynthesizer>
