<CsoundSynthesizer>
<CsOptions>
--midi-key-cps=4 --midi-velocity=5
</CsOptions>
<CsInstruments>
; Simple FM Synth — CsoundQt examples: Synths/Simple_FM_Synth.csd
; Author: unknown. Licence: GPL-3.0 or LGPL-2.1 (CsoundQt examples), used here under LGPL-2.1-or-later.
; Adapted for cdp-web (GUI controls → chn_k parameters; on/off switch defaults to on). The original GUI section is not included.

sr = 44100
ksmps = 128
nchnls = 2
0dbfs = 1

; Make sure CsOptions are not ignored in the preferences,
; Otherwise Realtime MIDI input will not work.

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "aatt", 1, 2, 0.050001, 0.000001, 1   ; A
chn_k "adec", 1, 2, 0.110001, 0.000001, 1   ; D
chn_k "asus", 1, 2, 0.68, 0, 1   ; S
chn_k "arel", 1, 2, 0.460001, 0.000001, 1   ; R
chn_k "level", 1, 2, 0.212121, 0, 1   ; Level
chn_k "freq", 1, 2, 312.22222, 110, 880   ; freq
chn_k "modatt", 1, 2, 0.220001, 0.000001, 1   ; A
chn_k "moddec", 1, 2, 0.6, 0.000001, 1   ; D
chn_k "modsus", 1, 2, 0.62, 0, 1   ; S
chn_k "modrel", 1, 2, 0.46000054, 0.000001, 1   ; R
chn_k "modfactor", 1, 2, 3.14, 0, 12.56   ; Freq factor
chn_k "modindex", 1, 2, 1.885, 0, 5   ; Index
chn_k "on", 1, 1, 1, 0, 1   ; on

instr 1 ; Simple two operator FM synth

ifreq = p4  ; From p4 in the score or cps from MIDI note

kmodfactor chnget "modfactor"
kmodindex chnget "modindex"
; Mod envelope 
kmodatt chnget "modatt"
kmoddec chnget "moddec"
kmodsus chnget "modsus"
kmodrel chnget "modrel"
amodenv madsr i(kmodatt), i(kmoddec), i(kmodsus), i(kmodrel)

kmodfreq = kmodfactor*ifreq
; Index = Am * fc/fm
kmodamp = kmodindex*kmodfactor*ifreq
; Modulator 2
amod poscil amodenv*kmodamp, kmodfreq, 1

;Carrier amp envelope
kaatt chnget "aatt"
kadec chnget "adec"
kasus chnget "asus"
karel chnget "arel"
aenv madsr i(kaatt), i(kadec), i(kasus), i(karel)

; Carrier
aout poscil aenv, ifreq+amod, 1

; Output
klevel chnget "level"
chnset kmodindex, "index"

outch 1, aout*klevel
outch 2, aout*klevel
endin

instr 98 ; Trigger instrument from button
kfreq chnget "freq"
event "i", 1, 0, p3, kfreq
turnoff
endin

instr 99 ;Always on instrument
	; This instrument updates the modulator's frequencies
	; which depend on the base frequency and the freq.
	; factors.
	kfreq chnget "freq"
	kmodfactor chnget "modfactor"
	chnset kfreq*kmodfactor, "mod1freq"
	
	; Display spectrum
	aoutl, aoutr monitor
	dispfft aoutl, 1/18, 4096
	
	;Turn on or off according to checkbox
	
	kon chnget "on"
	ktrig changed kon
	
	if ktrig == 1 then
		if kon == 1 then
			event "i", 1, 0, -1, kfreq
		elseif kon == 0 then
			turnoff2 1, 0, 1
		endif
	endif

endin

instr setup
  chnset "@find fft aoutl", "graph1"
  turnoff
endin

</CsInstruments>
<CsScore>
f 1 0 4096 10 1
i 99 0 3600
i "setup" 0.5 0
; (was the "Note" button)
i98 0.1 3
</CsScore>
</CsoundSynthesizer>
