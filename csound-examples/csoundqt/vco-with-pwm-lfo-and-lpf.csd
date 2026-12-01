<CsoundSynthesizer>
<CsOptions>

</CsOptions>
<CsInstruments>
; vco with PWM LFO and LPF — CsoundQt examples: McCurdy Collection/SoundGenerators/vco_with_PWM_LFO_and_LPF.csd
; Author: Iain McCurdy. Licence: GPL-3.0 or LGPL-2.1 (CsoundQt examples), used here under LGPL-2.1-or-later.
; Adapted for cdp-web (GUI controls → chn_k parameters; init-time chnset values → parameter defaults). The original GUI section is not included.

sr		= 44100		;SAMPLE RATE
ksmps	= 16			;NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls	= 2			;NUMBER OF CHANNELS (2=STEREO)
0dbfs	= 1			;MAXIMUM SOUND INTENSITY LEVEL REGARDLESS OF BIT DEPTH


gisine	ftgen	0,0,131072,10,1						;TABLE THAT STORES A SINGLE CYCLE OF A SINE WAVE
giExp1	ftgen	0, 0, 129, -25, 0, 2.0, 128, 10000.0		;TABLE FOR EXP SLIDER


; ---- parameters (were GUI controls): automatable in the node ----
chn_k "Harmonics", 1, 2, 0.5, 0, 0.5   ; Number of Harmonics
chn_k "PW", 1, 2, 0.5, 0, 1   ; PWM Amount
chn_k "PWMAmount", 1, 2, 1, 0, 1   ; PWM Amount
chn_k "PWMWave", 1, 1, 0, 0, 5   ; PWM LFO Waveform :: 0 Sine · 1 Triangles · 2 Square (bipolar) · 3 S…
chn_k "Frequency", 1, 2, 0.45927, 0, 1   ; Frequency (Hertz)
chn_k "Leak", 1, 2, 0, 0, 1   ; Integrator Leak
chn_k "PWMSpeed", 1, 2, 0.15, 0.001, 10   ; PWM Speed
chn_k "MVCFCutoff", 1, 2, 12, 4, 14   ; Moog VCF Cutoff Frequency (CC#1)
chn_k "MVCFReso", 1, 2, 0.4, 0, 0.9   ; Moog VCF Resonance
chn_k "Waveform", 1, 1, 2, 0, 2   ; Waveform :: 0 Saw · 1 Square/PWM · 2 Triangle/Saw/Ramp
chn_k "Gain", 1, 2, 0.5, 0, 1   ; Output Gain

instr	10	;GUI
	ktrig	metro	10
	if (ktrig == 1)	then
		;MENU
		gkwave		chnget	"Waveform"
		gkPWMwave		chnget	"PWMWave"
		;SLIDERS
		kcps			chnget	"Frequency"
		gkcps		tablei	kcps, giExp1, 1
					chnset gkcps, "Frequency_Value"
		gkleak		chnget	"Leak"
		gknyx		chnget	"Harmonics"
		gkpw			chnget	"PW"
		gkPWMamt		chnget	"PWMAmount"
		gkPWMspd		chnget	"PWMSpeed"
		gkMVCFcf		chnget	"MVCFCutoff"
		gkMVCFres		chnget	"MVCFReso"
		gkgain		chnget	"Gain"
	endif
endin

instr	11	;INIT
		;cdp-web: chnset 2, "Waveform"   ; (now this parameter's default)
		;cdp-web: chnset 0.45927, "Frequency"   ; (now this parameter's default)
		;cdp-web: chnset 0.0, "Leak"   ; (now this parameter's default)
		;cdp-web: chnset 0.5, "Harmonics"   ; (now this parameter's default)
		;cdp-web: chnset 0.5, "PW"   ; (now this parameter's default)
		;cdp-web: chnset 1.0, "PWMAmount"   ; (now this parameter's default)
		;cdp-web: chnset 0.15, "PWMSpeed"   ; (now this parameter's default)
		;cdp-web: chnset 12, "MVCFCutoff"   ; (now this parameter's default)
		;cdp-web: chnset 0.4, "MVCFReso"   ; (now this parameter's default)
		;cdp-web: chnset 0.5, "Gain"   ; (now this parameter's default)
endin

instr	1	;MIDI INPUT INSTRUMENT
	icps		cpsmidi												;READ CYCLES PER SECOND VALUE FROM MIDI INPUT
	iamp		ampmidi	1											;READ IN A NOTE VELOCITY VALUE FROM THE MIDI INPUT

	;PITCH BEND===========================================================================================================================================================
	iSemitoneBendRange=	2											;PITCH BEND RANGE IN SEMITONES
	imin		=		0											;EQUILIBRIUM POSITION
	imax		=		iSemitoneBendRange / 12							;MAX PITCH DISPLACEMENT (IN oct FORMAT)
	kbend	pchbend	imin, imax									;PITCH BEND VARIABLE (IN oct FORMAT)
	koct		=		octcps(icps)
	kcps		=		cpsoct(koct + kbend)
	;=====================================================================================================================================================================

	iporttime	=		0.03
	kporttime	linseg	0.0, 0.001, iporttime, 1.0, iporttime
	
	kpw		portk	gkpw, kporttime
	kMVCFcf	portk	gkMVCFcf, kporttime

	imaxd	=		1

	kSwitch	changed	gkleak, gknyx, gkwave, gkPWMwave
	if	kSwitch=1	then												;IF I-RATE VARIABLE CHANGE TRIGGER IS '1'...
		reinit	UPDATE											;BEGIN A REINITIALISATION PASS FROM LABEL 'UPDATE'
	endif
	UPDATE:
	kPWMmod	lfo		gkPWMamt, gkPWMspd, i(gkPWMwave)
	kpw		mirror	kpw+((kPWMmod+gkPWMamt)*.5), 0, 1					;REFLECT OUT OF RANGE VALUES
	aenv		linsegr	0,0.01,1,0.01,0								;ANTI-CLICK ENVELOPE
	asig		vco 		iamp*gkgain*aenv, kcps, i(gkwave)+1, kpw, gisine, imaxd, i(gkleak), i(gknyx);, 0, 0
			rireturn												;RETURN FROM REINITIALISATION PASS TO PERFORMANCE TIME PASSES
	iscale	=		1
	asig		moogvcf	asig, cpsoct(kMVCFcf), gkMVCFres, iscale
			outch 1, asig
			outch 2, asig
endin

instr	2		;VCO / MOOG INSTRUMENT
	iporttime	=		0.03
	kporttime	linseg	0.0, 0.001, iporttime, 1.0, iporttime
	
	kpw		portk	gkpw, kporttime
	kcps		portk	gkcps, kporttime
	kMVCFcf	portk	gkMVCFcf, kporttime

	imaxd	=		1

	kSwitch	changed	gkleak, gknyx, gkwave, gkPWMwave
	if	kSwitch=1	then												;IF I-RATE VARIABLE CHANGE TRIGGER IS '1'...
		reinit	UPDATE											;BEGIN A REINITIALISATION PASS FROM LABEL 'UPDATE'
	endif
	UPDATE:
	kPWMmod	lfo		gkPWMamt, gkPWMspd, i(gkPWMwave)
	kpw		mirror	kpw+((kPWMmod+gkPWMamt)*.5), 0, 1					;REFLECT OUT OF RANGE VALUES
	aenv		linsegr	0,0.01,1,0.01,0								;ANTI-CLICK ENVELOPE
	asig		vco 		gkgain*aenv, kcps, i(gkwave)+1, kpw, gisine, imaxd, i(gkleak), i(gknyx);, 0, 0
			rireturn												;RETURN FROM REINITIALISATION PASS TO PERFORMANCE TIME PASSES
	iscale	=		1
	asig		moogvcf	asig, cpsoct(kMVCFcf), gkMVCFres, iscale
			outch 1, asig
			outch 2, asig
endin
</CsInstruments>
<CsScore>
;INSTR | START | DURATION
i 10		0.0	   3600	;GUI
i 11		0.0     0.01	;INIT
; (was the "On / Off - MIDI" button)
i 2 0.1 -1
</CsScore>
</CsoundSynthesizer>
