<CsoundSynthesizer>
<CsOptions>

</CsOptions>
<CsInstruments>
; fofx6 Poly — CsoundQt examples: McCurdy Collection/GranularSynthesis/fofx6_Poly.csd
; Author: Iain McCurdy. Licence: GPL-3.0 or LGPL-2.1 (CsoundQt examples), used here under LGPL-2.1-or-later.
; Adapted for cdp-web (defaults from CsoundQt preset 0; GUI controls → chn_k parameters). The original GUI section is not included.

sr 		= 44100	;SAMPLE RATE
ksmps 	= 10		;NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls	= 2		;NUMBER OF CHANNELS (2=STEREO)
0dbfs	= 1		;MAXIMUM AMPLITUDE REGARDLESS OF BIT DEPTH


gasend		init		0									;GLOBAL VARIABLE USED TO PASS AUDIO BETWEEN INSTRUMENTS 

giExp10_2000	ftgen	200, 0, 129, -25, 0,  10.0, 128,  2000.0		;TABLE FOR EXP SLIDER
giExp1_3000	ftgen	201, 0, 129, -25, 0,   1.0, 128,  3000.0		;TABLE FOR EXP SLIDER
giExp20_20000	ftgen	202, 0, 129, -25, 0,  20.0, 128, 20000.0		;TABLE FOR EXP SLIDER
giExp100_8000	ftgen	203, 0, 129, -25, 0, 100.0, 128,  8000.0		;TABLE FOR EXP SLIDER


; ---- parameters (were GUI controls): automatable in the node ----
chn_k "A_E_I_O_U", 1, 2, 0, 0, 1   ; A
chn_k "X_Fund", 1, 2, 0.43632075, 0, 1   ; X - Fund
chn_k "Y_Vowel", 1, 2, 1, 0, 1   ; X - Fund Y
chn_k "Fundamental", 1, 2, 0.57599998, 0, 1   ; Fundamental (Hz)
chn_k "Amplitude", 1, 2, 0.30000001, 0, 1   ; Amplitude
chn_k "Octaviation", 1, 2, 0, 0, 8   ; Octaviation Factor
chn_k "ModDep", 1, 2, 0.22, 0, 1   ; ModDep
chn_k "ModFrq", 1, 2, 5.3000002, 0, 10   ; ModFrq
chn_k "VibDep", 1, 2, 0.03, 0, 0.1   ; VibDep
chn_k "TrmDep", 1, 2, 0.15000001, 0, 1   ; TrmDep
chn_k "ModDly", 1, 2, 0.50999999, 0, 3   ; ModDly
chn_k "ModRis", 1, 2, 0.50999999, 0, 3   ; ModRis
; @group More
chn_k "AmpOSF", 1, 2, 1, 0, 10   ; Amp OSF
chn_k "AmpOS", 1, 2, 0, 0, 1   ; Amp OS
chn_k "RandFrq", 1, 2, 0.00001, 0.00001, 30   ; RandFrq
chn_k "RandAmp", 1, 2, 0.02, 0, 2   ; RandAmp
chn_k "Fund_RndType", 1, 2, 0.00454545, 0, 1   ; Interp <-----------------------------> S & H
chn_k "FrqOS", 1, 2, 0.5, 0, 5   ; Frq OS
chn_k "FrqOSF", 1, 2, 10, 0, 10   ; Frq OSF
chn_k "Rise", 1, 2, 0.00394, 0.001, 0.05   ; Rise
chn_k "Dur", 1, 2, 0.017, 0.017, 1   ; Dur
chn_k "Dec", 1, 2, 0.00541, 0.001, 0.05   ; Dec
chn_k "LFOmode", 1, 1, 0, 0, 5   ; 0 Sine · 1 Triangle · 2 Bipolar Square · 3 Unipolar Square · 4 Sawt…
chn_k "Rate", 1, 2, 1, 0, 20   ; Rate (Hz)
chn_k "Depth", 1, 2, 0, 0, 1   ; Depth
chn_k "RndAmt", 1, 2, 0, 0, 1   ; Rnd Amt
chn_k "RndFrq", 1, 2, 1, 0, 50   ; Rnd Frq
chn_k "Random_Fund", 1, 2, 0, 0, 0.1   ; Random Fundamental
chn_k "Voxel_RndType", 1, 2, 0, 0, 1   ; Interp <------------------------> S & H
chn_k "Voice", 1, 1, 0, 0, 4   ; Semitones: 0 Bass · 1 Tenor · 2 Counter-Tenor · 3 Alto · 4 Soprano
chn_k "IPmode", 1, 1, 0, 0, 2   ; 0 Sliders or MIDI · 1 XY Panel · 2 Counters
chn_k "Octave", 1, 1, 7, 4, 12   ; Octave
chn_k "SemiStep", 1, 1, 0, 0, 12   ; Semitones
; @group Portamento
chn_k "Porta_Fund", 1, 2, 0.036, 0, 1   ; Portamento on Fundamental
chn_k "Porta_Formant", 1, 2, 0.052, 0, 1   ; Portamento on Formant
; @group EQ
chn_k "EQ_Level", 1, 2, 0.95999998, 0, 3   ; Level
chn_k "EQ_LPF", 1, 2, 0.98000002, 0, 1   ; LPF
chn_k "EQ_Res", 1, 2, 2.10095, 0.707, 10   ; Res
chn_k "EQ_Gain", 1, 2, 1.5, 0, 15   ; Gain
chn_k "EQ_Cutoff", 1, 2, 0.23, 0, 1   ; Cutoff
chn_k "EQ_HPF", 1, 2, 0, 0, 1   ; HPF
; @group Chorus
chn_k "Cho_Rate", 1, 2, 0.18091001, 0.001, 2   ; Rate
chn_k "Cho_Depth", 1, 2, 0.47999999, 0, 1   ; Depth
; @group Delay
chn_k "DEL_Mix", 1, 2, 0.47999999, 0, 1   ; Mix
chn_k "DEL_Time", 1, 2, 0.94053, 0.001, 2   ; Time
chn_k "DEL_FB", 1, 2, 0.25650001, 0, 0.95   ; FB
chn_k "DEL_ModDep", 1, 2, 0.02, 0, 1   ; ModDep
chn_k "DEL_ModFrq", 1, 2, 0.1, 0, 10   ; ModFrq
; @group Reverb
chn_k "REV_Mix", 1, 2, 0.49000001, 0, 1   ; Mix
chn_k "REV_Size", 1, 2, 0.49000001, 0, 1   ; Size
chn_k "REV_HFDiff", 1, 2, 0.11, 0, 1   ; HF Diff

instr	10	;GUI
	ktrig	metro	10
	if (ktrig == 1)	then
		gkOctave		chnget	"Octave"
		gkSemiStep	chnget	"SemiStep"
		gkIPmode		chnget	"IPmode"
		gkvoice		chnget	"Voice"
		gkLFOmode		chnget	"LFOmode"

		gkndx		chnget	"A_E_I_O_U"				;MIDI CC 1
		kfund		chnget	"Fundamental"
		gkfund		tablei	kfund, giExp1_3000, 1
					chnset gkfund, "Fundamental_Value"
		gkoct		chnget	"Octaviation"
		gkoutamp		chnget	"Amplitude"
		gkporttime1	chnget	"Porta_Fund"
		gkporttime2	chnget	"Porta_Formant"
		gkVlRndType	chnget	"Voxel_RndType"
		gkFundRndType	chnget	"Fund_RndType"

		gkmoddep		chnget	"ModDep"					;MIDI CC 2
		gkmodfrq		chnget	"ModFrq"
		gkvibdep		chnget	"VibDep"
		gktrmdep		chnget	"TrmDep"
		gkmoddly		chnget	"ModDly"
		gkmodris		chnget	"ModRis"
		gkamprand		chnget	"AmpOS"
		gkamprandF	chnget	"AmpOSF"
		gkfrqrand		chnget	"FrqOS"
		gkfrqrandF	chnget	"FrqOSF"
		gkFundRndA	chnget	"RandAmp"
		gkFundRndF	chnget	"RandFrq"
		gkris		chnget	"Rise"
		gkdur		chnget	"Dur"
		gkdec		chnget	"Dec"
		gkrndfund		chnget	"Random_Fund"
		gkVlLFOAmp	chnget	"Depth"
		gkVlLFOFrq	chnget	"Rate"
		gkVlRndAmp	chnget	"RndAmt"
		gkVlRndFrq	chnget	"RndFrq"
		kHPF			chnget	"EQ_HPF"
		gkHPF		tablei	kHPF, giExp20_20000, 1
					chnset gkHPF, "EQ_HPF_Value"
		kcf			chnget	"EQ_Cutoff"
		gkcf			tablei	kcf, giExp100_8000, 1
					chnset gkcf, "EQ_Cutoff_Value"
		gkgain		chnget	"EQ_Gain"
		gkq			chnget	"EQ_Res"
		kLPF			chnget	"EQ_LPF"
		gkLPF		tablei	kLPF, giExp20_20000, 1
					chnset gkLPF, "EQ_LPF_Value"
		gkEQlev		chnget	"EQ_Level"
		gkChoRate		chnget	"Cho_Rate"
		gkChoDep		chnget	"Cho_Depth"
		gkrvbmix		chnget	"REV_Mix"
		gkrvbtim		chnget	"REV_Size"
		gkhfdiff		chnget	"REV_HFDiff"
		gkDlyMix		chnget	"DEL_Mix"
		gkDlyTim		chnget	"DEL_Time"
		gkDlyFB		chnget	"DEL_FB"
		gkDlyModDep	chnget	"DEL_ModDep"
		gkDlyModFrq	chnget	"DEL_ModFrq"

		kfund2		chnget	"X_Fund"
		gkfund2		tablei	kfund2, giExp10_2000, 1
					chnset gkfund2, "X_Fund_Value"
		gkndx2		chnget	"Y_Vowel"
	endif
endin

instr	1	;FOF INSTRUMENT
	if p4!=0 then													;MIDI
		ioct		=	p4											;READ OCT VALUE FROM MIDI INPUT
		;PITCH BEND=============================================================================================
		iSemitoneBendRange = 12										;PITCH BEND RANGE IN SEMITONES
		imin		= 0												;EQUILIBRIUM POSITION
		imax		= iSemitoneBendRange * .0833333						;MAX PITCH DISPLACEMENT (IN oct FORMAT)
		kbend	pchbend	imin, imax								;PITCH BEND VARIABLE (IN oct FORMAT)
		kfund	=	cpsoct(ioct + kbend)							;SET FUNDEMENTAL
		;=======================================================================================================
	else															;GUI
		kfund	=	gkfund										;SET FUNDEMENTAL
	endif

	;REINITILIZATION CHECK=======================================================================================
	kSwitch		changed	gkvoice, gkLFOmode							;IF VARIABLES THAT NEED RE-INITIALIZATION ARE CHANGED kSwitch WILL BE A MOMENTARY '1', OTHERWISE IT IS ZERO
	if	kSwitch=1	then												;IF kSwitch=1 THEN
		reinit	UPDATE											;BEGIN A REINITIALIZATION PASS FROM LABEL 'UPDATE'
	endif														;END OF CONDITIONAL BRANCHING
	UPDATE:														;A LABEL
	;=============================================================================================================
	
	;AMPLITUDE ENVELOPE===========================================================================================
	aenv			linsegr		.0001, .1, 1.5, .3, 1, .1, .0001
	;=============================================================================================================
	
	;PORTAMENTO FUNCTION==========================================================================================
	kporttime		linseg	0,.001,1,1,1								;PORTAMENTO FUNCTION
	kporttime1	=		kporttime * gkporttime1						;PORTAMENTO FUNCTION
	kporttime2	=		kporttime * gkporttime2						;PORTAMENTO FUNCTION
	
	iolaps 		= 		14850									;MAXIMUM NUMBER OF OVERLAPS (OVERESTIMATE)
	ifna 		= 		101										;WAVEFORM FOR GRAIN CONTENTS
	ifnb 		= 		102										;EXPONENTIAL SHAPE USED FOR GRAIN ENVELOPING
	itotdur 		= 		3600										;NOTE WILL LAST FOR 1 HOUR (OVERESTIMATE)
	;==============================================================================================================
	
	;FUNDEMENTAL/FORMANT INPUT FORMAT==============================================================================
	ivoice		table	i(gkvoice), 103
	if	gkIPmode!=0	kgoto	SKIP1
		kndx		=	gkndx
	SKIP1:
	if	gkIPmode!=1	kgoto	SKIP2
		kndx		=	gkndx2
		kfund	=	gkfund2
	SKIP2:
	if	gkIPmode!=2	kgoto	SKIP3
		kndx		=	gkndx
		kfund	=	cpspch(gkOctave+(gkSemiStep*.01))
	SKIP3:
	;===============================================================================================================
	
	;FUNDEMENTAL_RANDOM_OFFSET======================================================================================
	irandfundrange		=		i(gkrndfund)
	ifundrand		random		irandfundrange, -irandfundrange
	kFundRndi		randomi		gkFundRndA, -gkFundRndA, gkFundRndF
	kFundRndh		randomh		gkFundRndA, -gkFundRndA, gkFundRndF
	kFundRnd		ntrpol		kFundRndi, kFundRndh, gkFundRndType
	kfund			=		kfund*(1+ifundrand)*(1+kFundRnd)
	;===============================================================================================================
	
	;VOWEL_MODULATION===============================================================================================
	kvowelLFO		lfo		gkVlLFOAmp, gkVlLFOFrq, i(gkLFOmode)
	kvowelRndi	randomi	-gkVlRndAmp, gkVlRndAmp, gkVlRndFrq
	kvowelRndh	randomh	-gkVlRndAmp, gkVlRndAmp, gkVlRndFrq
	kvowelRnd		ntrpol	kvowelRndi, kvowelRndh, gkVlRndType
	kndx			=		kndx+kvowelLFO+kvowelRnd
	kndx			mirror	kndx, 0, 1
	;===============================================================================================================
	
	;FOF_AMPLITUDE_BANDWIDTH_&_FORMANT_DERIVATION===================================================================
	k1form 		table	kndx, 1+ivoice, 1
	k1amp 		table 	kndx, 6+ivoice, 1
	k1amp		=		ampdb(k1amp)
	k1band 		table 	kndx, 11+ivoice, 1
	
	k2form 		table	kndx, 2+ivoice, 1
	k2amp 		table 	kndx, 7+ivoice, 1
	k2amp		=		ampdb(k2amp)
	k2band 		table 	kndx, 12+ivoice, 1
	
	k3form 		table	kndx, 3+ivoice, 1
	k3amp 		table 	kndx, 8+ivoice, 1
	k3amp		=		ampdb(k3amp)
	k3band 		table 	kndx, 13+ivoice, 1
	
	k4form 		table	kndx, 4+ivoice, 1
	k4amp 		table 	kndx, 9+ivoice, 1
	k4amp		=		ampdb(k4amp)
	k4band 		table 	kndx, 14+ivoice, 1
	
	k5form 		table	kndx, 5+ivoice, 1
	k5amp 		table 	kndx, 10+ivoice, 1
	k5amp		=		ampdb(k5amp)
	k5band 		table 	kndx, 15+ivoice, 1
	;===============================================================================================================
	
	rireturn			;RETURN TO PERFORMANCE TIME PASSES
	
	;PORTAMENTO PARAMETER SMOOTHING APPLIED TO FORMANT, BANDWIDTH AND FUNDEMENTAL PARAMETERS========================
	k1form		portk	k1form, kporttime2
	k2form		portk	k2form, kporttime2
	k3form		portk	k3form, kporttime2
	k4form		portk	k4form, kporttime2
	k5form		portk	k5form, kporttime2
	k1band		portk	k1band, kporttime2
	k2band		portk	k2band, kporttime2
	k3band		portk	k3band, kporttime2
	k4band		portk	k4band, kporttime2
	k5band		portk	k5band, kporttime2
	kfund		portk	kfund,  kporttime1
	;==============================================================================================================
	
	;MODULATION====================================================================================================
	kamprnd		randomi	0, gkamprand, gkamprandF
	kmoddep		=		gkmoddep + kamprnd
	kmoddep		limit	kmoddep, 0, 1
	kfrqrnd		randomi	0, gkfrqrand, gkfrqrandF
	kmodfrq		=		gkmodfrq+kfrqrnd
	kmoddep		limit	kmoddep, 0, 10
	kmodenv		linseg	0, i(gkmoddly)+.00001, 0, i(gkmodris), 1, 1, 1
	kvib			oscili	gkvibdep*kmodenv*gkmoddep, kmodfrq, 101
	kvib			=		kvib+1
	kfund		=		kfund*kvib
	ktrm			oscil	gktrmdep*.5*kmodenv*kmoddep, gkmodfrq, 101
	ktrm			=		ktrm+.5
	;===============================================================================================================

	;FOF============================================================================================================
	a1 			fof 		k1amp, kfund, k1form, gkoct, k1band, gkris, gkdur, gkdec, iolaps, ifna, ifnb, itotdur
	a2 			fof 		k2amp, kfund, k2form, gkoct, k2band, gkris, gkdur, gkdec, iolaps, ifna, ifnb, itotdur
	a3 			fof 		k3amp, kfund, k3form, gkoct, k3band, gkris, gkdur, gkdec, iolaps, ifna, ifnb, itotdur
	a4 			fof 		k4amp, kfund, k4form, gkoct, k4band, gkris, gkdur, gkdec, iolaps, ifna, ifnb, itotdur
	a5 			fof 		k5amp, kfund, k5form, gkoct, k5band, gkris, gkdur, gkdec, iolaps, ifna, ifnb, itotdur
	;===============================================================================================================

	;OUT============================================================================================================
	avoice		=		(a1+a2+a3+a4+a5) * ktrm * gkoutamp * aenv
	gasend		=		gasend + avoice 
	;================================================================================================================
endin

instr	2	;INIT
		chnset 0, "_SetPresetIndex"
endin

instr	3	;EQ
	aEQ 			pareq	gasend, gkcf, ampdb(gkgain), gkq			;APPLY PARAMETRIC EQ
	aEQ			buthp	aEQ, gkHPF							;APPLY HIGH PASS FILTER
	aEQ			butlp	aEQ, gkLPF							;APPLY LOW PASS FILTER
	gasend		=		aEQ*gkEQlev							;CREATE NEW gasend AUDIO VARIABLE
endin

instr	4	;DRY SIGNAL OUTPUT
	aSigL		=		gasend*(1-gkrvbmix)						;LEFT CHANNEL AUDIO
	aSigR		=		gasend*(1-gkrvbmix)						;RIGHT CHANNEL AUDIO	
				outch 1, aSigL
				outch 2, aSigR ;SEND AUDIO TO OUTPUTS
endin

instr	5	;CHORUS
	atim1 		jspline 	.005*gkChoDep, 4  *gkChoRate, 4.1*gkChoRate	;RANDOM SPLINE CURVE FOR DELAY TIME TO BE USED BY CHORUS
	atim2 		jspline 	.005*gkChoDep, 4.1*gkChoRate, 4.2*gkChoRate	;RANDOM SPLINE CURVE FOR DELAY TIME TO BE USED BY CHORUS
	atim3 		jspline 	.005*gkChoDep, 4.2*gkChoRate, 4.3*gkChoRate	;RANDOM SPLINE CURVE FOR DELAY TIME TO BE USED BY CHORUS
	;DELAY LINE=========================================================================================================================
	aignore		delayr	.01
	atap1		deltap3	abs(atim1)+.001
	atap2		deltap3	abs(atim2)+.001
	atap3		deltap3	abs(atim3)+.001
				delayw	gasend
	;====================================================================================================================================
	aSigL		=		atap1+(atap2*.7)						;LEFT CHANNEL AUDIO
	aSigR		=		atap3+(atap2*.7)						;RIGHT CHANNEL AUDIO	
				outch 1, aSigL
				outch 2, aSigR ;SEND AUDIO TO OUTPUTS
endin

instr 	100	;REVERB
				denorm	gasend								;DENORMALIZE AUDIO SIGNAL
	arvbL, arvbR 	freeverb 	gasend, gasend, gkrvbtim, gkhfdiff, sr
	aSigL		=		arvbL*gkrvbmix							;LEFT CHANNEL AUDIO
	aSigR		=		arvbR*gkrvbmix							;RIGHT CHANNEL AUDIO	
				outch 1, aSigL
				outch 2, aSigR ;SEND AUDIO TO OUTPUTS
endin

instr	102	;PING PONG DELAY
	iporttime		init		.2
	kporttime		linseg	0,.001,iporttime,1,iporttime
	
	kDlyTim		portk	gkDlyTim, kporttime
	kDlyMod		lfo		gkDlyModDep, gkDlyModFrq, 0
	kDlyTim		=		kDlyTim+kDlyMod
	kDlyTim		limit	kDlyTim, .001, 2
	aDlyTim		interp	kDlyTim
	
	imaxdelay		=		2									;MAXIMUM DELAY TIME
	
	;LEFT CHANNEL OFFSETTING DELAY (NO FEEDBACK!)
	aBuffer		delayr	imaxdelay*.5
	aLeftOffset	deltap3	aDlyTim*.5
				delayw	gasend*gkDlyMix
			
	;LEFT CHANNEL DELAY WITH FEEDBACK
	aFBsigL		init		0
	aBuffer		delayr	imaxdelay
	aDlySigL		deltap3	aDlyTim
				delayw	aLeftOffset + aFBsigL
	aFBsigL			=	aDlySigL * gkDlyFB
	
	;RIGHT CHANNEL DELAY WITH FEEDBACK
	aFBsigR		init		0
	aBuffer		delayr	imaxdelay
	aDlySigR		deltap3	aDlyTim
				delayw	(gasend*gkDlyMix) + aFBsigR
	aFBsigR		=		aDlySigR * gkDlyFB	
	aSigL		=		aDlySigL+aLeftOffset					;LEFT CHANNEL AUDIO
	aSigR		=		aDlySigR								;RIGHT CHANNEL AUDIO	
				outch 1, aSigL
				outch 2, aSigR ;SEND AUDIO TO OUTPUTS
endin

instr	300													;CLEAR GLOBAL VARIBLES
	gasend		=		0
endin
</CsInstruments>
<CsScore>
f 101 0 4096 10 1					;SINE WAVE
f 102 0 1024 19 0.5 0.5 270 0.5		;EXPONENTIAL CURVE USED TO DEFINE THE ENVELOPE SHAPE OF FOF PULSES
f 103 0 16 -2 0 15 30 45 60			;INDEXING USED BY VOICE SELECTER BUTTON 

;FUNCTION TABLES STORING DATA FOR VARIOUS VOICE FORMANTS
;BASS
f 1  0 32768 -7 	600	10922	400	10922	250	10924	350	;FREQ
f 2  0 32768 -7	 1040	10922	1620	10922	1750	10924	600	;FREQ
f 3  0 32768 -7	2250	10922	2400	10922	2600	10924	2400	;FREQ
f 4  0 32768 -7	2450	10922	2800	10922	3050	10924	2675	;FREQ
f 5  0 32768 -7	2750	10922	3100	10922	3340	10924	2950	;FREQ
f 6  0 32768 -7	0	10922	0	10922	0	10924	0	;dB
f 7  0 32768 -7	-7	10922	-12	10922	-30	10924	-20	;dB
f 8  0 32768 -7	-9	10922	-9	10922	-16	10924	-32	;dB
f 9  0 32768 -7	-9	10922	-12	10922	-22	10924	-28	;dB
f 10 0 32768 -7	-20	10922	-18	10922	-28	10924	-36	;dB
f 11 0 32768 -7	60	10922	40	10922	60	10924	40	;BAND WIDTH
f 12 0 32768 -7	70	10922	80	10922	90	10924	80	;BAND WIDTH
f 13 0 32768 -7	110	10922	100	10922	100	10924	100	;BAND WIDTH
f 14 0 32768 -7	120	10922	120	10922	120	10924	120	;BAND WIDTH
f 15 0 32768 -7	130	10922	120	10922	120	10924	120	;BAND WIDTH
;TENOR
f 16 0 32768 -7	 650 8192	400 	8192	290	8192	400	8192	350	;FREQ
f 17 0 32768 -7	 1080 8192 1700    8192	1870	8192	800	8192	600	;FREQ
f 18 0 32768 -7	2650	8192	2600    8192	2800	8192	2600	8192	2700	;FREQ
f 19 0 32768 -7	2900	8192	3200    8192	3250	8192	2800	8192	2900	;FREQ
f 20 0 32768 -7	3250	8192	3580    8192	3540	8192	3000	8192	3300	;FREQ
f 21 0 32768 -7	0	8192	0	8192	0	8192	0	8192	0	;dB
f 22 0 32768 -7	-6	8192	-14	8192	-15	8192	-10	8192	-20	;dB
f 23 0 32768 -7	-7	8192	-12	8192	-18	8192	-12	8192	-17	;dB
f 24 0 32768 -7	-8	8192	-14	8192	-20	8192	-12	8192	-14	;dB
f 25 0 32768 -7	-22	8192	-20	8192	-30	8192	-26	8192	-26	;dB
f 26 0 32768 -7	80	8192	70	8192	40	8192	40	8192	40	;BAND WIDTH
f 27 0 32768 -7	90	8192	80	8192	90	8192	80	8192	60	;BAND WIDTH
f 28 0 32768 -7	120	8192	100	8192	100	8192	100	8192	100	;BAND WIDTH
f 29 0 32768 -7	130	8192	120	8192	120	8192	120	8192	120	;BAND WIDTH
f 30 0 32768 -7	140	8192	120	8192	120	8192	120	8192	120	;BAND WIDTH
;COUNTER TENOR
f 31 0 32768 -7 	660	8192	440	8192	270	8192	430	8192	370	;FREQ
f 32 0 32768 -7 	1120	8192	1800	8192	1850	8192	820	8192	630	;FREQ
f 33 0 32768 -7	2750	8192	2700	8192	2900	8192	2700	8192	2750	;FREQ
f 34 0 32768 -7	3000	8192	3000	8192	3350	8192	3000	8192	3000	;FREQ
f 35 0 32768 -7	3350	8192	3300	8192	3590	8192	3300	8192	3400	;FREQ
f 36 0 32768 -7	0	8192	0	8192	0	8192	0	8192	0	;dB
f 37 0 32768 -7	-6	8192	-14	8192	-24	8192	-10	8192	-20	;dB
f 38 0 32768 -7	-23	8192	-18	8192	-24	8192	-26	8192	-23	;dB
f 39 0 32768 -7	-24	8192	-20	8192	-36	8192	-22	8192	-30	;dB
f 40 0 32768 -7	-38	8192	-20	8192	-36	8192	-34	8192	-30	;dB
f 41 0 32768 -7	80	8192	70	8192	40	8192	40	8192	40	;BAND WIDTH
f 42 0 32768 -7	90	8192	80	8192	90	8192	80	8192	60	;BAND WIDTH
f 43 0 32768 -7	120	8192	100	8192	100	8192	100	8192	100	;BAND WIDTH
f 44 0 32768 -7	130	8192	120	8192	120	8192	120	8192	120	;BAND WIDTH
f 45 0 32768 -7	140	8192	120	8192	120	8192	120	8192	120	;BAND WIDTH
;ALTO
f 46 0 32768 -7	800	8192	400	8192	350	8192	450	8192	325	;FREQ
f 47 0 32768 -7	1150	8192	1600	8192	1700	8192	800	8192	700	;FREQ
f 48 0 32768 -7	2800	8192	2700	8192	2700	8192	2830	8192	2530	;FREQ
f 49 0 32768 -7	3500	8192	3300	8192	3700	8192	3500	8192	2500	;FREQ
f 50 0 32768 -7	4950	8192	4950	8192	4950	8192	4950	8192	4950	;FREQ
f 51 0 32768 -7	0	8192	0	8192	0	8192	0	8192	0	;dB
f 52 0 32768 -7	-4	8192	-24	8192	-20	8192	-9	8192	-12	;dB
f 53 0 32768 -7	-20	8192	-30	8192	-30	8192	-16	8192	-30	;dB
f 54 0 32768 -7	-36	8192	-35	8192	-36	8192	-28	8192	-40	;dB
f 55 0 32768 -7	-60	8192	-60	8192	-60	8192	-55	8192	-64	;dB
f 56 0 32768 -7	50	8192	60	8192	50	8192	70	8192	50	;BAND WIDTH
f 57 0 32768 -7	60	8192	80	8192	100	8192	80	8192	60	;BAND WIDTH
f 58 0 32768 -7	170	8192	120	8192	120	8192	100	8192	170	;BAND WIDTH
f 59 0 32768 -7	180	8192	150	8192	150	8192	130	8192	180	;BAND WIDTH
f 60 0 32768 -7	200	8192	200	8192	200	8192	135	8192	200	;BAND WIDTH
;SOPRANO
f 61 0 32768 -7	800	8192	350	8192	270	8192	450	8192	325	;FREQ
f 62 0 32768 -7	1150	8192	2000	8192	2140	8192	800	8192	700	;FREQ
f 63 0 32768 -7	2900	8192	2800	8192	2950	8192	2830	8192	2700	;FREQ
f 64 0 32768 -7	3900	8192	3600	8192	3900	8192	3800	8192	3800	;FREQ
f 65 0 32768 -7	4950	8192	4950	8192	4950	8192	4950	8192	4950	;FREQ
f 66 0 32768 -7	0	8192	0	8192	0	8192	0	8192	0	;dB
f 67 0 32768 -7	-6	8192	-20	8192	-12	8192	-11	8192	-16	;dB
f 68 0 32768 -7	-32	8192	-15	8192	-26	8192	-22	8192	-35	;dB
f 69 0 32768 -7	-20	8192	-40	8192	-26	8192	-22	8192	-40	;dB
f 70 0 32768 -7	-50	8192	-56	8192	-44	8192	-50	8192	-60	;dB
f 71 0 32768 -7	80	8192	60	8192	60	8192	70	8192	50	;BAND WIDTH
f 72 0 32768 -7	90	8192	90	8192	90	8192	80	8192	60	;BAND WIDTH
f 73 0 32768 -7	120	8192	100	8192	100	8192	100	8192	170	;BAND WIDTH
f 74 0 32768 -7	130	8192	150	8192	120	8192	130	8192	180	;BAND WIDTH
f 75 0 32768 -7	140	8192	200	8192	120	8192	135	8192	200	;BAND WIDTH


;INSTR | START | DURATION
i 10		0		3600		;GUI

i 2	     0.1		 0		;INIT
i 4		0		3600		;DRY OUTPUT
i 300	0		3600		;RESETTING OF GLOBAL AUDIO VARIABLES
; (was the "On / Off (MIDI)" / "" / "" / "" / "" buttons)
i1 0.1 -1
i 3 1.1 -1
i 5 2.1 -1
i 100 3.1 -1
i 102 4.1 -1
</CsScore>
</CsoundSynthesizer>
