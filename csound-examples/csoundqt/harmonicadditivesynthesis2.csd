<CsoundSynthesizer>
<CsOptions>

</CsOptions>
<CsInstruments>
; Harmonic Additive Synthesis2 — CsoundQt examples: McCurdy Collection/AdditiveSynthesis/HarmonicAdditiveSynthesis2.csd
; Author: Iain McCurdy. Licence: GPL-3.0 or LGPL-2.1 (CsoundQt examples), used here under LGPL-2.1-or-later.
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

sr		= 48000		;SAMPLE RATE
ksmps	= 64			;NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls	= 2			;NUMBER OF CHANNELS (2=STEREO)
0dbfs	= 1			;MAXIMUM SOUND INTENSITY LEVEL REGARDLESS OF BIT DEPTH

gisine		ftgen	0, 0, 4096, 10, 1				;A SINE WAVE
giExp10000	ftgen	0, 0, 129, -25, 0, 20, 128, 10000	;TABLE FOR EXP SLIDER


; ---- parameters (were GUI controls): automatable in the node ----
chn_k "Fund_Freq", 1, 2, 0.48235294, 0, 1   ; Fundamental (Hertz)
chn_k "Amplitude", 1, 2, 0.44705882, 0, 1   ; Global Amplitude
chn_k "Attack", 1, 2, 0.08099, 0.001, 8   ; Attack
chn_k "Att_Lev", 1, 2, 0.91, 0, 1   ; Attack Level
chn_k "Decay_1", 1, 2, 0.6, 0, 15   ; Decay 1
chn_k "Dec_Lev", 1, 2, 0.53, 0, 1   ; Decay Level
chn_k "Decay_2", 1, 2, 4.2, 0, 15   ; Decay 2
chn_k "Sustain", 1, 2, 0.53, 0, 1   ; Sustain
chn_k "Release", 1, 2, 0.1, 0, 15   ; Release
chn_k "Mod_Rate", 1, 2, 4.60077, 0.001, 20   ; Mod Rate
chn_k "Vib_Depth", 1, 2, 0.004, 0, 0.1   ; Vib Depth
chn_k "Trem_Depth", 1, 2, 0.17, 0, 0.5   ; Trem Depth
chn_k "Delay_Time", 1, 2, 0.45, 0, 3   ; Delay Time
chn_k "Rise_Time", 1, 2, 0.87, 0, 5   ; Rise Time
; @group Part Amp 1–30
chn_k "PartAmp1", 1, 2, 0.55000001, 0, 1   ; PartAmp1
chn_k "PartAmp2", 1, 2, 0.55000001, 0, 1   ; PartAmp2
chn_k "PartAmp3", 1, 2, 0.89999998, 0, 1   ; PartAmp3
chn_k "PartAmp4", 1, 2, 0.44999999, 0, 1   ; PartAmp4
chn_k "PartAmp5", 1, 2, 0.5, 0, 1   ; PartAmp5
chn_k "PartAmp6", 1, 2, 0.5, 0, 1   ; PartAmp6
chn_k "PartAmp7", 1, 2, 0.80000001, 0, 1   ; PartAmp7
chn_k "PartAmp8", 1, 2, 0.30000001, 0, 1   ; PartAmp8
chn_k "PartAmp9", 1, 2, 0.30000001, 0, 1   ; PartAmp9
chn_k "PartAmp10", 1, 2, 0.30000001, 0, 1   ; PartAmp10
chn_k "PartAmp11", 1, 2, 0.07, 0, 1   ; PartAmp11
chn_k "PartAmp12", 1, 2, 0.06, 0, 1   ; PartAmp12
chn_k "PartAmp13", 1, 2, 0.25999999, 0, 1   ; PartAmp13
chn_k "PartAmp14", 1, 2, 0.16, 0, 1   ; PartAmp14
chn_k "PartAmp15", 1, 2, 0.05, 0, 1   ; PartAmp15
chn_k "PartAmp16", 1, 2, 0.05, 0, 1   ; PartAmp16
chn_k "PartAmp17", 1, 2, 0.05, 0, 1   ; PartAmp17
chn_k "PartAmp18", 1, 2, 0.05, 0, 1   ; PartAmp18
chn_k "PartAmp19", 1, 2, 0.05, 0, 1   ; PartAmp19
chn_k "PartAmp20", 1, 2, 0.05, 0, 1   ; PartAmp20
chn_k "PartAmp21", 1, 2, 0.05, 0, 1   ; PartAmp21
chn_k "PartAmp22", 1, 2, 0.04, 0, 1   ; PartAmp22
chn_k "PartAmp23", 1, 2, 0.04, 0, 1   ; PartAmp23
chn_k "PartAmp24", 1, 2, 0.04, 0, 1   ; PartAmp24
chn_k "PartAmp25", 1, 2, 0.023, 0, 1   ; PartAmp25
chn_k "PartAmp26", 1, 2, 0.022, 0, 1   ; PartAmp26
chn_k "PartAmp27", 1, 2, 0.015, 0, 1   ; PartAmp27
chn_k "PartAmp28", 1, 2, 0.01, 0, 1   ; PartAmp28
chn_k "PartAmp29", 1, 2, 0.009, 0, 1   ; PartAmp29
chn_k "PartAmp30", 1, 2, 0.008, 0, 1   ; PartAmp30

instr	10	;GUI
	ktrig	metro	10
	if (ktrig == 1)	then

		;SLIDERS
		gkPartAmp1	chnget 	"PartAmp1"
		gkPartAmp2	chnget 	"PartAmp2"
		gkPartAmp3	chnget 	"PartAmp3"
		gkPartAmp4	chnget 	"PartAmp4"
		gkPartAmp5	chnget 	"PartAmp5"
		gkPartAmp6	chnget 	"PartAmp6"
		gkPartAmp7	chnget 	"PartAmp7"
		gkPartAmp8	chnget 	"PartAmp8"
		gkPartAmp9	chnget 	"PartAmp9"
		gkPartAmp10	chnget 	"PartAmp10"
		gkPartAmp11	chnget 	"PartAmp11"
		gkPartAmp12	chnget 	"PartAmp12"
		gkPartAmp13	chnget 	"PartAmp13"
		gkPartAmp14	chnget 	"PartAmp14"
		gkPartAmp15	chnget 	"PartAmp15"
		gkPartAmp16	chnget 	"PartAmp16"
		gkPartAmp17	chnget 	"PartAmp17"
		gkPartAmp18	chnget 	"PartAmp18"
		gkPartAmp19	chnget 	"PartAmp19"
		gkPartAmp20	chnget 	"PartAmp20"
		gkPartAmp21	chnget 	"PartAmp21"
		gkPartAmp22	chnget 	"PartAmp22"
		gkPartAmp23	chnget 	"PartAmp23"
		gkPartAmp24	chnget 	"PartAmp24"
		gkPartAmp25	chnget 	"PartAmp25"
		gkPartAmp26	chnget 	"PartAmp26"
		gkPartAmp27	chnget 	"PartAmp27"
		gkPartAmp28	chnget 	"PartAmp28"
		gkPartAmp29	chnget 	"PartAmp29"
		gkPartAmp30	chnget 	"PartAmp30"

		;SLIDERS	
		gkfund		chnget	"Fund_Freq"
		gkfund		tablei	gkfund, giExp10000, 1
					chnset gkfund, "Fund_Freq_Value"
		gkamp		chnget	"Amplitude"
	
		;KNOBS
		gkampatt		chnget	"Attack"
		gkampattlev	chnget	"Att_Lev"
		gkampdec		chnget	"Decay_1"
		gkampdeclev	chnget	"Dec_Lev"
		gkampdec2		chnget	"Decay_2"
		gkampslev		chnget	"Sustain"
		gkamprel		chnget	"Release"
 
		;KNOBS
		gkmodrate		chnget	"Mod_Rate"
		gkvibdep		chnget	"Vib_Depth"
		gktremdep		chnget	"Trem_Depth"
		gkmoddel		chnget	"Delay_Time"
		gkmodrise		chnget	"Rise_Time"
	endif
endin

instr	1	;SYNTHESIS INSTRUMENT
	if p4!=0 then														;MIDI
		ioct		= p4													;READ OCT VALUE FROM MIDI INPUT
		iamp		= p5 * 0.5											;READ IN A NOTE VELOCITY VALUE FROM THE MIDI INPUT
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

	;AMPLITUDE ENVELOPE (WITH MIDI RELEASE SEGMENT)
	aenv		linsegr	0,i(gkampatt),i(gkampattlev),i(gkampdec),i(gkampdeclev),i(gkampdec2),i(gkampslev),i(gkamprel),0
	;AMPLITUDE MODULATION (TREMOLO) AND VIBRATO
	gkTremPhase	= .5													;PHASE OF THE TREMOLO LFO WAVEFORM (IN RADIANS) WITH RESPECT TO THE PHASE OF THE VIBRATO WAVEFORM WHICH IS AT ZERO RADIANS (N.B. .5 RADIANS=180 DEGREES)
	kmodenv		linseg	0, i(gkmoddel), 0, i(gkmodrise), 1, 1, 1			;ENVELOPE WHICH ALLOWS THE MODULATION FUNCTIONS TO RISE GRADUALLY AFTER THE NOTE HAS BEGUN
	kvib			oscili	gkvibdep*kmodenv, gkmodrate, gisine				;VIBRATO LFO
	kvib			= kvib + 1											;VIBRATO FUNCTION OSCILLATES ABOUT 1
	ktrem		oscili	gktremdep*kmodenv, gkmodrate, gisine, i(gkTremPhase)	;TREMOLO LFO
	ktrem		= 1-(ktrem+gktremdep)									;TREMOLO OSCILLATES DOWN FROM A MAXIMUM VALUE OF 1
	kfund		= kfund*kvib											;APPLY VIBRATO MODULATION TO THE FUNDEMENTAL (WHICH WILL IN TURN BE PASSED ON TO EACH OF THE PARTIALS)
	kamp			= kamp*ktrem											;APPLY TREMOLO MODULATION TO THE AMPLITUDE VARIABLE THAT WILL BE APPLIED TO EACH OF THE PARTIALS
	
	;SEPARATE OSCILLATORS CREATE EACH OF THE PARTIALS
	;OUTPUT		OPCODE	AMPLITUDE	       | FREQUENCY     | FUNCTION_TABLE
	apart1		oscili	kamp*gkPartAmp1,  kfund, 		 gisine
	apart2		oscili	kamp*gkPartAmp2,  kfund+(kfund), 	 gisine
	apart3		oscili	kamp*gkPartAmp3,  kfund+(kfund*2),  gisine
	apart4		oscili	kamp*gkPartAmp4,  kfund+(kfund*3),  gisine
	apart5		oscili	kamp*gkPartAmp5,  kfund+(kfund*4),  gisine
	apart6		oscili	kamp*gkPartAmp6,  kfund+(kfund*5),  gisine
	apart7		oscili	kamp*gkPartAmp7,  kfund+(kfund*6),  gisine
	apart8		oscili	kamp*gkPartAmp8,  kfund+(kfund*7),  gisine
	apart9		oscili	kamp*gkPartAmp9,  kfund+(kfund*8),  gisine
	apart10      	oscili	kamp*gkPartAmp10, kfund+(kfund*9),  gisine
	apart11      	oscili	kamp*gkPartAmp11, kfund+(kfund*10), gisine
	apart12      	oscili	kamp*gkPartAmp12, kfund+(kfund*11), gisine
	apart13      	oscili	kamp*gkPartAmp13, kfund+(kfund*12), gisine
	apart14      	oscili	kamp*gkPartAmp14, kfund+(kfund*13), gisine
	apart15      	oscili	kamp*gkPartAmp15, kfund+(kfund*14), gisine
	apart16      	oscili	kamp*gkPartAmp16, kfund+(kfund*15), gisine
	apart17      	oscili	kamp*gkPartAmp17, kfund+(kfund*16), gisine
	apart18      	oscili	kamp*gkPartAmp18, kfund+(kfund*17), gisine
	apart19      	oscili	kamp*gkPartAmp19, kfund+(kfund*18), gisine
	apart20      	oscili	kamp*gkPartAmp20, kfund+(kfund*19), gisine
	apart21      	oscili	kamp*gkPartAmp21, kfund+(kfund*20), gisine
	apart22      	oscili	kamp*gkPartAmp22, kfund+(kfund*21), gisine
	apart23      	oscili	kamp*gkPartAmp23, kfund+(kfund*22), gisine
	apart24      	oscili	kamp*gkPartAmp24, kfund+(kfund*23), gisine
	apart25      	oscili	kamp*gkPartAmp25, kfund+(kfund*24), gisine
	apart26      	oscili	kamp*gkPartAmp26, kfund+(kfund*25), gisine
	apart27      	oscili	kamp*gkPartAmp27, kfund+(kfund*26), gisine
	apart28      	oscili	kamp*gkPartAmp28, kfund+(kfund*27), gisine
	apart29      	oscili	kamp*gkPartAmp29, kfund+(kfund*28), gisine
	apart30      	oscili	kamp*gkPartAmp30, kfund+(kfund*29), gisine
	
	;SUM THE 30 OSCILLATORS:
	amix		sum	apart1,\
				apart2,\
				apart3,\
				apart4,\
				apart5,\
				apart6,\
				apart7,\
				apart8,\
				apart9,\
				apart10,\
				apart11,\
				apart12,\
				apart13,\
				apart14,\
				apart15,\
				apart16,\
				apart17,\
				apart18,\
				apart19,\
				apart20,\
				apart21,\
				apart22,\
				apart23,\
				apart24,\
				apart25,\
				apart26,\
				apart27,\
				apart28,\
				apart29,\
				apart30
			outch 1, amix * aenv
			outch 2, amix * aenv ;SEND MIXED SIGNAL TO THE OUTPUTS aND APPLY THE AMPLITUDE ENVELOPE
endin
	
instr	3	;PRESETS
		;SEND VALUE TO WIDGET
		chnset p4, "PartAmp1"
		chnset p5, "PartAmp2"
		chnset p6, "PartAmp3"
		chnset p7, "PartAmp4"
		chnset p8, "PartAmp5"
		chnset p9, "PartAmp6"
		chnset p10, "PartAmp7"
		chnset p11, "PartAmp8"
		chnset p12, "PartAmp9"
		chnset p13, "PartAmp10"
		chnset p14, "PartAmp11"
		chnset p15, "PartAmp12"
		chnset p16, "PartAmp13"
		chnset p17, "PartAmp14"
		chnset p18, "PartAmp15"
		chnset p19, "PartAmp16"
		chnset p20, "PartAmp17"
		chnset p21, "PartAmp18"
		chnset p22, "PartAmp19"
		chnset p23, "PartAmp20"
		chnset p24, "PartAmp21"
		chnset p25, "PartAmp22"
		chnset p26, "PartAmp23"
		chnset p27, "PartAmp24"
		chnset p28, "PartAmp25"
		chnset p29, "PartAmp26"
		chnset p30, "PartAmp27"
		chnset p31, "PartAmp28"
		chnset p32, "PartAmp29"
		chnset p33, "PartAmp30"
endin
</CsInstruments>
<CsScore>
i 10	0	3600	;INSTRUMENT 10 (GUI) PLAYS FOR 1 HOUR
; (was the "ON : GUI OFF : MIDI" / "Violin" / "Trumpet" / "Clarinet" / "Buzz" / "Flat" buttons)
i 1 0.1 -1
i3  1.1  0  .55  .55  .9  .45  .5  .5  .8  .3  .3  .3  .07  .06  .26  .16  .05  .05  .05  .05  .05  .05  .05  .04  .04  .04  .023  .022  .015  .01  .009  .008
i3  2.1  0  .4  .47  .56  1.3  .8  .7  .6  .25  .2  .13  .07  .04  .03  .023  .013  .01  .008  .0075  .007  .0065  0  0  0  0  0  0  0  0  0  0
i3  3.1  0  1.3  .025  .8  .15  .18  .15  .08  .035  .025  .004  .004  .008  .0035  0  .0042  0  0  0  0  0  0  0  0  0  0  0  0  0  0  0
i3  4.1  0  .5  .5  .5  .5  .5  .5  .5  .5  .5  .5  .5  .5  .5  .5  .5  .5  .5  .5  .5  .5  .5  .5  .5  .5  .5  .5  .5  .5  .5  .5
i3  5.1  0  0  0  0  0  0  0  0  0  0  0  0  0  0  0  0  0  0  0  0  0  0  0  0  0  0  0  0  0  0  0
</CsScore>
</CsoundSynthesizer>
