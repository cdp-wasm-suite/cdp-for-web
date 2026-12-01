<CsoundSynthesizer>
<CsOptions>
-n -d -+rtmidi=NULL -M0 --midi-key-cps=4 --midi-velocity-amp=5
</CsOptions>
<CsInstruments>
; Comb Filters — Cabbage examples (Iain McCurdy): Effects/Filters/CombFilters.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; ; apeCsound: 33 cabbageGetValue -> chnget
; /* Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; CombFilters.csd
; ; Written by Iain McCurdy 2023
; 
; ; A set of six parallel comb filters
; Adapted for cdp-web (GUI controls → chn_k parameters; defaults adjusted to sound offline; MIDI keyboard → ;@note phrase). The original GUI section is not included.

; Initialize the global variables.
ksmps = 32
nchnls = 2
0dbfs = 1

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "LiveInput", 1, 1, 1, 0, 1   ; LIVE
chn_k "TestInput", 1, 1, 0, 0, 1   ; TEST
chn_k "InGain", 1, 2, 0.15, 0, 1   ; In Gain
chn_k "InLPOn", 1, 1, 0, 0, 1   ; LP On
chn_k "InLP", 1, 2, 20000, 20, 20000   ; In LP
chn_k "InHPOn", 1, 1, 0, 0, 1   ; HP On
chn_k "InHP", 1, 2, 20, 20, 20000   ; In HP
chn_k "FREQ", 1, 2, 1, 0.2, 2   ; FREQ
chn_k "RES", 1, 2, 1, 0, 1   ; RES
chn_k "LP", 1, 2, 1, 0, 1   ; LP
chn_k "GAIN", 1, 2, 0.5, 0, 1   ; GAIN
chn_k "Quantise", 1, 1, 0, 0, 1   ; Quantise
chn_k "MIX", 1, 2, 1, 0, 1   ; MIX
; @group Freq 1–5
chn_k "Freq1", 1, 2, 300, 50, 4000   ; Freq.1
chn_k "Freq2", 1, 2, 410, 50, 4000   ; Freq.2
chn_k "Freq3", 1, 2, 133, 50, 4000   ; Freq.3
chn_k "Freq4", 1, 2, 101, 50, 4000   ; Freq.4
chn_k "Freq5", 1, 2, 237, 50, 4000   ; Freq.5
; @group Res 1–5
chn_k "Res1", 1, 2, 0.98, 0, 1   ; Res.1
chn_k "Res2", 1, 2, 0.98, 0, 1   ; Res.2
chn_k "Res3", 1, 2, 0.98, 0, 1   ; Res.3
chn_k "Res4", 1, 2, 0.98, 0, 1   ; Res.4
chn_k "Res5", 1, 2, 0.98, 0, 1   ; Res.5
; @group LP 1–5
chn_k "LP1", 1, 2, 12000, 0, 18000   ; LP 1
chn_k "LP2", 1, 2, 12000, 0, 18000   ; LP 2
chn_k "LP3", 1, 2, 12000, 0, 18000   ; LP 3
chn_k "LP4", 1, 2, 12000, 0, 18000   ; LP 4
chn_k "LP5", 1, 2, 12000, 0, 18000   ; LP 5
; @group Gain 1–5
chn_k "Gain1", 1, 2, 1, 0, 1   ; Gain 1
chn_k "Gain2", 1, 2, 1, 0, 1   ; Gain 2
chn_k "Gain3", 1, 2, 1, 0, 1   ; Gain 3
chn_k "Gain4", 1, 2, 1, 0, 1   ; Gain 4
chn_k "Gain5", 1, 2, 1, 0, 1   ; Gain 5

; Played from a MIDI keyboard in the original. These notes are played
; into it instead — edit them freely: ;@note start dur key velocity
;@note  0.10  0.35  60 96
;@note  0.50  0.35  64 100
;@note  0.90  0.35  67 104
;@note  1.30  0.35  72 110
;@note  1.80  1.40  60 90
;@note  1.80  1.40  67 90
;@note  1.80  1.40  76 90

instr 1
kFREQ     chnget "FREQ"
kFreq1    chnget "Freq1"
kFreq2    chnget "Freq2"
kFreq3    chnget "Freq3"
kFreq4    chnget "Freq4"
kFreq5    chnget "Freq5"

kRES      chnget "RES"
kRes1     chnget "Res1"
kRes2     chnget "Res2"
kRes3     chnget "Res3"
kRes4     chnget "Res4"
kRes5     chnget "Res5"

kLP       chnget "LP"
kLP1      chnget "LP1"
kLP2      chnget "LP2"
kLP3      chnget "LP3"
kLP4      chnget "LP4"
kLP5      chnget "LP5"

kGAIN       chnget "GAIN"
kGain1      chnget "Gain1"
kGain2      chnget "Gain2"
kGain3      chnget "Gain3"
kGain4      chnget "Gain4"
kGain5      chnget "Gain5"

kMIX       chnget "MIX"

kInGain  chnget  "InGain"
kInLPOn  chnget  "InLPOn"
kInLP    chnget  "InLP"
kInHPOn  chnget  "InHPOn"
kInHP    chnget  "InHP"

kQuantise     chnget "Quantise"
if kQuantise==1 then
 kFreq1    = cpsmidinn(round(ftom(kFreq1)))
 kFreq2    = cpsmidinn(round(ftom(kFreq2)))
 kFreq3    = cpsmidinn(round(ftom(kFreq3)))
 kFreq4    = cpsmidinn(round(ftom(kFreq4)))
 kFreq5    = cpsmidinn(round(ftom(kFreq5)))
endif

kPortTime linseg 0,0.01,0.05

kFREQ     portk          kFREQ, kPortTime
kFreq1    portk          kFreq1, kPortTime
kFreq2    portk          kFreq2, kPortTime
kFreq3    portk          kFreq3, kPortTime
kFreq4    portk          kFreq4, kPortTime
kFreq5    portk          kFreq5, kPortTime

kLP     portk          kLP, kPortTime
kLP1    portk          kLP1, kPortTime
kLP2    portk          kLP2, kPortTime
kLP3    portk          kLP3, kPortTime
kLP4    portk          kLP4, kPortTime
kLP5    portk          kLP5, kPortTime

kGAIN     portk          kGAIN, kPortTime
kGain1    portk          kGain1, kPortTime
kGain2    portk          kGain2, kPortTime
kGain3    portk          kGain3, kPortTime
kGain4    portk          kGain4, kPortTime
kGain5    portk          kGain5, kPortTime

kMIX     portk          kMIX, kPortTime

kInGain   portk          kInGain, kPortTime
kInLP     portk          kInLP, kPortTime
kInHP     portk          kInHP, kPortTime

kLiveInput chnget "LiveInput"
kTestInput chnget "TestInput"
if kLiveInput==1 then
 aL inch 1
 aR inch 2
else
 aL  noise  0.1,0
 aR  noise  0.1,0
endif

aL  *=  kInGain
aR  *=  kInGain

if kInLPOn==1 then
 aL  butlp  aL, kInLP
 aR  butlp  aR, kInLP
endif

if kInHPOn==1 then
 aL  buthp  aL, kInHP
 aR  buthp  aR, kInHP
endif

a1L wguide1  aL, a(kFreq1*kFREQ), kLP1*kLP, kRes1*kRES
a2L wguide1  aL, a(kFreq2*kFREQ), kLP2*kLP, kRes2*kRES
a3L wguide1  aL, a(kFreq3*kFREQ), kLP3*kLP, kRes3*kRES
a4L wguide1  aL, a(kFreq4*kFREQ), kLP4*kLP, kRes4*kRES
a5L wguide1  aL, a(kFreq5*kFREQ), kLP5*kLP, kRes5*kRES

a1R wguide1  aR, a(kFreq1*kFREQ), kLP1*kLP, kRes1*kRES
a2R wguide1  aR, a(kFreq2*kFREQ), kLP2*kLP, kRes2*kRES
a3R wguide1  aR, a(kFreq3*kFREQ), kLP3*kLP, kRes3*kRES
a4R wguide1  aR, a(kFreq4*kFREQ), kLP4*kLP, kRes4*kRES
a5R wguide1  aR, a(kFreq5*kFREQ), kLP5*kLP, kRes5*kRES


aMixL   sum  a1L*a(kGain1), a2L*a(kGain2), a3L*a(kGain3), a4L*a(kGain4), a5L*a(kGain5)
aMixR   sum  a1R*a(kGain1), a2R*a(kGain2), a3R*a(kGain3), a4R*a(kGain4), a5R*a(kGain5)

aMixL   ntrpol  aL,aMixL,kMIX
aMixR   ntrpol  aR,aMixR,kMIX

        outch 1, aMixL*a(kGAIN), 2, aMixR*a(kGAIN)
endin

</CsInstruments>
<CsScore>
i 1 0 z
</CsScore>
</CsoundSynthesizer>
