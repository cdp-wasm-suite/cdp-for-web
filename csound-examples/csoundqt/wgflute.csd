<CsoundSynthesizer>
<CsOptions>

</CsOptions>
<CsInstruments>
; wgflute — CsoundQt examples: McCurdy Collection/PhysicalModels/wgflute.csd
; Author: Iain McCurdy. Licence: GPL-3.0 or LGPL-2.1 (CsoundQt examples), used here under LGPL-2.1-or-later.
; Adapted for cdp-web (GUI controls → chn_k parameters; init-time chnset values → parameter defaults). The original GUI section is not included.

sr		= 44100	;SAMPLE RATE
ksmps	= 100	;NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls	= 2		;NUMBER OF CHANNELS (2=STEREO)
0dbfs	= 1		;MAXIMUM AMPLITUDE REGARDLESS OF BIT DEPTH


gisine	ftgen	0, 0, 131072, 10, 1						;SINE WAVE (USED FOR VIBRATO)
giExp1	ftgen	0, 0, 129, -25, 0, 20.0, 128, 20000.0		;TABLE FOR EXP SLIDER


; ---- parameters (were GUI controls): automatable in the node ----
chn_k "Amp", 1, 2, 0.2, 0, 1   ; Amplitude
chn_k "Freq", 1, 2, 0.524649, 0, 1   ; Frequency
chn_k "AirJet", 1, 2, 0.34, 0.02, 10   ; Air Jet
chn_k "Attack", 1, 2, 0.1, 0, 1   ; Attack Time (i-rate in seconds)
chn_k "Decay", 1, 2, 0.1, 0, 1   ; Decay Time (i-rate in seconds)
chn_k "AmpNoise", 1, 2, 0.1, 0, 1   ; Amplitude of Breath Noise
chn_k "VibFreq", 1, 2, 5, 0, 30   ; Vibrato Frequency
chn_k "VibAmp", 1, 2, 0.1, 0, 0.3   ; Vibrato Amplitude
chn_k "MinFreq", 1, 2, 0, 0, 1   ; Minimum Frequency (i-rate)
chn_k "AmtRefJet", 1, 2, 0.5, 0, 1   ; Amount of Reflection of Breath Jet (i-rate)
chn_k "CoefRefJet", 1, 2, 0.5, 0, 1   ; Breath Jet Reflection Coefficient (i-rate)

instr	2	;GUI
	ktrig	metro	10
	if (ktrig == 1)	then
		gkamp		chnget	"Amp"
		kfreq		chnget	"Freq"
		gkfreq		tablei	kfreq, giExp1, 1
					chnset gkfreq, "Freq_Value"
		gkjet		chnget	"AirJet"
		gkatt		chnget	"Attack"
		gkdek		chnget	"Decay"
		gkngain		chnget	"AmpNoise"
		gkvibf		chnget	"VibFreq"
		gkvibamp		chnget	"VibAmp"
		kminfreq		chnget	"MinFreq"
		gkminfreq		tablei	kminfreq, giExp1, 1
					chnset gkminfreq, "MinFreq_Value"
		gkjetrf		chnget	"AmtRefJet"
		gkendrf		chnget	"CoefRefJet"
	endif
endin

instr	1	;MIDI ACTIVATED INSTRUMENT
	ioct		octmidi													;READ NOTE VALUES FROM MIDI INPUT IN THE 'OCT' FORMAT
	iamp		ampmidi	1												;AMPLITUDE IS READ FROM INCOMING MIDI NOTE

	;PITCH BEND INFORMATION IS READ
	iSemitoneBendRange= 2												;PITCH BEND RANGE IN SEMITONES (WILL BE DEFINED FURTHER LATER)
	imin		=		0												;EQUILIBRIUM POSITION
	imax		=		iSemitoneBendRange * .0833333							;MAX PITCH DISPLACEMENT (IN oct FORMAT)
	kbend	pchbend	imin, imax										;PITCH BEND VARIABLE (IN oct FORMAT)
	kfreq	=		cpsoct(ioct+ kbend)
	ifn		=		1												;WAVEFORM FUNCTION TABLE FOR THE SHAPE OF THE VIBRATO - SHOULD NORMALLY JUST BE A SINE WAVE OR SOMETHING SIMILAR
	kSwitch	changed	gkminfreq, gkjetrf, gkendrf, gkatt, gkdek				;GENERATE A MOMENTARY '1' VALUE THROUGH VARIABLE kSwitch IF ANY OF ITS INPUT VARIABLE CHANGE
	if	kSwitch=1	then													;IF I-RATE VARIABLE CHANGE TRIGGER IS '1'...
		reinit	UPDATE												;BEGIN A REINITIALISATION PASS FROM LABEL 'UPDATE'
	endif
	UPDATE:
	;AN AUDIO SIGNAL IS CREATED USING THE wgflute OPCODE. NOTE THAT I-RATE VARIABLES MUST BE CONVERTED TO I-RATE FROM K-RATE SLIDERS
	aflute	wgflute	gkamp*iamp, kfreq, gkjet, i(gkatt), i(gkdek), gkngain, gkvibf, gkvibamp, gisine, i(gkminfreq), i(gkjetrf), i(gkendrf)
			rireturn													;RETURN FROM A REINITIALIZATION PASS TO PERFORMANCE TIME PASSES
	aenv		linsegr	1,i(gkdek),0										;THIS ENVELOPE, ALTHOUGH NOT USED AS A CONTROL SIGNAL FOR ANYTHING, SERVES TO KEEP THE INSTRUMENT RUNNING AFTER A NOTE OF HAS BEEN RECEIVED TO FACILITATE THE DECCAY TIME FOR wgclar
			outch 1, aflute * aenv
			outch 2, aflute * aenv ;SEND AUDIO OUTPUTS
endin

instr	3	;GUI ACTIVATED INSTRUMENT
	aenv		linsegr	1, i(gkdek), 0										;THIS ENVELOPE, ALTHOUGH NOT USED AS A CONTROL SIGNAL FOR ANYTHING, SERVES TO KEEP THE INSTRUMENT RUNNING AFTER A NOTE OF HAS BEEN RECEIVED TO FACILITATE THE DECCAY TIME FOR wgclar
	kSwitch	changed	gkminfreq, gkjetrf, gkendrf, gkatt, gkdek				;GENERATE A MOMENTARY '1' VALUE THROUGH VARIABLE kSwitch IF ANY OF ITS INPUT VARIABLE CHANGE
	if	kSwitch=1	then	;IF kSwitch=1 THEN...
		reinit	UPDATE												;BEGIN A REINITIALIZATION PASS FROM THE GIVEN LABEL
	endif															;LABEL
	UPDATE:
	;AN AUDIO SIGNAL IS CREATED USING THE wgflute OPCODE. NOTE THAT I-RATE VARIABLES MUST BE CONVERTED TO I-RATE FROM K-RATE SLIDERS
	aflute	wgflute	gkamp, gkfreq, gkjet, i(gkatt), i(gkdek), gkngain, gkvibf, gkvibamp, gisine, i(gkminfreq), i(gkjetrf), i(gkendrf)
			rireturn													;RETURN FROM A REINITIALIZATION PASS TO PERFORMANCE TIME PASSES
			outch 1, aflute * aenv
			outch 2, aflute * aenv ;SEND AUDIO OUTPUTS
endin

instr	4	;INIT
		;cdp-web: chnset 0.2, "Amp"   ; (now this parameter's default)
		;cdp-web: chnset 0.524649, "Freq"   ; (now this parameter's default)
		;cdp-web: chnset .34, "AirJet"   ; (now this parameter's default)
		;cdp-web: chnset .1, "Attack"   ; (now this parameter's default)
		;cdp-web: chnset .1, "Decay"   ; (now this parameter's default)
		;cdp-web: chnset .1, "AmpNoise"   ; (now this parameter's default)
		;cdp-web: chnset 5, "VibFreq"   ; (now this parameter's default)
		;cdp-web: chnset .1, "VibAmp"   ; (now this parameter's default)
		;cdp-web: chnset 0.0, "MinFreq"   ; (now this parameter's default)
		;cdp-web: chnset .5, "AmtRefJet"   ; (now this parameter's default)
		;cdp-web: chnset .5, "CoefRefJet"   ; (now this parameter's default)
endin
</CsInstruments>
<CsScore>
;INSTR | START | DURATION 
i 2		0		3600		;GUI
i 4		0		0.1		;INIT
; (was the "On / Off (MIDI)" button)
i 3 0.1 -1
</CsScore>
</CsoundSynthesizer>
