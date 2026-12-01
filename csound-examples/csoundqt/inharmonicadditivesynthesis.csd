<CsoundSynthesizer>
<CsOptions>

</CsOptions>
<CsInstruments>
; Inharmonic Additive Synthesis — CsoundQt examples: McCurdy Collection/AdditiveSynthesis/InharmonicAdditiveSynthesis.csd
; Author: Iain McCurdy. Licence: GPL-3.0 or LGPL-2.1 (CsoundQt examples), used here under LGPL-2.1-or-later.
; Adapted for cdp-web (GUI controls → chn_k parameters; init-time chnset values → parameter defaults). The original GUI section is not included.

sr		= 48000		;SAMPLE RATE
ksmps	= 64			;NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE (MAY NEED TO BE LOW WHEN WORKING WITH SHORT DELAY TIMES DEFINED INITIALLY AT KRATE)
nchnls	= 2			;NUMBER OF CHANNELS (2=STEREO)
0dbfs	= 1			;MAXIMUM SOUND INTENSITY LEVEL REGARDLESS OF BIT DEPTH

gisine		ftgen	0, 0, 4096, 10, 1				;A SINE WAVE
giExp10000	ftgen	0, 0, 129, -25, 0, 20, 128, 10000	;TABLE FOR EXP SLIDER


; ---- parameters (were GUI controls): automatable in the node ----
chn_k "Fund_Freq", 1, 2, 0.4962345, 0, 1   ; Fundamental (Hertz)
chn_k "Amplitude", 1, 2, 0.3, 0, 1   ; Global Amplitude
; @group Part Amp 1–10
chn_k "PartAmp1", 1, 2, 0.05, 0, 1   ; PartAmp1
chn_k "PartAmp2", 1, 2, 0.1, 0, 1   ; PartAmp2
chn_k "PartAmp3", 1, 2, 0.23, 0, 1   ; PartAmp3
chn_k "PartAmp4", 1, 2, 1, 0, 1   ; PartAmp4
chn_k "PartAmp5", 1, 2, 0.2, 0, 1   ; PartAmp5
chn_k "PartAmp6", 1, 2, 0.18, 0, 1   ; PartAmp6
chn_k "PartAmp7", 1, 2, 0.1, 0, 1   ; PartAmp7
chn_k "PartAmp8", 1, 2, 0.067, 0, 1   ; PartAmp8
chn_k "PartAmp9", 1, 2, 0.05, 0, 1   ; PartAmp9
chn_k "PartAmp10", 1, 2, 0.3, 0, 1   ; PartAmp10
; @group Attack 1–10
chn_k "Attack1", 1, 2, 0.003, 0.0001, 8   ; Attack
chn_k "Attack2", 1, 2, 0.003, 0.0001, 8   ; Attack
chn_k "Attack4", 1, 2, 0.003, 0.0001, 8   ; Attack
chn_k "Attack3", 1, 2, 0.003, 0.0001, 8   ; Attack
chn_k "Attack7", 1, 2, 0.003, 0.0001, 8   ; Attack7
chn_k "Attack8", 1, 2, 0.003, 0.0001, 8   ; Attack8
chn_k "Attack6", 1, 2, 0.003, 0.0001, 8   ; Attack6
chn_k "Attack5", 1, 2, 0.003, 0.0001, 8   ; Attack
chn_k "Attack10", 1, 2, 0.003, 0.0001, 8   ; Attack10
chn_k "Attack9", 1, 2, 0.003, 0.0001, 8   ; Attack9
; @group Ratio 1–10
chn_k "Ratio9", 1, 2, 11.0343, 0.125, 15   ; Ratio9
chn_k "Ratio10", 1, 2, 12.0252, 0.125, 15   ; Ratio10
chn_k "Ratio5", 1, 2, 4.01602, 0.125, 15   ; Ratio
chn_k "Ratio6", 1, 2, 5.18078, 0.125, 15   ; Ratio6
chn_k "Ratio8", 1, 2, 7.75515, 0.125, 15   ; Ratio8
chn_k "Ratio7", 1, 2, 6.43707, 0.125, 15   ; Ratio7
chn_k "Ratio3", 1, 2, 2, 0.125, 15   ; Ratio
chn_k "Ratio4", 1, 2, 2.93135, 0.125, 15   ; Ratio
chn_k "Ratio2", 1, 2, 1.23112, 0.125, 15   ; Ratio
chn_k "Ratio1", 1, 2, 0.622426, 0.125, 15   ; Ratio
; @group Release 1–10
chn_k "Release9", 1, 2, 0.01, 0.001, 8   ; Release9
chn_k "Release10", 1, 2, 0.005, 0.001, 8   ; Release10
chn_k "Release5", 1, 2, 0.25, 0.001, 8   ; Release
chn_k "Release6", 1, 2, 0.1, 0.001, 8   ; Release6
chn_k "Release8", 1, 2, 0.02, 0.001, 8   ; Release8
chn_k "Release7", 1, 2, 0.04, 0.001, 8   ; Release7
chn_k "Release3", 1, 2, 0.5, 0.001, 8   ; Release
chn_k "Release4", 1, 2, 0.32, 0.001, 8   ; Release
chn_k "Release2", 1, 2, 0.4, 0.001, 8   ; Release
chn_k "Release1", 1, 2, 0.3, 0.001, 8   ; Release
; @group Decay 1–10
chn_k "Decay1", 1, 2, 4.5, 0.001, 30   ; Decay
chn_k "Decay2", 1, 2, 7.22, 0.001, 30   ; Decay
chn_k "Decay4", 1, 2, 9.42, 0.001, 30   ; Decay
chn_k "Decay3", 1, 2, 9.26, 0.001, 30   ; Decay
chn_k "Decay7", 1, 2, 4.5, 0.001, 30   ; Decay7
chn_k "Decay8", 1, 2, 2.22, 0.001, 30   ; Decay8
chn_k "Decay6", 1, 2, 4.98, 0.001, 30   ; Decay6
chn_k "Decay5", 1, 2, 8.7, 0.001, 30   ; Decay
chn_k "Decay10", 1, 2, 1.34, 0.001, 30   ; Decay10
chn_k "Decay9", 1, 2, 2.42, 0.001, 30   ; Decay9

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

		gkratio1		chnget	"Ratio1"
		gkratio2		chnget	"Ratio2"
		gkratio3		chnget	"Ratio3"
		gkratio4		chnget	"Ratio4"
		gkratio5		chnget	"Ratio5"
		gkratio6		chnget	"Ratio6"
		gkratio7		chnget	"Ratio7"
		gkratio8		chnget	"Ratio8"
		gkratio9		chnget	"Ratio9"
		gkratio10		chnget	"Ratio10"

		gkampatt1		chnget	"Attack1"
		gkampatt2		chnget	"Attack2"
		gkampatt3		chnget	"Attack3"
		gkampatt4		chnget	"Attack4"
		gkampatt5		chnget	"Attack5"
		gkampatt6		chnget	"Attack6"
		gkampatt7		chnget	"Attack7"
		gkampatt8		chnget	"Attack8"
		gkampatt9		chnget	"Attack9"
		gkampatt10	chnget	"Attack10"

		gkampdec1		chnget	"Decay1"
		gkampdec2		chnget	"Decay2"
		gkampdec3  	chnget	"Decay3"
		gkampdec4		chnget	"Decay4"
		gkampdec5		chnget	"Decay5"
		gkampdec6		chnget	"Decay6"
		gkampdec7		chnget	"Decay7"
		gkampdec8		chnget	"Decay8"
		gkampdec9		chnget	"Decay9"
		gkampdec10	chnget	"Decay10"

		gkamprel1		chnget	"Release1"
		gkamprel2		chnget	"Release2"
		gkamprel3		chnget	"Release3"
		gkamprel4		chnget	"Release4"
		gkamprel5		chnget	"Release5"
		gkamprel6		chnget	"Release6"
		gkamprel7		chnget	"Release7"
		gkamprel8		chnget	"Release8"
		gkamprel9		chnget	"Release9"
		gkamprel10	chnget	"Release10"
	endif
endin

instr 	1	;SYNTHESIS INSTRUMENT
	if p4!=0 then														;MIDI
		ioct		= p4													;READ OCT VALUE FROM MIDI INPUT
		iamp		= p5													;READ IN A NOTE VELOCITY VALUE FROM THE MIDI INPUT
		kamp = iamp * gkamp												;SET kamp TO MIDI KEY VELOCITY MULTIPLIED BY FLTK SLIDER VALUE gkamp

		;PITCH BEND===========================================================================================================================================================
		iSemitoneBendRange	= 2											;PITCH BEND RANGE IN SEMITONES (WILL BE DEFINED FURTHER LATER) - SUGGESTION - THIS COULD BE CONTROLLED BY AN FLTK COUNTER
		imin				= 0											;EQUILIBRIUM POSITION
		imax				= iSemitoneBendRange * .0833333					;MAX PITCH DISPLACEMENT (IN oct FORMAT)
		kbend			pchbend	imin, imax							;PITCH BEND VARIABLE (IN oct FORMAT)
		kfund			= cpsoct	(ioct + kbend)
		;=====================================================================================================================================================================
	else	
		iporttime		= 0.05											;PORTAMENTO TIME VARIABLE
		kporttime		linseg	0,0.001,iporttime,1,iporttime					;CREATE A RAMPING UP FUNCTION TO REPRESENT PORTAMENTO TIME
		kfund		portk	gkfund, kporttime							;APPLY PORTAMENTO SMOOTHING
		kamp			portk	gkamp, kporttime							;APPLY PORTAMENTO SMOOTHING
	endif

	;AMPLITUDE ENVELOPES (WITH MIDI RELEASE SEGMENT)
	aenv1		expsegr	.001, i(gkampatt1), 1.001, i(gkampdec1), .001, i(gkamprel1), .001
	aenv2		expsegr	.001, i(gkampatt2), 1.001, i(gkampdec2), .001, i(gkamprel2), .001
	aenv3		expsegr	.001, i(gkampatt3), 1.001, i(gkampdec3), .001, i(gkamprel3), .001
	aenv4		expsegr	.001, i(gkampatt4), 1.001, i(gkampdec4), .001, i(gkamprel4), .001
	aenv5		expsegr	.001, i(gkampatt5), 1.001, i(gkampdec5), .001, i(gkamprel5), .001
	aenv6		expsegr	.001, i(gkampatt6), 1.001, i(gkampdec6), .001, i(gkamprel6), .001
	aenv7		expsegr	.001, i(gkampatt7), 1.001, i(gkampdec7), .001, i(gkamprel7), .001
	aenv8		expsegr	.001, i(gkampatt8), 1.001, i(gkampdec8), .001, i(gkamprel8), .001
	aenv9		expsegr	.001, i(gkampatt9), 1.001, i(gkampdec9), .001, i(gkamprel9), .001
	aenv10		expsegr	.001, i(gkampatt10),1.001, i(gkampdec10),.001, i(gkamprel10), .001
	
	;SEPARATE OSCILLATORS CREATE EACH OF THE PARTIALS (NOTE THAT FLTK VERTICAL SLIDERS ARE INVERTED TO ALLOW MINIMUM VALUES TO BE LOWEST ON THE SCREEN)
	;OUTPUT		OPCODE	AMPLITUDE	                      	  | FREQUENCY    | FUNCTION_TABLE
	apart1		oscili	kamp*(aenv1  - 0.001) * gkPartAmp1,  kfund*gkratio1, 	gisine
	apart2		oscili	kamp*(aenv2  - 0.001) * gkPartAmp2,  kfund*gkratio2, 	gisine
	apart3		oscili	kamp*(aenv3  - 0.001) * gkPartAmp3,  kfund*gkratio3, 	gisine
	apart4		oscili	kamp*(aenv4  - 0.001) * gkPartAmp4,  kfund*gkratio4, 	gisine
	apart5		oscili	kamp*(aenv5  - 0.001) * gkPartAmp5,  kfund*gkratio5, 	gisine
	apart6		oscili	kamp*(aenv6  - 0.001) * gkPartAmp6,  kfund*gkratio6, 	gisine
	apart7		oscili	kamp*(aenv7  - 0.001) * gkPartAmp7,  kfund*gkratio7, 	gisine
	apart8		oscili	kamp*(aenv8  - 0.001) * gkPartAmp8,  kfund*gkratio8, 	gisine
	apart9		oscili	kamp*(aenv9  - 0.001) * gkPartAmp9,  kfund*gkratio9, 	gisine
	apart10      	oscili	kamp*(aenv10 - 0.001) * gkPartAmp10, kfund*gkratio10, 	gisine
	                                                          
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
				
				outch 1, amix
				outch 2, amix ;SEND MIXED SIGNAL TO THE OUTPUTS
endin

instr 	3	;INIT
		;cdp-web: chnset .05, "PartAmp1"   ; (now this parameter's default)
		;cdp-web: chnset .1, "PartAmp2"   ; (now this parameter's default)
		;cdp-web: chnset .23, "PartAmp3"   ; (now this parameter's default)
		;cdp-web: chnset 1.0, "PartAmp4"   ; (now this parameter's default)
		;cdp-web: chnset .2, "PartAmp5"   ; (now this parameter's default)
		;cdp-web: chnset .18, "PartAmp6"   ; (now this parameter's default)
		;cdp-web: chnset .1, "PartAmp7"   ; (now this parameter's default)
		;cdp-web: chnset .067, "PartAmp8"   ; (now this parameter's default)
		;cdp-web: chnset .05, "PartAmp9"   ; (now this parameter's default)
		;cdp-web: chnset .3, "PartAmp10"   ; (now this parameter's default)
		chnset 272/437, "Ratio1"
		chnset 538/437, "Ratio2"
		chnset 874/437, "Ratio3"
		chnset 1281/437, "Ratio4"
		chnset 1755/437, "Ratio5"
		chnset 2264/437, "Ratio6"
		chnset 2813/437, "Ratio7"
		chnset 3389/437, "Ratio8"
		chnset 4822/437, "Ratio9"
		chnset 5255/437, "Ratio10"
		;cdp-web: chnset .003, "Attack1"   ; (now this parameter's default)
		;cdp-web: chnset .003, "Attack2"   ; (now this parameter's default)
		;cdp-web: chnset .003, "Attack3"   ; (now this parameter's default)
		;cdp-web: chnset .003, "Attack4"   ; (now this parameter's default)
		;cdp-web: chnset .003, "Attack5"   ; (now this parameter's default)
		;cdp-web: chnset .003, "Attack6"   ; (now this parameter's default)
		;cdp-web: chnset .003, "Attack7"   ; (now this parameter's default)
		;cdp-web: chnset .003, "Attack8"   ; (now this parameter's default)
		;cdp-web: chnset .003, "Attack9"   ; (now this parameter's default)
		;cdp-web: chnset .003, "Attack10"   ; (now this parameter's default)
		;cdp-web: chnset 4.5, "Decay1"   ; (now this parameter's default)
		;cdp-web: chnset 7.22, "Decay2"   ; (now this parameter's default)
		;cdp-web: chnset 9.26, "Decay3"   ; (now this parameter's default)
		;cdp-web: chnset 9.42, "Decay4"   ; (now this parameter's default)
		;cdp-web: chnset 8.7, "Decay5"   ; (now this parameter's default)
		;cdp-web: chnset 4.98, "Decay6"   ; (now this parameter's default)
		;cdp-web: chnset 4.5, "Decay7"   ; (now this parameter's default)
		;cdp-web: chnset 2.22, "Decay8"   ; (now this parameter's default)
		;cdp-web: chnset 2.42, "Decay9"   ; (now this parameter's default)
		;cdp-web: chnset 1.34, "Decay10"   ; (now this parameter's default)
		;cdp-web: chnset .3, "Release1"   ; (now this parameter's default)
		;cdp-web: chnset .4, "Release2"   ; (now this parameter's default)
		;cdp-web: chnset .5, "Release3"   ; (now this parameter's default)
		;cdp-web: chnset .32, "Release4"   ; (now this parameter's default)
		;cdp-web: chnset .25, "Release5"   ; (now this parameter's default)
		;cdp-web: chnset .1, "Release6"   ; (now this parameter's default)
		;cdp-web: chnset .04, "Release7"   ; (now this parameter's default)
		;cdp-web: chnset .02, "Release8"   ; (now this parameter's default)
		;cdp-web: chnset .01, "Release9"   ; (now this parameter's default)
		;cdp-web: chnset .005, "Release10"   ; (now this parameter's default)
		;cdp-web: chnset 0.4962345, "Fund_Freq";437 Hz   ; (now this parameter's default)
		;cdp-web: chnset 0.3, "Amplitude"   ; (now this parameter's default)
endin
</CsInstruments>
<CsScore>
i 10 0 3600	;GUI
i 3 0 0		;INIT
; (was the "ON : GUI OFF : MIDI" button)
i 1 0.1 -1
</CsScore>
</CsoundSynthesizer>
