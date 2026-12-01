<CsoundSynthesizer>
<CsOptions>

</CsOptions>
<CsInstruments>
; mode — CsoundQt examples: McCurdy Collection/SoundGenerators/mode.csd
; Author: Iain McCurdy. Licence: GPL-3.0 or LGPL-2.1 (CsoundQt examples), used here under LGPL-2.1-or-later.
; Adapted for cdp-web (GUI controls → chn_k parameters; init-time chnset values → parameter defaults). The original GUI section is not included.

sr		= 44100		;SAMPLE RATE
ksmps	= 32		;NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls	= 2			;NUMBER OF CHANNELS (2=STEREO)
0dbfs	= 1			;MAXIMUM SOUND INTENSITY LEVEL REGARDLESS OF BIT DEPTH


			zakinit	3,3								;INITIALISE ZAK SPACE (3 A-RATE AND 3 K-RATE VARIABLES)
			massign	0,1								;ALL MIDI NOTES DIRECTED TO INSTRUMENT 1

gkQ			init		0.0

gisine		ftgen	0,0,131072,10,1					;FUNCTION TABLE THAT STORES A SINGLE CYCLE OF A SINE WAVE

;TABLES FOR EXP SLIDER
giExp1		ftgen	0, 0, 129, -25, 0, 20.0, 128, 5000.0
giExp2		ftgen	0, 0, 129, -25, 0, 10.0, 128, 10000.0
giExp3		ftgen	0, 0, 129, -25, 0, 20.0, 128, 20000.0

;FUNCTION TABLES STORING MODAL FREQUENCY RATIOS===================================================================================================================================
;single
girtos1		ftgen	0,0,2, -2,	1,	1

;dahina
girtos2		ftgen	0,0,-6,-2,	1,	2.89,	4.95,	6.99,	8.01,	9.02

;banyan
girtos3		ftgen	0,0,-6,-2,	1, 	2.0, 	3.01, 	4.01, 	4.69, 	5.63

;xylophone
girtos4		ftgen	0,0,-6,-2,	1, 	3.932, 	9.538,	16.688,	24.566,	31.147

;tibetan bowl (180mm)
girtos5		ftgen	0,0,-7,-2,	1, 	2.77828,	5.18099, 	8.16289,	11.66063,	15.63801,	19.99

;spinel sphere with diameter of 3.6675mm
girtos6		ftgen	0,0,-24,-2,	1,	1.026513174725,	1.4224916858532,	1.4478690202098,	1.4661959580455,	1.499452545408,	1.7891839345101,	1.8768994627782,	1.9645945254541,	1.9786543873113,	2.0334612432847,	2.1452852391916,	2.1561524686621,	2.2533435661294,	2.2905090816065,	2.3331798413917,	2.4567715528268,	2.4925556408289,	2.5661806088514,	2.6055768738808,	2.6692760296751,	2.7140956766436,	2.7543617293425,	2.7710411870043 

;pot lid
girtos7		ftgen	0,0,-6,-2,	1, 	3.2, 	6.23, 	6.27, 	9.92, 	14.15

;red cedar wood plate
girtos8		ftgen	0,0,-4,-2,	1, 	1.47, 	2.09, 	2.56

;tubular bell
girtos9		ftgen	0,0,-10,-2,	272/437,	538/437,	874/437,	1281/437,	1755/437,	2264/437,	2813/437,	3389/437,	4822/437,	5255/437

;redwood wood plate
girtos10		ftgen	0,0,-4,-2,	1, 1.47, 2.11, 2.57

;douglas fir wood plate
girtos11		ftgen	0,0,-4,-2,	1, 1.42, 2.11, 2.47

;uniform wooden bar
girtos12		ftgen	0,0,-6,-2,	1, 2.572, 4.644, 6.984, 9.723, 12

;uniform aluminum bar
girtos13		ftgen	0,0,-6,-2,	1, 2.756, 5.423, 8.988, 13.448, 18.680

;vibraphone 1
girtos14		ftgen	0,0,-6,-2,	1, 3.984, 10.668, 17.979, 23.679, 33.642

;vibraphone 2
girtos15		ftgen	0,0,-6,-2,	1, 3.997, 9.469, 15.566, 20.863, 29.440

;Chalandi plates
girtos16		ftgen	0,0,-5,-2,	1, 1.72581, 5.80645, 7.41935, 13.91935

;tibetan bowl (152 mm)
girtos17		ftgen	0,0,-7,-2,	1, 2.66242, 4.83757, 7.51592, 10.64012, 14.21019, 18.14027

;tibetan bowl (140 mm)
girtos18		ftgen	0,0,-5,-2,	1, 2.76515, 5.12121, 7.80681, 10.78409

;wine glass
girtos19		ftgen	0,0,-5,-2,	1, 2.32, 4.25, 6.63, 9.38

;small handbell
girtos20		ftgen	0,0,-22,-2,	1, 1.0019054878049, 1.7936737804878, 1.8009908536585, 2.5201981707317, 2.5224085365854, 2.9907012195122, 2.9940548780488, 3.7855182926829, 3.8061737804878, 4.5689024390244, 4.5754573170732, 5.0296493902439, 5.0455030487805, 6.0759908536585, 5.9094512195122, 6.4124237804878, 6.4430640243902, 7.0826219512195, 7.0923780487805, 7.3188262195122, 7.5551829268293 

;user definable
girtos21		ftgen	0,0,-24,-2,	1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24

;TABLE OF SCALING FACTORS FOR INDIVIDUAL Q VALUES
giQs			ftgen	0,0,-24,-2,	1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1
;TABLE OF SCALING FACTORS FOR INDIVIDUAL AMP VALUES
giAmps		ftgen	0,0,-24,-2,	1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1


;TECHNIQUE OF ITERATION WITHIN A UDO WAS INSPIRED BY STEVEN YI'S ARTICLE IN SUMMER 2006 CSOUND JOURNAL - THANKS STEVEN!
;USER DEFINED OPCODES=============================================================================================================================================================


; ---- parameters (were GUI controls): automatable in the node ----
chn_k "BaseFreq", 1, 2, 0.498, 0, 1   ; Base Frequency (Hz)
chn_k "Q", 1, 2, 0.782, 0, 1   ; Q
chn_k "OutGain", 1, 2, 0.5, 0, 1   ; Gain
chn_k "Doppler", 1, 1, 0, 0, 1   ; Doppler Depth
chn_k "Rate", 1, 2, 0.5, 0, 10   ; Rate
chn_k "DopplerDepth", 1, 2, 0.0001, 0.0001, 0.005   ; Doppler Depth
chn_k "PanDepth", 1, 2, 0.1, 0, 0.5   ; Pan Depth
chn_k "RvbSend", 1, 2, 0.3, 0, 1   ; Reverb Send
chn_k "RvbSize", 1, 2, 0.8, 0, 1   ; Reverb Size
chn_k "Sound", 1, 1, 4, 0, 20   ; 0 Single · 1 Dahina · 2 Banyan · 3 Xylophone · 4 Tibetan Bowl (180m…
chn_k "Modes", 1, 1, 7, 0, 50   ; No. of Modes :
chn_k "Density", 1, 2, 1, 0.0625, 10   ; Impulse Density
chn_k "LPF", 1, 2, 1, 0, 1   ; Pink Noise LP Filter
chn_k "HPF", 1, 2, 0, 0, 1   ; Pink Noise HP Filter
chn_k "Input", 1, 1, 0, 0, 1   ; 0 Impulse · 1 Pink Noise
; @group Q 1–24
chn_k "Q01", 1, 2, 1, 0.0001, 1   ; 01
chn_k "Q02", 1, 2, 1, 0.0001, 1   ; 01
chn_k "Q03", 1, 2, 1, 0.0001, 1   ; 02
chn_k "Q04", 1, 2, 1, 0.0001, 1   ; 03
chn_k "Q05", 1, 2, 1, 0.0001, 1   ; 04
chn_k "Q06", 1, 2, 1, 0.0001, 1   ; 05
chn_k "Q07", 1, 2, 1, 0.0001, 1   ; 06
chn_k "Q08", 1, 2, 1, 0.0001, 1   ; 07
chn_k "Q09", 1, 2, 1, 0.0001, 1   ; 08
chn_k "Q10", 1, 2, 1, 0.0001, 1   ; 09
chn_k "Q11", 1, 2, 1, 0.0001, 1   ; 10
chn_k "Q12", 1, 2, 1, 0.0001, 1   ; 11
chn_k "Q13", 1, 2, 1, 0.0001, 1   ; 12
chn_k "Q14", 1, 2, 1, 0.0001, 1   ; 13
chn_k "Q15", 1, 2, 1, 0.0001, 1   ; 14
chn_k "Q16", 1, 2, 1, 0.0001, 1   ; 15
chn_k "Q17", 1, 2, 1, 0.0001, 1   ; 16
chn_k "Q18", 1, 2, 1, 0.0001, 1   ; 17
chn_k "Q19", 1, 2, 1, 0.0001, 1   ; 18
chn_k "Q20", 1, 2, 1, 0.0001, 1   ; 19
chn_k "Q21", 1, 2, 1, 0.0001, 1   ; 20
chn_k "Q22", 1, 2, 1, 0.0001, 1   ; 21
chn_k "Q23", 1, 2, 1, 0.0001, 1   ; 22
chn_k "Q24", 1, 2, 1, 0.0001, 1   ; 23
; @group Amp 1–24
chn_k "Amp01", 1, 2, 1, 0.0001, 1   ; 01
chn_k "Amp02", 1, 2, 1, 0.0001, 1   ; 01
chn_k "Amp03", 1, 2, 1, 0.0001, 1   ; 02
chn_k "Amp04", 1, 2, 1, 0.0001, 1   ; 03
chn_k "Amp05", 1, 2, 1, 0.0001, 1   ; 04
chn_k "Amp06", 1, 2, 1, 0.0001, 1   ; 05
chn_k "Amp07", 1, 2, 1, 0.0001, 1   ; 06
chn_k "Amp08", 1, 2, 1, 0.0001, 1   ; 07
chn_k "Amp09", 1, 2, 1, 0.0001, 1   ; 08
chn_k "Amp10", 1, 2, 1, 0.0001, 1   ; 09
chn_k "Amp11", 1, 2, 1, 0.0001, 1   ; 10
chn_k "Amp12", 1, 2, 1, 0.0001, 1   ; 11
chn_k "Amp13", 1, 2, 1, 0.0001, 1   ; 12
chn_k "Amp14", 1, 2, 1, 0.0001, 1   ; 13
chn_k "Amp15", 1, 2, 1, 0.0001, 1   ; 14
chn_k "Amp16", 1, 2, 1, 0.0001, 1   ; 15
chn_k "Amp17", 1, 2, 1, 0.0001, 1   ; 16
chn_k "Amp18", 1, 2, 1, 0.0001, 1   ; 17
chn_k "Amp19", 1, 2, 1, 0.0001, 1   ; 18
chn_k "Amp20", 1, 2, 1, 0.0001, 1   ; 19
chn_k "Amp21", 1, 2, 1, 0.0001, 1   ; 20
chn_k "Amp22", 1, 2, 1, 0.0001, 1   ; 21
chn_k "Amp23", 1, 2, 1, 0.0001, 1   ; 22
chn_k "Amp24", 1, 2, 1, 0.0001, 1   ; 23
; @group Ratio 1–24
chn_k "Ratio01", 1, 1, 100, 0, 5000   ; 01
chn_k "Ratio02", 1, 1, 200, 0, 5000   ; 02
chn_k "Ratio03", 1, 1, 300, 0, 5000   ; 03
chn_k "Ratio04", 1, 1, 400, 0, 5000   ; 04
chn_k "Ratio05", 1, 1, 500, 0, 5000   ; 05
chn_k "Ratio06", 1, 1, 600, 0, 5000   ; 06
chn_k "Ratio07", 1, 1, 700, 0, 5000   ; 07
chn_k "Ratio08", 1, 1, 800, 0, 5000   ; 08
chn_k "Ratio09", 1, 1, 900, 0, 5000   ; 09
chn_k "Ratio10", 1, 1, 1000, 0, 5000   ; 10
chn_k "Ratio11", 1, 1, 1100, 0, 5000   ; 11
chn_k "Ratio12", 1, 1, 1200, 0, 5000   ; 12
chn_k "Ratio13", 1, 1, 1300, 0, 5000   ; 13
chn_k "Ratio14", 1, 1, 1400, 0, 5000   ; 14
chn_k "Ratio15", 1, 1, 1500, 0, 5000   ; 15
chn_k "Ratio16", 1, 1, 1600, 0, 5000   ; 16
chn_k "Ratio17", 1, 1, 1700, 0, 5000   ; 17
chn_k "Ratio18", 1, 1, 1800, 0, 5000   ; 18
chn_k "Ratio19", 1, 1, 1900, 0, 5000   ; 19
chn_k "Ratio20", 1, 1, 2000, 0, 5000   ; 20
chn_k "Ratio21", 1, 1, 2100, 0, 5000   ; 21
chn_k "Ratio22", 1, 1, 2200, 0, 5000   ; 22
chn_k "Ratio23", 1, 1, 2300, 0, 5000   ; 23
chn_k "Ratio24", 1, 1, 2400, 0, 5000   ; 24

opcode	modemodule, 0, akiii	;MODE UDO (K-RATE BASE FREQUENCY) - USED FOR NON-MIDI MODE 
	ain, kbase, icount, ialgfn, imodes  xin						;NAME INPUT VARIABLES
	krto		table	icount-1, ialgfn						;READ FREQUENCY RATIO FOR CURRENT MODE ACCORDING TO ITERATION COUNTER
	kfrq		=		krto * kbase							;DERIVE MODAL FREQUENCY FROM PRODUCT OF RATIO AND BASE FREQUENCY

	if	kfrq > 14000 || krto = 0	goto	SKIP						;LIMIT MODAL FREQUENCY UPPER LIMIT TO PREVENT EXPLOSIONS BY SKIPPING CODE IF MAXIMUM VALUE IS EXCEEDED (WITH A LITTLE HEADROOM)
		kQ		table	icount-1, giQs
		kAmp		table	icount-1, giAmps
		a1		mode		ain, kfrq, gkQ*kQ					;CREATE MODE SIGNAL
				zawm		a1*kAmp, 0						;MIX MODE SIGNAL INTO THE ACCUMULATING ZAK AUDIO CHANNEL 
		icount	=	icount + 1							;INCREMENT COUNTER IN PREPARTION FOR NEXT MODE
		if	icount <= imodes	then							;IF ALL THE MODES IN THIS CURRENT INSTRUMENT HAVE NOT YET BEEN CREATED...
			modemodule	ain, kbase, icount, ialgfn, imodes		;...CALL modemodule UDO AGAIN WITH INCREMENTED COUNTER
		endif											;END OF CONDITIONAL BRANCHING
	SKIP:												;LABEL 'SKIP'
endop													;END OF UDO

opcode	modemodulei, 0, aiiii	;MODE UDO (I-RATE BASE FREQUENCY) - USED FOR MIDI MODE 
	ain, ibase, icount, ialgfn, imodes  xin						;NAME INPUT VARIABLES
	irto		table	icount-1, ialgfn						;READ FREQUENCY RATIO FOR CURRENT MODE ACCORDING TO ITERATION COUNTER
	ifrq		=		irto * ibase							;DERIVE MODAL FREQUENCY FROM PRODUCT OF RATIO AND BASE FREQUENCY

	if	ifrq > 14000	goto	SKIP								;LIMIT MODAL FREQUENCY UPPER LIMIT TO PREVENT EXPLOSIONS BY SKIPPING CODE IF MAXIMUM VALUE IS EXCEEDED (WITH A LITTLE HEADROOM)
		a1		mode		ain, ifrq, gkQ						;CREATE MODE SIGNAL
				zawm		a1, 0							;MIX MODE SIGNAL INTO THE ACCUMULATING ZAK AUDIO CHANNEL 
		icount	=	icount + 1							;INCREMENT COUNTER IN PREPARTION FOR NEXT MODE
		if	icount <= imodes	then							;IF ALL THE MODES IN THIS CURRENT INSTRUMENT HAVE NOT YET BEEN CREATED...
			modemodulei	ain, ibase, icount, ialgfn, imodes		;...CALL modemodule UDO AGAIN WITH INCREMENTED COUNTER
		endif											;END OF CONDITIONAL BRANCHING
	SKIP:												;LABEL 'SKIP'
endop

opcode	dopplerUDO, aa, akkk	;DOPPLER UDO
	ain, krate, kDopDep, kPanDep  xin							;NAME INPUT VARIABLES
			setksmps	1									;CONTROL RATE WITHIN UDO IS 1
	ioffset	init		ksmps/sr								;DELAY OFFSET TIME
	adlt		oscil	kDopDep,krate,gisine					;MODULATING DELAY TIME
	kpan		oscil	kPanDep,krate,gisine					;MODULATING PANNING VARIABLE
	abuf		delayr	(0.01)+ioffset							;SET FOR MAXIMUM POSSIBLE DELAY TIME
	atap		deltap3	adlt+kDopDep+ioffset					;TAP THE DELAY BUFFER
			delayw	ain									;WRITE AUDIO INTO DELAY BUFFER
	a1,a2	pan2		atap, kpan + 0.5 + kPanDep				;PAN AUDIO FROM DELAY TAP
			xout		a1, a2								;SEND AUDIO TO CALLER INSTRUMENT
endop													;END OF UDO

opcode	reverbsr, aa, aakk		;REVERB UDO (USE OF A UDO FOR REVERB IS TO ALLOW THE SETTING OF A K-RATE INDEPENDENT OF THE GLOBAL K-RATE
				setksmps	1								;CONTROL RATE WITHIN UDO IS 1
	ainsigL, ainsigR, kfblvl, kfco	xin						;NAME INPUT VARIABLES
	arvbL, arvbR 	reverbsc	ainsigL, ainsigR, kfblvl, kfco		;USE reverbsc OPCODE
				xout		arvbL, arvbR						;SEND AUDIO TO CALLER INSTRUMENT
endop													;END OF UDO
;=================================================================================================================================================================================

;declare software channels to GUI
chn_k "BaseFreq_Value", 2
chn_k "Q_Value", 2
chn_k "LPF_Value", 2
chn_k "HPF_Value", 2



instr	10	;GUI
	ktrig	metro	10
	if (ktrig == 1)	then
		gkinput	chnget	"Input"
		gksound	chnget	"Sound"
		gkmodes	chnget	"Modes"
		gkDopOn	chnget	"Doppler"

		;MODAL FREQUENCY RATIO INPUT BOXES FOR USER DEFINABLE ALGORITHM (ALGORITHM 21)
		gkrto1	chnget	"Ratio01"
		gkrto2	chnget	"Ratio02"
		gkrto3	chnget	"Ratio03"
		gkrto4	chnget	"Ratio04"
		gkrto5	chnget	"Ratio05"
		gkrto6	chnget	"Ratio06"
		gkrto7	chnget	"Ratio07"
		gkrto8	chnget	"Ratio08"
		gkrto9	chnget	"Ratio09"
		gkrto10	chnget	"Ratio10"
		gkrto11	chnget	"Ratio11"
		gkrto12	chnget	"Ratio12"
		gkrto13	chnget	"Ratio13"
		gkrto14	chnget	"Ratio14"
		gkrto15	chnget	"Ratio15"
		gkrto16	chnget	"Ratio16"
		gkrto17	chnget	"Ratio17"
		gkrto18	chnget	"Ratio18"
		gkrto19	chnget	"Ratio19"
		gkrto20	chnget	"Ratio20"
		gkrto21	chnget	"Ratio21"
		gkrto22	chnget	"Ratio22"
		gkrto23	chnget	"Ratio23"
		gkrto24	chnget	"Ratio24"

		gkrto1	=	gkrto1 * 0.01
		gkrto2	=	gkrto2 * 0.01
		gkrto3	=	gkrto3 * 0.01
		gkrto4	=	gkrto4 * 0.01
		gkrto5	=	gkrto5 * 0.01
		gkrto6	=	gkrto6 * 0.01
		gkrto7	=	gkrto7 * 0.01
		gkrto8	=	gkrto8 * 0.01
		gkrto9	=	gkrto9 * 0.01
		gkrto10	=	gkrto10 * 0.01
		gkrto11	=	gkrto11 * 0.01
		gkrto12	=	gkrto12 * 0.01
		gkrto13	=	gkrto13 * 0.01
		gkrto14	=	gkrto14 * 0.01
		gkrto15	=	gkrto15 * 0.01
		gkrto16	=	gkrto16 * 0.01
		gkrto17	=	gkrto17 * 0.01
		gkrto18	=	gkrto18 * 0.01
		gkrto19	=	gkrto19 * 0.01
		gkrto20	=	gkrto20 * 0.01
		gkrto21	=	gkrto21 * 0.01
		gkrto22	=	gkrto22 * 0.01
		gkrto23	=	gkrto23 * 0.01
		gkrto24	=	gkrto24 * 0.01

		;SLIDERS
		kbase	chnget	"BaseFreq"
		gkbase	tablei	kbase, giExp1, 1
				chnset	gkbase, "BaseFreq_Value"
		kQ		chnget	"Q"
		gkQ		tablei	kQ, giExp2, 1
				chnset	gkQ, "Q_Value"
		gkdensity	chnget	"Density"
		kPinkLP	chnget	"LPF"
		gkPinkLP	tablei	kPinkLP, giExp3, 1
				chnset gkPinkLP, "LPF_Value"
		kPinkHP	chnget	"HPF"
		gkPinkHP	tablei	kPinkHP, giExp3, 1
				chnset gkPinkHP, "HPF_Value"
		gkDopRate	chnget	"Rate"
		gkDopDep	chnget	"DopplerDepth"
		gkPanDep	chnget	"PanDepth"
		gkRvbSnd	chnget	"RvbSend"
		gkRvbSze	chnget	"RvbSize"
		gkOutGain	chnget	"OutGain"

		;Q sliders
		gkQ1		chnget	"Q01"
		gkQ2		chnget	"Q02"
		gkQ3		chnget	"Q03"
		gkQ4		chnget	"Q04"
		gkQ5		chnget	"Q05"
		gkQ6		chnget	"Q06"
		gkQ7		chnget	"Q07"
		gkQ8		chnget	"Q08"
		gkQ9		chnget	"Q09"
		gkQ10	chnget	"Q10"
		gkQ11	chnget	"Q11"
		gkQ12	chnget	"Q12"
		gkQ13	chnget	"Q13"
		gkQ14	chnget	"Q14"
		gkQ15	chnget	"Q15"
		gkQ16	chnget	"Q16"
		gkQ17	chnget	"Q17"
		gkQ18	chnget	"Q18"
		gkQ19	chnget	"Q19"
		gkQ20	chnget	"Q20"
		gkQ21	chnget	"Q21"
		gkQ22	chnget	"Q22"
		gkQ23	chnget	"Q23"
		gkQ24	chnget	"Q24"

		;Amp sliders
		gkAmp1	chnget	"Amp01"
		gkAmp2	chnget	"Amp02"
		gkAmp3	chnget	"Amp03"
		gkAmp4	chnget	"Amp04"
		gkAmp5	chnget	"Amp05"
		gkAmp6	chnget	"Amp06"
		gkAmp7	chnget	"Amp07"
		gkAmp8	chnget	"Amp08"
		gkAmp9	chnget	"Amp09"
		gkAmp10	chnget	"Amp10"
		gkAmp11	chnget	"Amp11"
		gkAmp12	chnget	"Amp12"
		gkAmp13	chnget	"Amp13"
		gkAmp14	chnget	"Amp14"
		gkAmp15	chnget	"Amp15"
		gkAmp16	chnget	"Amp16"
		gkAmp17	chnget	"Amp17"
		gkAmp18	chnget	"Amp18"
		gkAmp19	chnget	"Amp19"
		gkAmp20	chnget	"Amp20"
		gkAmp21	chnget	"Amp21"
		gkAmp22	chnget	"Amp22"
		gkAmp23	chnget	"Amp23"
		gkAmp24	chnget	"Amp24"

		ktrig1	changed	gksound		;IF SOUND CHOICE CHANGES GENERATE A MOMENTARY '1' (BANG)
		if	ktrig1=1	then
			reinit	RESTART
		endif
		RESTART:
		if		i(gksound)==0	then		;Single
			iBase	=	0.5077195	;330
			iQ		=	0.6666600	;1000
		elseif	i(gksound)==1	then		;Dahina
			iBase	=	0.3648900	;150
			iQ		=	0.2329580	;50
		elseif	i(gksound)==2	then		;Banyan
			iBase	=	0.5183400	;350
			iQ		=	0.5491000	;444
		elseif	i(gksound)==3	then		;Xylophone
			iBase	=	0.3765900	;160
			iQ		=	0.4336500	;200
		elseif	i(gksound)==4	then		;Tibetan Bowl (180mm)
			iBase	=	0.4350800	;221
			iQ		=	0.7808000	;2200
		elseif	i(gksound)==5	then		;Spinel Sphere
			iBase	=	0.7079800	;997.25
			iQ		=	0.3010000	;80
		elseif	i(gksound)==6	then		;Pot Lid
			iBase	=	0.4574400	;250
			iQ		=	0.7254200	;1500
		elseif	i(gksound)==7	then		;Red Cedar Wood Plate
			iBase	=	0.6439000	;700
			iQ		=	0.3333200	;100
		elseif	i(gksound)==8	then		;Tubular Bell
			iBase	=	0.5585450	;437
			iQ		=	0.7669800	;2000
		elseif	i(gksound)==9	then		;Redwood Wood Plate
			iBase	=	0.7084800	;1000
			iQ		=	0.3333200	;100
		elseif	i(gksound)==10	then		;Douglas Fir Wood Plate
			iBase	=	0.7415300	;1200
			iQ		=	0.3920000	;150
		elseif	i(gksound)==11	then		;Uniform Wooden Bar
			iBase	=	0.6439000	;700
			iQ		=	0.4923900	;300
		elseif	i(gksound)==12	then		;Uniform Aluminium Bar
			iBase	=	0.5060400	;327
			iQ		=	0.6666600	;1000
		elseif	i(gksound)==13	then		;Vibraphone 1
			iBase	=	0.5598000	;440
			iQ		=	0.7669800	;2000
		elseif	i(gksound)==14	then		;Vibraphone 2
			iBase	=	0.5598000	;440
			iQ		=	0.7669800	;2000
		elseif	i(gksound)==15	then		;Chalandi Plates
			iBase	=	0.2049000	;62
			iQ		=	0.5662750	;500
		elseif	i(gksound)==16	then		;Tibetan Bowl (152mm)
			iBase	=	0.4987000	;314
			iQ		=	0.7808000	;2200
		elseif	i(gksound)==17	then		;Tibetan Bowl (140mm)
			iBase	=	0.5928300	;528
			iQ		=	0.7808000	;2200
		elseif	i(gksound)==18	then		;Wine Glass
			iBase	=	0.7048270	;980
			iQ		=	0.7253370	;1500
		elseif	i(gksound)==19	then		;Small Hand Bell
			iBase	=	0.7577000	;1312
			iQ		=	0.7992690	;2500
		elseif	i(gksound)==20	then		;User
			iBase	=	0.7577000	;User value
			iQ		=	0.7992690	;User value
		endif

		gialgfn	init		girtos1+i(gksound)				;MODAL ALGORITHM FUNCTION TABLE NUMBER
		gimodes	=		ftlen(gialgfn)					;FIND THE NUMBER OF MODES IN CURRENT INSTRUMENT FROM FUNCTION TABLE

				event_i	"i", 11, 0, 0.01, iBase, iQ, gimodes
	endif
endin

instr	11	;outvalue_i
			chnset p4, "BaseFreq"
			chnset p5, "Q"
			chnset p6, "Modes"
			turnoff
endin

instr	12	;INIT
;Init of Modal Ratios
	;cdp-web: chnset 100, "Ratio01";scale is x 100 in Scroll Number box   ; (now this parameter's default)
	;cdp-web: chnset 200, "Ratio02"   ; (now this parameter's default)
	;cdp-web: chnset 300, "Ratio03"   ; (now this parameter's default)
	;cdp-web: chnset 400, "Ratio04"   ; (now this parameter's default)
	;cdp-web: chnset 500, "Ratio05"   ; (now this parameter's default)
	;cdp-web: chnset 600, "Ratio06"   ; (now this parameter's default)
	;cdp-web: chnset 700, "Ratio07"   ; (now this parameter's default)
	;cdp-web: chnset 800, "Ratio08"   ; (now this parameter's default)
	;cdp-web: chnset 900, "Ratio09"   ; (now this parameter's default)
	;cdp-web: chnset 1000, "Ratio10"   ; (now this parameter's default)
	;cdp-web: chnset 1100, "Ratio11"   ; (now this parameter's default)
	;cdp-web: chnset 1200, "Ratio12"   ; (now this parameter's default)
	;cdp-web: chnset 1300, "Ratio13"   ; (now this parameter's default)
	;cdp-web: chnset 1400, "Ratio14"   ; (now this parameter's default)
	;cdp-web: chnset 1500, "Ratio15"   ; (now this parameter's default)
	;cdp-web: chnset 1600, "Ratio16"   ; (now this parameter's default)
	;cdp-web: chnset 1700, "Ratio17"   ; (now this parameter's default)
	;cdp-web: chnset 1800, "Ratio18"   ; (now this parameter's default)
	;cdp-web: chnset 1900, "Ratio19"   ; (now this parameter's default)
	;cdp-web: chnset 2000, "Ratio20"   ; (now this parameter's default)
	;cdp-web: chnset 2100, "Ratio21"   ; (now this parameter's default)
	;cdp-web: chnset 2200, "Ratio22"   ; (now this parameter's default)
	;cdp-web: chnset 2300, "Ratio23"   ; (now this parameter's default)
	;cdp-web: chnset 2400, "Ratio24"   ; (now this parameter's default)

;Init of Q sliders
	;cdp-web: chnset 1.0, "Q01"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Q02"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Q03"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Q04"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Q05"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Q06"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Q07"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Q08"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Q09"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Q10"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Q11"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Q12"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Q13"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Q14"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Q15"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Q16"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Q17"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Q18"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Q19"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Q20"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Q21"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Q22"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Q23"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Q24"   ; (now this parameter's default)

;Init of Amp  Ratios
	;cdp-web: chnset 1.0, "Amp01"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Amp02"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Amp03"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Amp04"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Amp05"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Amp06"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Amp07"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Amp08"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Amp09"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Amp10"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Amp11"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Amp12"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Amp13"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Amp14"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Amp15"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Amp16"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Amp17"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Amp18"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Amp19"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Amp20"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Amp21"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Amp22"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Amp23"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "Amp24"   ; (now this parameter's default)

	;cdp-web: chnset 4, "Sound"   ; (now this parameter's default)
	;cdp-web: chnset 1, "Density"   ; (now this parameter's default)
	;cdp-web: chnset 0.5, "Rate"   ; (now this parameter's default)
	;cdp-web: chnset 0.0001, "DopplerDepth"   ; (now this parameter's default)
	;cdp-web: chnset 0.1, "PanDepth"   ; (now this parameter's default)
	;cdp-web: chnset 0.3, "RvbSend"   ; (now this parameter's default)
	;cdp-web: chnset 0.8, "RvbSize"   ; (now this parameter's default)
	;cdp-web: chnset 0.5, "OutGain"   ; (now this parameter's default)
	;cdp-web: chnset 1.0, "LPF";20000 Hz   ; (now this parameter's default)
	;cdp-web: chnset 0.0, "HPF";20 Hz   ; (now this parameter's default)
endin

instr	99	;WRITE VALUES TO TABLES
	;DEFINE MACRO CONTAINING CODE FOR WRITING GUI VARIABLES INTO TABLE 
#define	WRITE_TO_TABLE(N)
	#
	tablew	gkQ$N, $N-1, giQs						;WRITE GUI SLIDER VARIABLE INTO TABLE
	tablew	gkAmp$N, $N-1, giAmps					;WRITE GUI SLIDER VARIABLE INTO TABLE
	tablew	gkrto$N, $N-1, girtos21					;WRITE GUI SLIDER VARIABLE INTO TABLE
	#
	$WRITE_TO_TABLE(1) 
	$WRITE_TO_TABLE(2) 
	$WRITE_TO_TABLE(3) 
	$WRITE_TO_TABLE(4) 
	$WRITE_TO_TABLE(5) 
	$WRITE_TO_TABLE(6) 
	$WRITE_TO_TABLE(7) 
	$WRITE_TO_TABLE(8) 
	$WRITE_TO_TABLE(9) 
	$WRITE_TO_TABLE(10)
	$WRITE_TO_TABLE(11)
	$WRITE_TO_TABLE(12)
	$WRITE_TO_TABLE(13)
	$WRITE_TO_TABLE(14)
	$WRITE_TO_TABLE(15)
	$WRITE_TO_TABLE(16)
	$WRITE_TO_TABLE(17)
	$WRITE_TO_TABLE(18)
	$WRITE_TO_TABLE(19)
	$WRITE_TO_TABLE(20)
	$WRITE_TO_TABLE(21)
	$WRITE_TO_TABLE(22)
	$WRITE_TO_TABLE(23)
	$WRITE_TO_TABLE(24)
endin

instr	1	;MIDI ACTIVATED INSTRUMENT
	kamp		init		1											;CONSTANT STRIKE AMPLITUDE
	apulse	mpulse	kamp, 0										;STRIKE IMPULSE
	icfoct	veloc	8,13											;SET CUTOFF FREQUENCY FOR FILTERING STRIKE IMPULSE ACCORDING TO KEY VELOCITY
	apulse	butlp	apulse,cpsoct(icfoct)							;FILTER STRIKE IMPULSE

	ibase	cpsmidi												;BASE FREQUENCY FOR MODE RESONATORS DERIVED FROM MIDI NOTE NUMBER
	icount	init		1											;INITIALIZE COUNTER USED INB COUNTING OUT THE REQUIRED NUMBER OF MODES
			modemodulei	apulse, ibase, icount, gialgfn, gimodes			;CALL modemodule USER DEFINED OPCODE
	aout		zar		0											;READ FROM ACCUMULATED ZAK CHANNEL
	idur		init		(i(gkQ)/ibase)*2								;ESTIMATE NOTE DURATION
			xtratim	idur											;EXTEND NOTE BEYOND MIDI NOTE OFF
	aout		=		(aout*gkOutGain) / gimodes

	if	gkDopOn=1	then												;IF 'Doppler' SWITCH IS 'ON'... 
		a1,a2	dopplerUDO	aout, gkDopRate, gkDopDep, gkPanDep		;CALL 'dopplerUDO' UDO
				outch 1, a1
				outch 2, a2 ;SEND AUDIO TO OUTPUTS                                                
				zawm			a1*gkRvbSnd, 1							;SEND SOME OF THE AUDIO TO THE REVERB VIA ZAK PATCHING (LEFT CHANNEL) 
				zawm			a2*gkRvbSnd, 2                     		;SEND SOME OF THE AUDIO TO THE REVERB VIA ZAK PATCHING (RIGHT CHANNEL)
	else                                               				     ;OTHERWISE...                                                         
				outch 1, aout
				outch 2, aout ;SEND AUDIO TO OUTPUTS                                                
				zawm			aout*gkRvbSnd, 1						;SEND SOME OF THE AUDIO TO THE REVERB VIA ZAK PATCHING (LEFT CHANNEL) 
				zawm			aout*gkRvbSnd, 2						;SEND SOME OF THE AUDIO TO THE REVERB VIA ZAK PATCHING (RIGHT CHANNEL)
	endif														;END OF CONDITIONAL BRANCH                                            
			zacl		0, 0	
endin

instr	2	;GUI MODE RESONATORS INSTRUMENT (CALLS A UDO MULTIPLE TIMES ACCORDING TO THE NUMBER OF MODES IN THE SELECTED MODE ALGORITHM)
	kporttime		linseg	0,0.01,0.01								;CREATE A RAMPING UP ENVELOPE
	if 	gkinput==0	then
		;GENERATE AN IMPULSE SIGNAL===============================================================================================================================================
		kintvl	random	0.05, 0.3									;RANDOMIZED INTERVAL BETWEEN STRIKES
		kamp		init		1										;CONSTANT STRIKE AMPLITUDE
		apulse	mpulse	 kamp, kintvl*(1/gkdensity)					;STRIKE IMPULSE
		kcfoct	randomi	4,12,5									;RANDOMIZE CUTOFF FREQUENCY FOR FILTERING STRIKE IMPULSE
		apulse	butlp	apulse,cpsoct(kcfoct)						;FILTER STRIKE IMPULSE
		;=========================================================================================================================================================================
	else
		apulse	pinkish	0.1										;A PINK NOISE SIGNAL
		kPinkLP	portk	gkPinkLP, kporttime							;SMOOTH GUI SLIDER VARIABLE
		kPinkHP	portk	gkPinkHP, kporttime							;SMOOTH GUI SLIDER VARIABLE
		apulse	butlp	apulse, kPinkLP							;APPLY FILTER TO PINK NOISE SIGNAL
		apulse	buthp	apulse, kPinkHP							;APPLY FILTER TO PINK NOISE SIGNAL
	endif

	kbase	portk	gkbase, kporttime								;APPLY PORTAMENTO SMOOTHING TO GUI SLIDER VARIABLE

	ktrig	changed	gksound										;IF SOUND CHOICE CHANGES GENERATE A MOMENTARY '1' (BANG)
	if	ktrig=1	then												;IF A TRIGGER HAS BEEN GENERATED...
		reinit	RESTART											;BEGIN A REINITIALIZATION PASS FROM LABEL RESTART
	endif														;END OF CONDITIONAL BRANCHING
	RESTART:														;LABEL 'RESTART'
	icount	init		1											;INITIALIZE COUNTER USED INB COUNTING OUT THE REQUIRED NUMBER OF MODES
			modemodule	apulse, kbase, icount, gialgfn, gimodes			;CALL modemodule USER DEFINED OPCODE
	aout		zar		0											;READ FROM ACCUMULATED ZAK CHANNEL
	aout		=		(aout * gkOutGain) / gimodes						;RESCALE AMPLITUDE OF AUDIO SIGNAL ACCORDING TO NUMBER OF MODES PRESENT AND RESCALE ALSO ACCORDING TO 'Output Gain' SLIDER
			rireturn												;RETURN FROM REINITIALIZATION PASS
	if	gkDopOn=1	then												;IF 'Doppler' SWITCH IS 'ON'...                                       
		a1,a2	dopplerUDO	aout, gkDopRate, gkDopDep, gkPanDep		;CALL 'dopplerUDO' UDO                                           
			outch 1, a1
			outch 2, a2 ;SEND AUDIO TO OUTPUTS                                                
			zawm		a1 * gkRvbSnd, 1								;SEND SOME OF THE AUDIO TO THE REVERB VIA ZAK PATCHING (LEFT CHANNEL) 
			zawm		a2 * gkRvbSnd, 2								;SEND SOME OF THE AUDIO TO THE REVERB VIA ZAK PATCHING (RIGHT CHANNEL)
	else															;OTHERWISE...                                                         
			outch 1, aout
			outch 2, aout ;SEND AUDIO TO OUTPUTS                                                
			zawm		aout * gkRvbSnd, 1								;SEND SOME OF THE AUDIO TO THE REVERB VIA ZAK PATCHING (LEFT CHANNEL) 
			zawm		aout * gkRvbSnd, 2								;SEND SOME OF THE AUDIO TO THE REVERB VIA ZAK PATCHING (RIGHT CHANNEL)
	endif														;END OF CONDITIONAL BRANCH                                            
			zacl		0, 0											;CLEAR ZAK AUDIO CHANNELS FROM 0 - 0                                  
endin

instr	1000	;REVERB	
	ainL			zar		1										;READ IN AUDIO FROM ZAK CHANNELS
	ainR			zar		2										;READ IN AUDIO FROM ZAK CHANNELS
				denorm	ainL, ainR								;...DENORMALIZE BOTH CHANNELS OF AUDIO SIGNAL
	arvbL, arvbR 	reverbsr 	ainL, ainR, gkRvbSze, 10000					;CREATE REVERBERATED SIGNAL (USING UDO DEFINED ABOVE)
				outch 1, arvbL
				outch 2, arvbR ;SEND AUDIO TO OUTPUTS
				zacl		1,2										;CLEAR ZAK AUDIO CHANNELS
endin
</CsInstruments>
<CsScore>
;INSTR | START | DURATION
i 10		0.0	   3600	;GUI
i 12		0.0     0.01	;INIT

i 99 	0.0     3600	;UPDATE FUNCTION TABLES FOR INDIVIDUAL Q CONTROL AND AMPLITUDE CONTROL
i 1000	0.0     3600	;REVERB
; (was the "On / Off (MIDI)" button)
i2 0.1 -1
</CsScore>
</CsoundSynthesizer>
