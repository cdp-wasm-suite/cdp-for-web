<CsoundSynthesizer>
<CsOptions>
--midi-key-cps=4 --midi-velocity=5
</CsOptions>
<CsInstruments>
; Simple Subtractive — CsoundQt examples: Synths/Simple_Subtractive.csd
; Author: unknown. Licence: GPL-3.0 or LGPL-2.1 (CsoundQt examples), used here under LGPL-2.1-or-later.
; Adapted for cdp-web (GUI controls → chn_k parameters; MIDI keyboard → ;@note phrase). The original GUI section is not included.

sr = 44100
ksmps = 128
nchnls = 2
0dbfs = 1

; Make sure CsOptions are not ignored in the preferences,
; Otherwise Realtime MIDI input will not work.

giatttimemax = 2
gidectimemax = 2
gireltimemax = 4

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "ffreq", 1, 2, 495.9596, 100, 5000   ; Cut Freq
chn_k "fres", 1, 2, 0.424242, 0, 1   ; Resonance
chn_k "ftype", 1, 1, 1, 0, 3   ; Opcode: 0 moogladder · 1 moogvcf2 · 2 rezzy · 3 lowresx
chn_k "fatt", 1, 2, 0.270001, 0.000001, 1   ; A
chn_k "fdec", 1, 2, 0.240001, 0.000001, 1   ; D
chn_k "fsus", 1, 2, 0.28, 0, 1   ; S
chn_k "frel", 1, 2, 0.020001, 0.000001, 1   ; R
chn_k "osctype", 1, 1, 2, 0, 3   ; Simple subtractive synth: 0 Saw · 1 Square · 2 Band-Lim. Saw · 3 Ba…
chn_k "aatt", 1, 2, 0.000001, 0.000001, 1   ; A
chn_k "adec", 1, 2, 0.000001, 0.000001, 1   ; D
chn_k "asus", 1, 2, 0.52, 0, 1   ; S
chn_k "arel", 1, 2, 0.100001, 0.000001, 1   ; R
chn_k "oscfreq", 1, 2, 366.66667, 110, 880   ; oscfreq
chn_k "lvl", 1, 2, 0.575758, 0, 1   ; Level
chn_k "fenvamt", 1, 2, 4, 0, 4   ; Continuous notes
chn_k "cont", 1, 1, 0, 0, 1   ; Continuous notes

; Played from a MIDI keyboard in the original. These notes are played
; into it instead — edit them freely: ;@note start dur key velocity
;@note  0.10  0.35  60 96
;@note  0.50  0.35  64 100
;@note  0.90  0.35  67 104
;@note  1.30  0.35  72 110
;@note  1.80  1.40  60 90
;@note  1.80  1.40  67 90
;@note  1.80  1.40  76 90

instr 1  ;Subtractive synth
kosctype chnget "osctype"

kftype chnget "ftype"
kffreq chnget "ffreq"
kffreq portk kffreq, 0.02 ;smooth signal
kfres chnget "fres"
kfres portk kfres, 0.02 ;smooth signal
kfatt chnget "fatt"
kfdec chnget "fdec"
kfsus chnget "fsus"
kfrel chnget "frel"
kfenvamt chnget "fenvamt"

kaatt chnget "aatt"
kadec chnget "adec"
kasus chnget "asus"
karel chnget "arel"

klvl chnget "lvl"

ifreq = p4  ;in cps
iamp = (p5/127) ;MIDI velocity to linear amp

itype = i(kosctype)

if (itype == 0) then
	aosc oscil iamp, ifreq, 1
elseif (itype == 1) then
	aosc oscil iamp, ifreq, 2
elseif (itype == 2) then
	aosc vco2 iamp, ifreq
elseif (itype == 3) then
	aosc vco2 iamp, ifreq, 2, 0.5
endif

kfenv madsr giatttimemax*i(kfatt), gidectimemax*i(kfdec), i(kfsus), gireltimemax*i(kfrel)
kfenv = (kfenv*kfenvamt) + 1

if (kftype == 0) then
	aosc moogladder aosc, kffreq*kfenv, kfres
elseif (kftype == 1) then
	aosc moogvcf2 aosc, kffreq*kfenv, kfres
elseif (kftype == 2) then
	aosc rezzy aosc, kffreq*kfenv, kfres*100
elseif (kftype == 3) then
	aosc lowresx aosc, kffreq*kfenv, kfres/3
endif

aenv madsr giatttimemax*i(kaatt), gidectimemax*i(kadec), i(kasus), gireltimemax*i(karel)

outch 1, aosc*aenv*klvl
outch 2, aosc*aenv*klvl
endin

instr 98 ; Play note
	koscfreq chnget "oscfreq"
	event "i", 1, 0, 3, i(koscfreq), 100
	turnoff
endin

instr 99 ; Always on

kcont chnget "cont"
koscfreq chnget "oscfreq"

if kcont == 1 then
	ktrig metro 0.5
	schedkwhen ktrig, 0.1, 10, 1, 0, 1, koscfreq, 100
endif
endin


</CsInstruments>
<CsScore>
f 1 0 1024 7 -1 1024 1 ;Saw wave
f 2 0 1024 7 1 512 1 0 -1 512 -1 ;Square wave

i 99 0 3600
; (was the "Note" button)
i98 0.1 3
</CsScore>
</CsoundSynthesizer>
