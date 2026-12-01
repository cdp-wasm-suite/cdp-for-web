<CsoundSynthesizer>
<CsOptions>

</CsOptions>
<CsInstruments>
; wgbow — CsoundQt examples: McCurdy Collection/PhysicalModels/wgbow.csd
; Author: Iain McCurdy. Licence: GPL-3.0 or LGPL-2.1 (CsoundQt examples), used here under LGPL-2.1-or-later.
; Adapted for cdp-web (GUI controls → chn_k parameters; init-time chnset values → parameter defaults). The original GUI section is not included.

sr		= 44100	;SAMPLE RATE
ksmps	= 100	;NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls	= 2		;NUMBER OF CHANNELS (2=STEREO)
0dbfs	= 1		;MAXIMUM AMPLITUDE REGARDLESS OF BIT DEPTH


gisine	ftgen	0, 0, 4096, 10, 1						;SINE WAVE (USED FOR VIBRATO)
giExp1	ftgen	0, 0, 129, -25, 0, 20.0, 128, 4000.0		;TABLE FOR EXP SLIDER
giExp2	ftgen	0, 0, 129, -25, 0, 0.01, 128, 90.0			;TABLE FOR EXP SLIDER
giExp3	ftgen	0, 0, 129, -25, 0, 20.0, 128, 20000.0		;TABLE FOR EXP SLIDER


; ---- parameters (were GUI controls): automatable in the node ----
chn_k "Amp", 1, 2, 0.3, 0, 1   ; Amplitude
chn_k "Freq", 1, 2, 0.404, 0, 1   ; Frequency
chn_k "BowPress", 1, 2, 0.6264, 0, 1   ; Bow Pressure
chn_k "BowPos", 1, 2, 0.127236, 0.006, 0.988   ; Bow Position
chn_k "VibFreq", 1, 2, 4.5, 0, 30   ; Vibrato Frequency
chn_k "VibAmp", 1, 2, 0.008, 0, 0.1   ; Vibrato Amplitude
chn_k "MinFreq", 1, 2, 0, 0, 1   ; Minimum Frequency (i-rate and optional)

instr	2	;GUI
	ktrig	metro	10
	if (ktrig == 1)	then
		gkamp		chnget	"Amp"
		kfreq		chnget	"Freq"
		gkfreq		tablei	kfreq, giExp1, 1
					chnset gkfreq, "Freq_Value"
		kpres		chnget	"BowPress"
		gkpres		tablei	kpres, giExp2, 1
					chnset gkpres, "BowPress_Value"
		gkrat		chnget	"BowPos"
		gkvibf		chnget	"VibFreq"
		gkvibamp		chnget	"VibAmp"
		kminfreq		chnget	"MinFreq"
		gkminfreq		tablei	kminfreq, giExp3, 1
					chnset gkminfreq, "MinFreq_Value"
	endif
endin

instr	1	;MIDI ACTIVATED INSTRUMENT
	ioct		octmidi											;READ NOTE VALUES FROM MIDI INPUT IN THE 'OCT' FORMAT
	iamp		ampmidi	1										;AMPLITUDE IS READ FROM INCOMING MIDI NOTE

	;kpres	aftouch	1, 5										;AFTERTOUCH CONTROL OF BOW PRESSURE
	;kpres	ctrl7	1, 1, 1, 5								;MOD. WHEEL CONTROL OF BOW PRESSURE
	kpres	=	gkpres

	;PITCH BEND INFORMATION IS READ
	iSemitoneBendRange=	2										;PITCH BEND RANGE IN SEMITONES (WILL BE DEFINED FURTHER LATER)
	imin 	=		0										;EQUILIBRIUM POSITION
	imax		=		iSemitoneBendRange * .0833333					;MAX PITCH DISPLACEMENT (IN oct FORMAT)
	kbend	pchbend	imin, imax								;PITCH BEND VARIABLE (IN oct FORMAT)
	kfreq	=		cpsoct(ioct+ kbend)

	aenv		linsegr	1, 3600, 1, 0.01, 0							;ANTI-CLICK ENVELOPE
	abow		wgbow	gkamp*iamp, kfreq, kpres, gkrat, gkvibf, gkvibamp, gisine, i(gkminfreq)
			outch 1, abow * aenv
			outch 2, abow * aenv ;SEND AUDIO TO OUTPUTS
endin

instr	3	;GUI TRIGGERED INSTRUMENT
	kSwitch	changed	gkminfreq									;GENERATE A MOMENTARY '1' PULSE IN OUTPUT 'kSwitch' IF ANY OF THE SCANNED INPUT VARIABLES CHANGE. (OUTPUT 'kSwitch' IS NORMALLY ZERO)
	if	kSwitch=1	then
		reinit	START
	endif

	iporttime	=		0.01
	kporttime	linseg	0, 0.01, iporttime, 1, iporttime
	krat		portk	gkrat, kporttime
	kpres	portk	gkpres, kporttime
	kfreq	portk	gkfreq, kporttime
	START:
	abow		wgbow	gkamp, kfreq, kpres, krat, gkvibf, gkvibamp, gisine, i(gkminfreq)
			rireturn
			outch 1, abow
			outch 2, abow
endin

instr	4	;INIT
		;cdp-web: chnset 0.3, "Amp"   ; (now this parameter's default)
		;cdp-web: chnset 0.404, "Freq"   ; (now this parameter's default)
		;cdp-web: chnset 0.6264, "BowPress"   ; (now this parameter's default)
		;cdp-web: chnset .127236, "BowPos"   ; (now this parameter's default)
		;cdp-web: chnset 4.5, "VibFreq"   ; (now this parameter's default)
		;cdp-web: chnset .008, "VibAmp"   ; (now this parameter's default)
		;cdp-web: chnset 0.0, "MinFreq"   ; (now this parameter's default)
endin
</CsInstruments>
<CsScore>
;INSTR | START | DURATION 
i 2		0		3600	;GUI
i 4		0		0.1	;INIT
; (was the "On / Off (MIDI)" button)
i 3 0.1 -1
</CsScore>
</CsoundSynthesizer>
