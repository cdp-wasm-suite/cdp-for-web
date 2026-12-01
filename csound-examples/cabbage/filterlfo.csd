<CsoundSynthesizer>

<CsOptions>
-d -n
</CsOptions>

<CsInstruments>
; Filter LFO — Cabbage examples (Iain McCurdy): Effects/Filters/FilterLFO.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; FilterLFO.csd
; ; Author: Iain McCurdy (2013)
; 
; ; INTRODUCTION
; ; ------------
; ; multimode filter with a 2 multimode LFOs on the cutoff frequency
; ; additional controls for specific filter models are accessed using the pop-up buttons
; 
; ; The outputs of both LFOs are added to the main cutoff frequency (Freq.)
; ; LFO amplitude are in 'octaves'
; ; LFO rates are in beats per minute
; ; 'Smoothing' adds a small amount of portamento to changes in cutoff frequency
; ;   this can be useful in square wave-type modulations
; 
; ; 'Type' is ignored when 'moogladder', 'resonz', 'phaser2' or 'resony' are chosen as 'model'
; 
; ; some subtlety is required when using the more complex filter models (e.g. phaser2, resony)
; ;    often low LFO amplitudes and rate work better with these
; 
; ; CONTROL
; ; -------
; ; Freq.                  --    global manual frequency control. Like an LFO offset value.
; ; Res.                   --    resonance control. Affects moogladder, resonz and phaser2 models
; ; Mix                    --    dry/wet (filtered/unfiltered) mix
; ; Level                  --    global output level control
; ; Model                  --    (drop down menu) filter model
; ; Type                   --    Filter type: highpass/lowpass - affects tone, butterworth, cl-butterworth, cl-Chebychev models only
; ; Input                  --    choose between live input and (for testing) sawtooth tone and pink noise
; ; Resync                 --    resync. (i.e. restart) the two LFOs
; ; clfilt/phaser2/resony  --    pop-up panels with further controls for these models
; ; LFO Type               --    sine, triangle, square (bipolar), square (unipolar), sawtooth up, sawtooth down, random sample & hold and random spline
; ; LFO Amp                --    amplitude of the LFOs
; ; LFO Rate               --    rates of the LFOs in beats per minute
; ; Link Rates             --    when this switch is activate Rate controls for the two LFOs will be linked
; ; LFO Rate Div.          --    integer division of Rate control value (unaffected by 'Link Rates' setting)
; ; Smooth                 --    a small amount of smoothing can be appied to the LFO to smooth abrupt changes in value (may be useful and 'square' and 'rand.S&H' type modulations
; Adapted for cdp-web (GUI controls → chn_k parameters; input selector → live input). The original GUI section is not included.

;sr is set by the host
ksmps   = 32    ;NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls  = 2    ;NUMBER OF CHANNELS (2=STEREO)
0dbfs   = 1

; Author: Iain McCurdy (2013)

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "cf", 1, 2, 300, 1, 20000   ; Freq.
chn_k "res", 1, 2, 0.75, 0, 1   ; Res.
chn_k "mix", 1, 2, 1, 0, 1   ; Mix
chn_k "level", 1, 2, 0.2, 0, 1   ; Level
chn_k "model", 1, 1, 6, 1, 8   ; 1 Tone · 2 Butterworth · 3 Moogladder · 4 cl-Butterworth · 5 cl-Che…
chn_k "type", 1, 1, 1, 1, 2   ; 1 Low-pass · 2 High-pass
chn_k "input", 1, 1, 1, 1, 3   ; 1 Live · 2 Tone · 3 Noise
chn_k "resync", 1, 1, 0, 0, 1   ; RESYNC.
chn_k "npol", 1, 1, 2, 2, 80   ; N.Poles
chn_k "pbr", 1, 2, 1, 0.1, 50   ; Ripple
chn_k "q", 1, 2, 3, 0.0001, 4   ; Q
chn_k "ord", 1, 1, 8, 1, 256   ; N.Ords.
; @group More
chn_k "mode", 1, 1, 1, 1, 2   ; 1 Equal · 2 Power
chn_k "sep", 1, 2, 0.9, -3, 3   ; Separation
chn_k "bw", 1, 2, 13, 0.01, 1000   ; BW.
chn_k "num", 1, 1, 10, 1, 80   ; Num.
chn_k "sepR", 1, 2, 2, -11, 11   ; Sep.oct.
chn_k "sepR2", 1, 1, 24, -48, 48   ; Sep.semi.
chn_k "scl", 1, 1, 2, 1, 3   ; 1 none · 2 peak response · 3 RMS
chn_k "sepmode", 1, 1, 1, 1, 3   ; 1 octs.total · 2 hertz · 3 octs.adjacent
chn_k "LFOtype", 1, 1, 3, 1, 8   ; 1 Sine · 2 Triangle · 3 Square[bi] · 4 Square[uni] · 5 Saw Up · 6 S…
chn_k "LFOamp", 1, 2, 0.67, 0, 9   ; Amp
chn_k "LFOBPM", 1, 1, 60, 0, 480   ; Rate
chn_k "LFOBPMDiv", 1, 1, 1, 1, 64   ; Rate Div.
chn_k "LFOport", 1, 2, 0.005, 0, 0.1   ; Smoothing
chn_k "RateLink", 1, 1, 0, 0, 1   ; Link Rates
chn_k "LFOtype2", 1, 1, 8, 1, 8   ; 1 Sine · 2 Triangle · 3 Square[bi] · 4 Square[uni] · 5 Saw Up · 6 S…
chn_k "LFOamp2", 1, 2, 2.5, 0, 9   ; Amp
chn_k "LFOBPM2", 1, 1, 1, 0, 480   ; Rate
chn_k "LFOBPMDiv2", 1, 1, 1, 1, 64   ; Rate Div.
chn_k "LFOport2", 1, 2, 0.001, 0, 0.1   ; Smoothing

opcode    resony2,a,akkikii
 ain, kbf, kbw, inum, ksep , isepmode, iscl    xin
 
 ;IF 'Octaves (Total)' MODE SELECTED...
 if isepmode==0 then
  ireScale  divz   inum,inum-1,1    ; PREVENT ERROR IF NUMBER OF FILTERS = ZERO
  ksep      =      ksep * ireScale         ; RESCALE SEPARATION
 
 ;IF 'Hertz' MODE SELECTED...    
 elseif isepmode==1 then
  inum      =      inum + 1
  ksep      =      inum
 
 ;IF 'Octaves (Adjacent)' MODE SELECTED...
 elseif isepmode==2 then 
  ireScale  divz   inum,inum-1,1    ; PREVENT ERROR IF NUMBER OF FILTERS = ZERO
  ksep      =      ksep * ireScale               ; RESCALE SEPARATION
  ksep      =      ksep * (inum-1)               ; RESCALE SEPARATION INTERVAL ACCORDING TO THE NUMBER OF FILTERS CHOSEN
  isepmode  =      0
 endif
 
 aout         resony     ain, kbf, kbw, inum, ksep , isepmode, iscl, 0
         xout    aout
endop


instr    1
kporttime    linseg    0, 0.001, 1

kcf          chnget    "cf"                ;
kcf          portk     kcf,kporttime*0.05
kres         chnget    "res"               ;
kmodel       chnget    "model"             ;
ktype        chnget    "type"              ;
kresync      chnget    "resync"            ;

kmix         chnget    "mix"               ;
klevel       chnget    "level"             ;

kpbr         chnget    "pbr"               ;
kpbr         init      1
knpol        chnget    "npol"              ;
knpol        init      2

kq           chnget    "q"                 ;
kmode        chnget    "mode"              ;
kmode        init      1
kmode        init      i(kmode)-1
ksep         chnget    "sep"               ;
kfeedback    chnget    "feedback"          ;
kord         chnget    "ord"               ;

;resony
kbw          chnget    "bw"
knum         chnget    "num"
ksepR        chnget    "sepR"
ksepR2       chnget    "sepR2"
ksepmode     chnget    "sepmode"
ksepmode     =         ksepmode - 1
ksepmode     init      1
kscl         chnget    "scl"
kscl         =         kscl - 1
kscl         init      1

;kbalance    chnget    "balance"          ;

kLFOtype     chnget    "LFOtype"
kLFOamp      chnget    "LFOamp"
kLFOamp      portk     kLFOamp, kporttime*0.05
kLFOBPM      chnget    "LFOBPM"
kLFOBPMDiv   chnget    "LFOBPMDiv"
kLFOcps      =         (kLFOBPM*4)/(60*kLFOBPMDiv)
kLFOport     chnget    "LFOport"

kLFOtype2    chnget    "LFOtype2"
kLFOamp2     chnget    "LFOamp2"
kLFOamp2     portk     kLFOamp2, kporttime*0.05
kLFOBPM2     chnget    "LFOBPM2"
kLFOBPMDiv2  chnget    "LFOBPMDiv2"
kLFOcps2     =         (kLFOBPM2*4)/(60*kLFOBPMDiv2)
kLFOport2    chnget    "LFOport2"

kRateLink    chnget    "RateLink"
if kRateLink=1 then
 ktrig1      changed   kLFOBPM
 ktrig2      changed   kLFOBPM2
 if ktrig1=1 then
             chnset    kLFOBPM,"LFOBPM2"
 elseif ktrig2=1 then
             chnset    kLFOBPM2,"LFOBPM"
 endif
endif
/* INPUT */
kinput       chnget    "input"
if kinput=1 then
 aL inch 1
 aR inch 2
elseif kinput=2 then
 aL          vco2       0.2, 150
 aR          =          aL
else
 aL          pinkish    0.2
 aR          pinkish    0.2
endif

; RETRIGGERING FOR I-RATE VARIABLE
kLFOtype     init       1
kLFOtype2    init       1

ktrig    changed    knpol,kpbr,kLFOtype,kLFOtype2,kmodel,ktype,kord,kmode, kscl, knum, ksepmode, kresync,kLFOBPMDiv,kLFOBPMDiv2,kRateLink
if ktrig==1 then
 reinit UPDATE
endif
UPDATE:

; LFO
if i(kLFOtype)==7 then
 klfo    randomh    -kLFOamp, kLFOamp, kLFOcps
elseif    i(kLFOtype)==8 then
 klfo    jspline    kLFOamp, kLFOcps, kLFOcps*5
else
 klfo        lfo    kLFOamp, kLFOcps, i(kLFOtype)-1
endif
klfo        portk    klfo,kporttime*kLFOport
;kcf        limit    kcf * octave(klfo),20,sr/2

; LFO2
if i(kLFOtype2)==7 then
 klfo2    randomh    -kLFOamp2, kLFOamp2, kLFOcps2
elseif    i(kLFOtype2)==8 then
 klfo2    jspline    kLFOamp2, kLFOcps2, kLFOcps2*5
else
 klfo2        lfo    kLFOamp2, kLFOcps2, i(kLFOtype2)-1
endif
klfo2        portk    klfo2,kporttime*kLFOport2
kcf        limit    kcf * octave(klfo) * octave(klfo2),20,sr/2


; FILTER MODEL SELECT
if i(kmodel)==1 then
 if i(ktype)==1 then            ; tone
  aFiltL    tone    aL, kcf
  aFiltR    tone    aR, kcf
 else
  aFiltL    atone    aL, kcf
  aFiltR    atone    aR, kcf
 endif
elseif i(kmodel)==2 then        ; butterworth
 if i(ktype)==1 then
  aFiltL    butlp    aL, kcf
  aFiltR    butlp    aR, kcf
 else
  aFiltL    buthp    aL, kcf
  aFiltR    buthp    aR, kcf        
 endif
elseif i(kmodel)==3 then            ; moogladder
 kres    scale        kres,0.95,0
 aFiltL    moogladder    aL,kcf,kres
 aFiltR    moogladder    aR,kcf,kres        
elseif i(kmodel)==4 then            ; cl-butterworth
 if i(ktype)==1 then
  aFiltL    clfilt    aL, kcf, 0, i(knpol)
  aFiltR    clfilt    aR, kcf, 0, i(knpol)
 else
  aFiltL    clfilt    aL, kcf, 1, i(knpol)
  aFiltR    clfilt    aR, kcf, 1, i(knpol)
 endif
elseif i(kmodel)==5 then            ; cl-chebychev I
 if i(ktype)==1 then
  aFiltL    clfilt    aL, kcf, 0, i(knpol), 1, i(kpbr)
  aFiltR    clfilt    aR, kcf, 0, i(knpol), 1, i(kpbr)
 else
  aFiltL    clfilt    aL, kcf, 1, i(knpol), 1, i(kpbr)
  aFiltR    clfilt    aR, kcf, 1, i(knpol), 1, i(kpbr)
 endif
elseif i(kmodel)==6 then            ; resonz
 kres    logcurve    kres,4
 kbw    scale    1-kres,3,0.1
 aFiltL    resonz    aL, kcf, kcf*kbw, 1
 aFiltR    resonz    aR, kcf, kcf*kbw, 1
elseif i(kmodel)==7 then            ; phaser2
 kfeedback    scale    kres,0.99,0
 aFiltL    phaser2        aL, kcf, kq, kord, kmode, ksep, kfeedback    ; PHASER2 IS APPLIED TO THE LEFT CHANNEL
 aFiltR    phaser2        aR, kcf, kq, kord, kmode, ksep, kfeedback    ; PHASER1 IS APPLIED TO THE RIGHT CHANNEL
elseif i(kmodel)==8 then            ; resony    
 ;CALL resony2 UDO
 aFiltL         resony2 aL, kcf, kbw, i(knum), ksepR , i(ksepmode), i(kscl)
 aFiltR         resony2    aR, kcf, kbw, i(knum), ksepR , i(ksepmode), i(kscl)
endif

rireturn

/*
if kbalance==1 then
 aFiltL    balance    aFiltL,aL
 aFiltR    balance    aFiltR,aR
endif
*/


aL       ntrpol    aL,aFiltL,kmix
aR       ntrpol    aR,aFiltR,kmix
         outch 1, aL*klevel
         outch 2, aR*klevel
endin

instr    UpdateWidgets
ksepR    chnget    "sepR"
ksepR2   chnget    "sepR2"
ktrig1   changed   ksepR
ktrig2   changed   ksepR2
if ktrig1==1 then
 chnset  ksepR*12, "sepR2"
elseif  ktrig2==1 then
         chnset    ksepR2/12, "sepR"
endif
endin

instr 1000                ; launches plant popups

klaunch    init    0

#define LAUNCH_PLANT(name)
#
kpressed    chnget "$name.Button"
if changed(kpressed)==1 then
  Smsg sprintfk "visible(%d), pos(1, 19)", klaunch
  chnset Smsg, "$name.Plant"
endif
#

$LAUNCH_PLANT(clfilt)
$LAUNCH_PLANT(phaser2)
$LAUNCH_PLANT(resony)

klaunch    =    1

endin
    
</CsInstruments>

<CsScore>
i 1 0 [3600*24*7]
i "UpdateWidgets" 0 [3600*24*7]
i 1000 0 [60*60*24*7]    ; plant pop-ups
</CsScore>

</CsoundSynthesizer>
