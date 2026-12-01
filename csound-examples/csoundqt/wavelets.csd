<CsoundSynthesizer>
<CsOptions>

</CsOptions>
<CsInstruments>
; wavelets — CsoundQt examples: McCurdy Collection/GranularSynthesis/wavelets.csd
; Author: Iain McCurdy. Licence: GPL-3.0 or LGPL-2.1 (CsoundQt examples), used here under LGPL-2.1-or-later.
; Adapted for cdp-web (defaults from CsoundQt preset 0; GUI controls → chn_k parameters). The original GUI section is not included.

sr 		= 44100	;SAMPLE RATE
ksmps 	= 1		;KR MUST EQUAL SR SO THEREFORE KSMPS MUST BE 1
nchnls	= 2		;NUMBER OF CHANNELS (2=STEREO)
0dbfs	= 1		;MAXIMUM AMPLITUDE REGARDLESS OF BIT DEPTH


gaL		init		0
gaR		init		0

giwave	ftgen	1,0,4096,10,1
;TABLES FOR EXP SLIDER
giExp1	ftgen	0, 0, 129, -25, 0, 0.1, 128, 5000.0
giExp2	ftgen	0, 0, 129, -25, 0, 0.01, 128, 2.0
giExp3	ftgen	0, 0, 129, -25, 0, 0.0000001, 128, 0.1


; ---- parameters (were GUI controls): automatable in the node ----
chn_k "FundMin", 1, 2, 0.1487, 0, 1   ; Output Gain
chn_k "FundMax", 1, 2, 0.59130001, 0, 1   ; Output Gain
chn_k "FundRateMin", 1, 2, 0.368, 0, 1   ; FundRateMin
chn_k "FundRateMax", 1, 2, 0.565, 0, 1   ; Fund. Rand Range
chn_k "FundDeReg", 1, 2, 0, 0, 1   ; Fund. De-regulate
chn_k "FormMin", 1, 2, 5, 4, 14   ; Fund. Rand. Rate
chn_k "FormMax", 1, 2, 12, 4, 14   ; Fund. De-regulate
chn_k "FormRateMin", 1, 2, 0.07, 0.01, 2   ; Fund. De-regulate
chn_k "FormRateMax", 1, 2, 0.2, 0.01, 2   ; Form. Rand. Range
chn_k "FormDeReg", 1, 2, 0.001, 0, 5   ; Form. De-regulate
chn_k "RvbSend", 1, 2, 0.40000001, 0, 1   ; Rvb Send
chn_k "RvbTime", 1, 2, 0.85000002, 0, 1   ; Rvb Time
chn_k "AmpModDepth", 1, 2, 0.2, 0, 1   ; Amp. Mod. Depth
chn_k "PanModDepth", 1, 2, 0.40000001, 0, 0.5   ; Pan. Mod. Depth
chn_k "OutGain", 1, 2, 0.2, 0, 0.2   ; Output Gain
chn_k "NumWavelets", 1, 1, 15, 1, 64   ; Num. Wavelets
; @group Amp 1–20
chn_k "Amp01", 1, 2, 1, 0, 1   ; Amp01
chn_k "Amp02", 1, 2, 0, 0, 1   ; Amp02
chn_k "Amp03", 1, 2, 0, 0, 1   ; Amp03
chn_k "Amp04", 1, 2, 0.80000001, 0, 1   ; Amp04
chn_k "Amp05", 1, 2, 0, 0, 1   ; Amp05
chn_k "Amp06", 1, 2, 0, 0, 1   ; Amp06
chn_k "Amp07", 1, 2, 0.5, 0, 1   ; Amp07
chn_k "Amp08", 1, 2, 0, 0, 1   ; Amp08
chn_k "Amp09", 1, 2, 0, 0, 1   ; Amp09
chn_k "Amp10", 1, 2, 0, 0, 1   ; Amp10
chn_k "Amp11", 1, 2, 0, 0, 1   ; Amp11
chn_k "Amp12", 1, 2, 0, 0, 1   ; Amp12
chn_k "Amp13", 1, 2, 0, 0, 1   ; Amp13
chn_k "Amp14", 1, 2, 0, 0, 1   ; Amp14
chn_k "Amp15", 1, 2, 0, 0, 1   ; Amp15
chn_k "Amp16", 1, 2, 0, 0, 1   ; Amp16
chn_k "Amp17", 1, 2, 0, 0, 1   ; Amp17
chn_k "Amp18", 1, 2, 0, 0, 1   ; Amp18
chn_k "Amp19", 1, 2, 0, 0, 1   ; Amp19
chn_k "Amp20", 1, 2, 0.90909094, 0, 1   ; Amp20

instr	10	;GUI
	ktrig	metro	10
	if (ktrig == 1)	then
		;SLIDERS
		gkOutGain		chnget	"OutGain"
		kFundMin		chnget	"FundMin"
		gkFundMin		tablei	kFundMin, giExp1, 1
					chnset gkFundMin, "FundMin_Value"
		kFundMax		chnget	"FundMax"
		gkFundMax		tablei	kFundMax, giExp1, 1
					chnset gkFundMax, "FundMax_Value"
		kFundRateMin	chnget	"FundRateMin"
		gkFundRateMin	tablei	kFundRateMin, giExp2, 1
					chnset gkFundRateMin, "FundRateMin_Value"
		kFundRateMax	chnget	"FundRateMax"
		gkFundRateMax	tablei	kFundRateMax, giExp2, 1
					chnset gkFundRateMax, "FundRateMax_Value"
		kFundDeReg	chnget	"FundDeReg"
		gkFundDeReg	tablei	kFundDeReg, giExp3, 1
					chnset gkFundDeReg, "FundDeReg_Value"
		gkFormMin		chnget	"FormMin"
		gkFormMax		chnget	"FormMax"
		gkFormRateMin	chnget	"FormRateMin"
		gkFormRateMax	chnget	"FormRateMax"
		gkFormDeReg	chnget	"FormDeReg"
		gkRvbSnd		chnget	"RvbSend"
		gkRvbTim		chnget	"RvbTime"
		gkAmpModDep	chnget	"AmpModDepth"
		gkPanModDep	chnget	"PanModDepth"

		gkamp1		chnget	"Amp01"
		gkamp2		chnget	"Amp02"
		gkamp3		chnget	"Amp03"
		gkamp4		chnget	"Amp04"
		gkamp5		chnget	"Amp05"
		gkamp6		chnget	"Amp06"
		gkamp7		chnget	"Amp07"
		gkamp8		chnget	"Amp08"
		gkamp9		chnget	"Amp09"
		gkamp10		chnget	"Amp10"
		gkamp11		chnget	"Amp11"
		gkamp12		chnget	"Amp12"
		gkamp13		chnget	"Amp13"
		gkamp14		chnget	"Amp14"
		gkamp15		chnget	"Amp15"
		gkamp16		chnget	"Amp16"
		gkamp17		chnget	"Amp17"
		gkamp18		chnget	"Amp18"
		gkamp19		chnget	"Amp19"
		gkamp20		chnget	"Amp20"
		;COUNTERS 
		gknum		chnget	"NumWavelets" 
	endif
endin

instr	1	; WAVELET GENERATING INSTRUMENT
	;GENERATE A TRIGGER IMPULSE (MOMENTARY '1' VALUE) IN kupdate IF ANY OF THE INPUT ARGUMENTS CHANGE
	kupdate		changed	gkamp1, gkamp2, gkamp3, gkamp6, gkamp5, gkamp6, gkamp7, gkamp8, gkamp9, gkamp10, gkamp11, gkamp12, gkamp13, gkamp14, gkamp15, gkamp16, gkamp17, gkamp18, gkamp19, gkamp20 
	if kupdate=1 then												;IF A TRIGGER IMPULSE HAS BEEN GENERATED...
				reinit	UPDATE									;...BEGIN AN INTIALISATION PASS FROM LABEL 'UPDATE'
		UPDATE:													;LABEL 'UPDATE'
		;CREATE A NEW FUNCTION TABLE TO BE USED BY THE AUDIO OSCILLLATOR IN INSTR 2
		giwave	ftgen	1,0,4096,10,i(gkamp1), i(gkamp2), i(gkamp3), i(gkamp6), i(gkamp5), i(gkamp6), i(gkamp7), i(gkamp8), i(gkamp9), i(gkamp10), i(gkamp11), i(gkamp12), i(gkamp13), i(gkamp14), i(gkamp15), i(gkamp16), i(gkamp17), i(gkamp18), i(gkamp19), i(gkamp20)
				rireturn											;RETURN FROM REINITIALISATION PASS
	endif

	krate	rspline	gkFundMin, gkFundMax, gkFundRateMin, gkFundRateMax	;RATE OF WAVELET GENERATION
	ktrigger	metro	krate										;GENERATE A STREAM OF TRIGGER IMPULSES '1' VALUES OVER A BED OF ZEROES
	koct		rspline	gkFormMin, gkFormMax, gkFormRateMin, gkFormRateMax	;PITCH OF THE WAVEFORM CONTAINED WITHIN THE WAVELET (IN oct FORMAT)
	kFormOS	gauss	gkFormDeReg
	kcps		=		cpsoct(koct+kFormOS)							;CONVERT oct FORMAT VARIABLE TO A cps FORMAT VARIABLE
	kamp		rspline	1-gkAmpModDep, 1, 0.05, 0.1						;AMPLITUDE OF WAVELET TRAIN DEFINED BY A RANDOM SPLINE
	kpan		rspline	0.5-gkPanModDep, 0.5+gkPanModDep, 0.1, 0.2			;PANNING OF WAVELET TRAIN DEFINED BY A RANDOM SPLINE
	kDelay	exprand	gkFundDeReg

	;GENERATE A WAVELET:
	;                                                 	  p4    p5    p6
			schedkwhen ktrigger, 0, 0, 2, kDelay, 0.001, kcps, kamp, kpan	;p3 IS IRRELEVANT AS IT WILL BE DEFINED IN INSTR 2
endin

instr	2	;WAVELET SOUNDING INSTRUMENT
	icps		=		p4
	p3		=		i(gknum)/icps									;NOTE DURATION WILL BE DESCRIBED AS A PRECISE NUMBER OF COMPLETE CYCLES OF THE OSCILLATOR WAVEFORM
	a1		poscil	gkOutGain*p5, icps, giwave
	
	aL,aR	pan2		a1, p6
			outch 1, aL
			outch 2, aR
	gaL		=		gaL+aL*gkRvbSnd
	gaR		=		gaR+aL*gkRvbSnd
endin

instr	4	;REVERB
				denorm	gaL, gaR
	aRvbL, aRvbR	reverbsc	gaL, gaR, gkRvbTim, 5000
				outch 1, aRvbL
				outch 2, aRvbR
				clear	gaL, gaR
endin

instr	11	;INIT
		chnset 0, "_SetPresetIndex"
endin
</CsInstruments>
<CsScore>
;INSTR | START | DURATION
i 10		0		3600		;GUI
i 11	     0		0.00		;INIT
i  4		0		3600		;REVERB
; (was the "On / Off" button)
i1 0.1 -1
</CsScore>
</CsoundSynthesizer>
