<CsoundSynthesizer>
<CsOptions>

</CsOptions>
<CsInstruments>
; fof2 — CsoundQt examples: McCurdy Collection/GranularSynthesis/fof2.csd
; Author: Iain McCurdy. Licence: GPL-3.0 or LGPL-2.1 (CsoundQt examples), used here under LGPL-2.1-or-later.
; Adapted for cdp-web (defaults from CsoundQt preset 0; GUI controls → chn_k parameters). The original GUI section is not included.

sr 		= 44100	;SAMPLE RATE
ksmps 	= 100	;NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls	= 2		;NUMBER OF CHANNELS (2=STEREO)
0dbfs	= 1		;MAXIMUM AMPLITUDE REGARDLESS OF BIT DEPTH


gisine		ftgen	0, 0, 4096, 10, 1						;SINE WAVE
giexp		ftgen	0, 0, 1024, 19, 0.5, 0.5, 270, 0.5			;EXPONENTIAL CURVE
giExp1_5000	ftgen	0, 0, 129, -25, 0,  1.0, 128, 5000.0		;TABLE FOR EXP SLIDER
giExp20_5000	ftgen	0, 0, 129, -25, 0,  20.0, 128, 5000.0		;TABLE FOR EXP SLIDER


; ---- parameters (were GUI controls): automatable in the node ----
chn_k "Amplitude", 1, 2, 0.1, 0, 1   ; Amplitude
chn_k "X_Fund", 1, 2, 0.31, 0, 1   ; X - Fundamental
chn_k "Y_Form", 1, 2, 0.47535211, 0, 1   ; X - Fundamental Y
chn_k "Bandwidth", 1, 2, 5.4000001, 0, 100   ; Bandwidth
chn_k "Octaviation", 1, 2, 0.51200002, 0, 8   ; Octaviation Factor (CC#2)
chn_k "Duration", 1, 2, 0.132994, 0.017, 1   ; Duration
chn_k "Rise_Time", 1, 2, 0.030204, 0.001, 0.05   ; Rise Time
chn_k "Glissando", 1, 2, 3, -5, 5   ; Glissando (octaves) (CC#1)
chn_k "Decay_Time", 1, 2, 0.008128, 0.001, 0.1   ; Decay Time
chn_k "Phase", 1, 2, 0, 0, 1   ; Phase

instr	10	;GUI
	ktrig	metro	10
	if (ktrig == 1)	then
		gkamp			chnget	"Amplitude"
		gkoct			chnget	"Octaviation"
		gkband			chnget	"Bandwidth"
		gkdur			chnget	"Duration"
		gkris			chnget	"Rise_Time"
		gkdec			chnget	"Decay_Time"
		gkphs			chnget	"Phase"
		gkgliss			chnget	"Glissando"

		kfund			chnget	"X_Fund"
		gkfund			tablei	kfund, giExp1_5000, 1
						chnset gkfund, "X_Fund_Value"
		kform			chnget	"Y_Form"
		gkform			tablei	kform, giExp20_5000, 1
						chnset gkform, "Y_Form_Value"
	endif
endin

instr	1
	if p4!=0 then												;MIDI
		ioct		= p4											;READ OCT VALUE FROM MIDI INPUT
		;PITCH BEND======================================================================================================
		iSemitoneBendRange = 12									;PITCH BEND RANGE IN SEMITONES
		imin		= 0											;EQUILIBRIUM POSITION
		imax		= iSemitoneBendRange * .0833333					;MAX PITCH DISPLACEMENT (IN oct FORMAT)
		kbend	pchbend	imin, imax							;PITCH BEND VARIABLE (IN oct FORMAT)
		kfund	=	cpsoct(ioct + kbend)						;SET FUNDEMENTAL
		;=================================================================================================================
	else														;GUI
		kfund		= gkfund									;SET FUNDEMENTAL
	endif

	iporttime		=		0.2									; CREATE A VARIABLE THAT WILL BE USED FOR PORTAMENTO TIME
	kporttime		linseg	0,0.001,iporttime						; CREATE A VARIABLE THAT WILL BE USED FOR PORTAMENTO TIME
	kfund		portk	kfund, kporttime
	kgliss		portk	gkgliss, kporttime						;APPLY PORTAMENTO SMOOTHING TO SLIDER PARAMETER
	kamp			portk	gkamp, kporttime						;APPLY PORTAMENTO TO SELECTED SLIDER VARIABLE AND CREATE NEW NON-GLOBAL VARIABLES TO BE USED BY THE FOF OPCODE
	kform		portk	gkform, kporttime     					;APPLY PORTAMENTO TO SELECTED SLIDER VARIABLE AND CREATE NEW NON-GLOBAL VARIABLES TO BE USED BY THE FOF OPCODE
	
	iolaps		=		500									;MAXIMUM ALLOWED NUMBER OF GRAIN OVERLAPS (THE BEST IDEA IS TO SIMPLY OVERESTIMATE THIS VALUE)
	ifna			=		gisine								;WAVEFORM USED BY THE GRAINS (NORMALLY A SINE WAVE)
	ifnb			=		giexp								;WAVEFORM USED IN THE DESIGN OF THE EXPONENTIAL ATTACK AND DECAY OF THE GRAINS
	itotdur		=		3600									;TOTAL DURATION OF THE FOF NOTE. IN NON-REALTIME THIS WILL BE p3. IN REALTIME OVERESTIMATE THIS VALUE, IN THIS CASE 1 HOUR - PERFORMANCE CAN STILL BE INTERRUPTED PREMATURELY
	
	;THE FOF2 OPCODE:
	asig			fof2		kamp, kfund, kform, gkoct, gkband, gkris, gkdur, gkdec, iolaps, ifna, ifnb, itotdur, gkphs, kgliss
				outch 1, asig
				outch 2, asig ;OUTPUT OF fof OPCODE IS SENT TO THE OUTPUTS  
endin

instr	2	;INIT
		chnset 0, "_SetPresetIndex"
endin
</CsInstruments>
<CsScore>
;INSTR | START | DURATION
i 10		0		3600		;GUI

i 2	     0.1		 0		;INIT
; (was the "On / Off (MIDI)" button)
i1 0.1 -1
</CsScore>
</CsoundSynthesizer>
