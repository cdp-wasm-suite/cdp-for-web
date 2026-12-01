<CsoundSynthesizer>
<CsOptions>

</CsOptions>
<CsInstruments>
; hsboscil — CsoundQt examples: McCurdy Collection/SoundGenerators/hsboscil.csd
; Author: Iain McCurdy. Licence: GPL-3.0 or LGPL-2.1 (CsoundQt examples), used here under LGPL-2.1-or-later.
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

sr		= 44100		;SAMPLE RATE
ksmps	= 16			;NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls	= 2			;NUMBER OF CHANNELS (2=STEREO)
0dbfs	= 1			;MAXIMUM SOUND INTENSITY LEVEL REGARDLESS OF BIT DEPTH


giwfn	ftgen	0, 0, 131072, 10, 1					;A SINE WAVE
gioctfn	ftgen	0, 0, 1024, -19, 1, 0.5, 270, 0.5		;A HANNING-TYPE WINDOW


; ---- parameters (were GUI controls): automatable in the node ----
chn_k "Rate", 1, 2, 0.1, -1, 1   ; Shepard Glissando Rate (Hz)
chn_k "Amplitude", 1, 2, 0.342, 0, 1   ; Amplitude
chn_k "BlendRange", 1, 1, 10, 2, 10   ; Blending Range (octaves) :
chn_k "Tone", 1, 2, 0.07002266, 0, 1   ; Tone
chn_k "Brightness", 1, 2, 0, -7, 7   ; Brightness (CC#1)
chn_k "Frequency", 1, 2, 146.82825, 20, 2000   ; Base Frequency (i-rate)
chn_k "Phase", 1, 2, 0, -1, 1   ; Initial Phase (i-rate)
chn_k "MIDI", 1, 1, 0, 0, 1   ; MIDI Instr On / Off :

instr	10	;GUI
	ktrig	metro	10
	if (ktrig == 1)	then
		gkoctcnt		chnget	"BlendRange"
		gkShepFreq	chnget	"Rate"
		gkamp		chnget	"Amplitude"
		gktone		chnget	"Tone"
		gkbrite		chnget	"Brightness"
		gkbasfreq		chnget	"Frequency"
		gkphs		chnget	"Phase"
		gkMIDI		chnget	"MIDI"
	endif
endin

instr	1	;MIDI ACTIVATED HSBOSCIL INSTRUMENT
	if	gkMIDI!=1	then												;IF SWITCH BANK IS *NOT* 1 THEN...
		turnoff													;TURN THIS INSTRUMENT OFF
	endif														;END OF CONDITIONAL BRANCHING

	iporttime		=		0.1										;PORTAMENTO TIME (CONSTANT) 
	kporttime		linseg	0,0.001,iporttime,1,iporttime					;PORTAMENTO TIME (AN ENVELOPE FUNCTION THAT RAMPS UP FROM ZERO) 
	kamp			portk	gkamp, kporttime							;APPLY PORTAMENTO
	kbrite		portk	gkbrite, kporttime 							;APPLY PORTAMENTO
	ktone		portk	gktone, kporttime							;APPLY PORTAMENTO
	ibasfreq		cpsmidi											;READ MIDI NOTE VALUES (IN HERTZ/CPS) FROM MIDI INPUT

				chnset ibasfreq, "Frequency";SEND MIDI NOTE VALUES TO 'BASE FREQUENCY' SLIDER
	
	kSwitch		changed	gkoctcnt, gkphs							;GENERATE A MOMENTARY '1' PULSE IN OUTPUT 'kSwitch' IF ANY OF THE SCANNED INPUT VARIABLES CHANGE. (OUTPUT 'kSwitch' IS NORMALLY ZERO)
	if	kSwitch=1	then
		reinit	START
	endif
	START:
	ares 		hsboscil	kamp, ktone, kbrite, ibasfreq, giwfn, gioctfn, i(gkoctcnt), i(gkphs)			;CREATE AN hsboscil TONE
				rireturn
	aenv			linsegr	0,0.01,1,3600,1,0.01,0						;CREATE A BASIC ENVELOPE TO PREVENT CLICKS AT THE START AND ENDS OF NOTES
				outch 1, ares*aenv
				outch 2, ares*aenv ;SEND AUDIO TO OUTPUTS, APPLY ENVELOPE
endin
	
instr	3	;HSBOSCIL INSTRUMENT - SLIDER CONTROLS BASE FREQUENCY
	iporttime	=		0.1											;PORTAMENTO TIME (CONSTANT)                                    
	kporttime	linseg	0,0.001,iporttime,1,iporttime 					;PORTAMENTO TIME (AN ENVELOPE FUNCTION THAT RAMPS UP FROM ZERO)
	kamp		portk	gkamp, kporttime								;APPLY PORTAMENTO
	kbrite	portk	gkbrite, kporttime								;APPLY PORTAMENTO
	ktone	portk	gktone, kporttime								;APPLY PORTAMENTO
	aenv		linsegr	0,0.001,1,3600,1,0.01,0							;CREATE A BASIC ENVELOPE TO PREVENT CLICKS AT THE START AND ENDS OF NOTES
	kSwitch	changed	gkbasfreq, gkoctcnt, gkphs						;GENERATE A MOMENTARY '1' PULSE IN OUTPUT 'kSwitch' IF ANY OF THE SCANNED INPUT VARIABLES CHANGE. (OUTPUT 'kSwitch' IS NORMALLY ZERO)

	if	kSwitch=1	then
		reinit	START
	endif
	START:
	ares 	hsboscil	kamp, ktone, kbrite, i(gkbasfreq), giwfn, gioctfn, i(gkoctcnt), i(gkphs)	;CREATE AN hsboscil TONE
			rireturn
			outch 1, ares*aenv
			outch 2, ares*aenv ;SEND AUDIO TO OUTPUTS, APPLY ENVELOPE
endin

instr	4	;HSBOSCIL INSTRUMENT - SHEPARD GLISSANDO 
	iporttime	=		0.1											;PORTAMENTO TIME (CONSTANT)                                    
	kporttime	linseg	0,0.001,iporttime,1,iporttime						;PORTAMENTO TIME (AN ENVELOPE FUNCTION THAT RAMPS UP FROM ZERO)
	kamp		portk	gkamp, kporttime								;APPLY PORTAMENTO                                              
	kbrite	portk	gkbrite, kporttime 							     ;APPLY PORTAMENTO                                              
	ktone	phasor	gkShepFreq       								;CREATE A MOVING PHASE VALUE THAT WILL BE USED TO MODULATE 'TONE' PARAMETER                                              

	ktrigger	metro	10											;CREATE A METRONIC PULSE OF '1' VALUES. 50 PER SECOND
	if ktrigger==1 then
			chnset ktone, "Tone";UPDATE 'TONE; SLIDER (THIS WILL BE FOR VISUAL FEEDBACK ONLY)
	endif

	aenv		linsegr	0,0.001,1,3600,1,0.01,0							;CREATE A BASIC ENVELOPE TO PREVENT CLICKS AT THE START AND ENDS OF NOTES
	kSwitch	changed	gkbasfreq, gkoctcnt, gkphs						;GENERATE A MOMENTARY '1' PULSE IN OUTPUT 'kSwitch' IF ANY OF THE SCANNED INPUT VARIABLES CHANGE. (OUTPUT 'kSwitch' IS NORMALLY ZERO)
	if	kSwitch=1	then
		reinit	START
	endif
	START:
	ares 	hsboscil	kamp, ktone, kbrite, i(gkbasfreq), giwfn, gioctfn, i(gkoctcnt), i(gkphs)	;CREATE AN hsboscil TONE
			rireturn
			outch 1, ares * aenv
			outch 2, ares * aenv ;SEND AUDIO TO OUTPUTS, APPLY ENVELOPE
endin
</CsInstruments>
<CsScore>
;INSTR | START | DURATION
i 10		0.0	   3600	;GUI
; (was the "" / "" buttons)
i 4 0.1 -1
i 3 1.1 -1
</CsScore>
</CsoundSynthesizer>
