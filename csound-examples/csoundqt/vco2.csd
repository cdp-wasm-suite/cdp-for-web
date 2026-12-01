<CsoundSynthesizer>
<CsOptions>

</CsOptions>
<CsInstruments>
; vco2 — CsoundQt examples: McCurdy Collection/SoundGenerators/vco2.csd
; Author: Iain McCurdy. Licence: GPL-3.0 or LGPL-2.1 (CsoundQt examples), used here under LGPL-2.1-or-later.
; Adapted for cdp-web (GUI controls → chn_k parameters; init-time chnset values → parameter defaults). The original GUI section is not included.

sr		= 44100		;SAMPLE RATE
ksmps	= 64			;NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls	= 2			;NUMBER OF CHANNELS (2=STEREO)
0dbfs	= 1			;MAXIMUM SOUND INTENSITY LEVEL REGARDLESS OF BIT DEPTH


gisine	ftgen	0,0,4096,10,1							;TABLE THAT STORES A SINGLE CYCLE OF A SINE WAVE
giExp1	ftgen	0, 0, 129, -25, 0, 2.0, 128, 10000.0		;TABLE FOR EXP SLIDER


; user defined waveform -1: trapezoid wave with default parameters
itmp		ftgen	1, 0, 16384, 7, 0, 2048, 1, 4096, 1, 4096, -1, 4096, -1, 2048, 0
ift		vco2init	-1, 10000, 0, 0, 0, 1


; ---- parameters (were GUI controls): automatable in the node ----
chn_k "PW", 1, 2, 0.5, 0, 1   ; Pulse Width (CC#1)
chn_k "InitPhase", 1, 2, 0, 0, 1   ; Initial Phase
chn_k "PhaseDepth", 1, 2, 0, 0, 1   ; Phase Mod. Depth
chn_k "Waveform", 1, 1, 1, 0, 7   ; Waveform :: 0 Sawtooth · 1 Square / PWM · 2 Sawtooth / Triangle / R…
chn_k "Phase", 1, 1, 0, 0, 16   ; k-rate Phase
chn_k "Amplitude", 1, 2, 0.1, 0, 1   ; Amplitude
chn_k "Frequency", 1, 2, 0.45927, 0, 1   ; Frequency (Hertz)
chn_k "Harmonics", 1, 2, 0.25, 0, 0.5   ; Number of Harmonics
chn_k "PhaseRate", 1, 2, 0.001, 0.001, 50   ; Phase Mod. Rate

instr	10	;GUI
	ktrig	metro	10
	if (ktrig == 1)	then
		;SWITCHES
		gkKPhs		chnget	"Phase"  
		kmode		chnget	"Waveform"
		;SLIDERS
		gkamp		chnget	"Amplitude"
		kcps			chnget	"Frequency"
		gkcps		tablei	kcps, giExp1, 1
					chnset gkcps, "Frequency_Value"
		gknyx		chnget	"Harmonics"
		gkpw			chnget	"PW"
		gkphs		chnget	"InitPhase"
		gkphsDep		chnget	"PhaseDepth"
		gkphsRte		chnget	"PhaseRate"

		gkmode	= (kmode*2)+ gkKPhs
	endif
endin

instr	11	;INIT
		;cdp-web: chnset 0.1, "Amplitude"   ; (now this parameter's default)
		;cdp-web: chnset 0.45927, "Frequency"   ; (now this parameter's default)
		;cdp-web: chnset 0.25, "Harmonics"   ; (now this parameter's default)
		;cdp-web: chnset 0.5, "PW"   ; (now this parameter's default)
		;cdp-web: chnset 0.0, "InitPhase"   ; (now this parameter's default)
		;cdp-web: chnset 0.0, "PhaseDepth"   ; (now this parameter's default)
		;cdp-web: chnset 0.001, "PhaseRate"   ; (now this parameter's default)
endin

instr	1	;MIDI INPUT INSTRUMENT
	icps		cpsmidi									;READ CYCLES PER SECOND VALUE FROM MIDI INPUT
	iamp		ampmidi	1								;READ IN A NOTE VELOCITY VALUE FROM THE MIDI INPUT

	;PITCH BEND===========================================================================================================================================================
	iSemitoneBendRange=	2								;PITCH BEND RANGE IN SEMITONES
	imin		=		0								;EQUILIBRIUM POSITION
	imax		=		iSemitoneBendRange / 12				;MAX PITCH DISPLACEMENT (IN oct FORMAT)
	kbend	pchbend	imin, imax						;PITCH BEND VARIABLE (IN oct FORMAT)
	ioct		=		octcps(icps)
	kcps		=		cpsoct(ioct + kbend)
	;=====================================================================================================================================================================

	iporttime	=		0.05								;PORTAMENTO TIME VARIABLE
	kporttime	linseg	0,0.001,iporttime					;CREATE A RAMPING UP FUNCTION TO REPRESENT PORTAMENTO TIME
	kpw		portk	gkpw, kporttime					;APPLY PORTAMENTO SMOOTHING
	kenv		linsegr	0,0.01,1,0.01,0					;ANTI-CLICK ENVELOPE
	if	gkmode=2	then									;IF 'SAWTOOTH/TRIANGLE/RAMP' HAS BEEN SELECTED...
		gkpw	limit	gkpw, 0.01, 0.99					;LIMIT PULSE WIDTH TO BE BETWEEN 0.01 AND 0.99
	endif											;END OF CONDITIONAL BRANCH
	kSwitch	changed	gknyx, gkmode
	if	kSwitch=1	then									;IF I-RATE VARIABLE CHANGE TRIGGER IS '1'...
		reinit	UPDATE								;BEGIN A REINITIALISATION PASS FROM LABEL 'UPDATE'
	endif
	UPDATE:
	if i(gkKPhs)=0 then
		kphs	=	gkphs								;INITIAL PHASE SLIDER USED
	else
		kphs	poscil	gkphsDep*0.5,gkphsRte,gisine			;PHASE MODULATION
		kphs	=		kphs + 0.5						;PHASE DEPTH
	endif
	asig		vco2		kenv*iamp*gkamp, kcps, i(gkmode), kpw, kphs, i(gknyx)		;CREATE vco2 OSCILLATOR
			rireturn													;RETURN FROM REINITIALISATION PASS TO PERFORMANCE TIME PASSES
			outch 1, asig
			outch 2, asig ;SEND AUDIO TO OUTPUTS
endin

instr	2	;VCO2 INSTRUMENT
	iporttime	=		0.05								;PORTAMENTO TIME VARIABLE
	kporttime	linseg	0, 0.001, iporttime					;CREATE A RAMPING UP FUNCTION TO REPRESENT PORTAMENTO TIME

	kcps		portk	gkcps, kporttime					;SET FUNDEMENTAL TO GUI SLIDER gkcps and APPLY PORTAMENTO SMOOTHING 
	kpw		portk	gkpw, kporttime					;APPLY PORTAMENTO SMOOTHING
	kenv		linsegr	0,0.01,1,0.01,0					;ANTI-CLICK ENVELOPE
	if	gkmode=2	then									;IF 'SAWTOOTH/TRIANGLE/RAMP' HAS BEEN SELECTED...
		gkpw	limit	gkpw, 0.01, 0.99					;LIMIT PULSE WIDTH TO BE BETWEEN 0.01 AND 0.99
	endif											;END OF CONDITIONAL BRANCH
	kSwitch	changed	gknyx, gkmode
	if	kSwitch=1	then									;IF I-RATE VARIABLE CHANGE TRIGGER IS '1'...
		reinit	UPDATE								;BEGIN A REINITIALISATION PASS FROM LABEL 'UPDATE'
	endif
	UPDATE:
	if i(gkKPhs)=0 then
		kphs	=	gkphs								;INITIAL PHASE SLIDER USED
	else
		kphs	poscil	gkphsDep*0.5,gkphsRte,gisine			;PHASE MODULATION
		kphs	=		kphs + 0.5						;PHASE DEPTH
	endif
	asig		vco2		kenv*gkamp, kcps, i(gkmode), kpw, kphs, i(gknyx)			;CREATE vco2 OSCILLATOR
			rireturn													;RETURN FROM REINITIALISATION PASS TO PERFORMANCE TIME PASSES
			outch 1, asig
			outch 2, asig ;SEND AUDIO TO OUTPUTS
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
