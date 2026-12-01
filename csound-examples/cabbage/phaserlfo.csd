<CsoundSynthesizer>
<CsOptions>
-d -n
</CsOptions>
<CsInstruments>
; Phaser LFO — Cabbage examples (Iain McCurdy): Effects/Modulation/PhaserLFO.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; PhaserLFO.csd
; ; Written by Iain McCurdy, 2012.
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

; sr set by host
ksmps = 32
nchnls = 2
0dbfs = 1

;Author: Iain McCurdy (2012)
;http://iainmccurdy.org/csound.html

giLog   ftgen  0,0,4096,19, 0.5, 1, 0, 0
giExp   ftgen  0,0,4096,19, 0.5, 1, 180, 1


; ---- parameters (were GUI controls): automatable in the node ----
chn_k "input", 1, 1, 1, 1, 3   ; 1 Live · 2 Test Tone · 3 Noise
chn_k "shape", 1, 1, 1, 1, 9   ; 1 Triangle · 2 Sine · 3 Square · 4 Saw Up · 5 Saw Down · 6 Exp · 7 …
chn_k "rate", 1, 2, 0.5, 0, 100   ; Rate
chn_k "depth", 1, 2, 0.5, 0, 1   ; Depth
chn_k "freq", 1, 2, 0.4, 0, 1   ; Offset
chn_k "fback", 1, 2, 0.4, 0, 1   ; Feedback
chn_k "stages", 1, 1, 8, 1, 64   ; Stages
chn_k "mix", 1, 2, 0.5, 0, 1   ; Mix
chn_k "level", 1, 2, 1, 0, 1   ; Level

opcode    Phaser,a,akkkKki
    ain,krate,kdepth,kfreq,kstages,kfback,ishape    xin        ;READ IN INPUT ARGUMENTS
    if ishape=1 then
     klfo    lfo    kdepth*0.5, krate, 1                ;LFO FOR THE PHASER (TRIANGULAR SHAPE)
    elseif ishape=2 then
     klfo    lfo    kdepth*0.5, krate, 0                ;LFO FOR THE PHASER (SINE SHAPE)
    elseif ishape=3 then
     klfo    lfo    kdepth*0.5, krate, 2                ;LFO FOR THE PHASER (SQUARE SHAPE)
    elseif ishape=4 then
     klfo    lfo    kdepth, krate, 4                    ;LFO FOR THE PHASER (SAWTOOTH)
    elseif ishape=5 then
     klfo    lfo    kdepth, krate, 5                    ;LFO FOR THE PHASER (SAWTOOTH)
    elseif ishape=6 then
     klfo    oscil  kdepth, krate, giExp                ;LFO FOR THE PHASER (EXP)
    elseif ishape=7 then
     klfo    oscil  kdepth, krate, giLog                ;LFO FOR THE PHASER (LOG)
    elseif ishape=8 then
     klfo    randomi    -kdepth*0.5, kdepth*0.5, krate*8        ;LFO FOR THE PHASER (RANDOMI SHAPE)
     klfo    portk    klfo, 1/(krate*8)                ;SMOOTH CHANGES OF DIRECTION
    elseif ishape=9 then
     klfo    randomh    -kdepth*0.5, kdepth*0.5, krate            ;LFO FOR THE PHASER (RANDOMH SHAPE)
    endif    
    aout    phaser1    ain, cpsoct((klfo+(kdepth*0.5)+kfreq)), kstages, kfback    ;PHASER1 IS APPLIED TO THE INPUT AUDIO
        xout    aout                            ;SEND AUDIO BACK TO CALLER INSTRUMENT
endop

opcode    PhaserSt,aa,aakkkKki
    ainL,ainR,krate,kdepth,kfreq,kstages,kfback,ishape    xin        ;READ IN INPUT ARGUMENTS
    if ishape=1 then
     klfo    lfo    kdepth*0.5, krate, 1                ;LFO FOR THE PHASER (TRIANGULAR SHAPE)
    elseif ishape=2 then
     klfo    lfo    kdepth*0.5, krate, 0                ;LFO FOR THE PHASER (SINE SHAPE)
    elseif ishape=3 then
     klfo    lfo    kdepth*0.5, krate, 2                ;LFO FOR THE PHASER (SQUARE SHAPE)
    elseif ishape=4 then
     klfo    lfo    kdepth, krate, 4                    ;LFO FOR THE PHASER (SAWTOOTH)
    elseif ishape=5 then
     klfo    lfo    kdepth, krate, 5                    ;LFO FOR THE PHASER (SAWTOOTH)
    elseif ishape=6 then
     klfo    oscil  kdepth, krate, giExp                ;LFO FOR THE PHASER (EXP)
    elseif ishape=7 then
     klfo    oscil  kdepth, krate, giLog                ;LFO FOR THE PHASER (LOG)
    elseif ishape=8 then
     klfo    randomi    -kdepth*0.5, kdepth*0.5, krate*8        ;LFO FOR THE PHASER (RANDOMI SHAPE)
     klfo    portk    klfo, 1/(krate*8)                ;SMOOTH CHANGES OF DIRECTION
    elseif ishape=9 then
     klfo    randomh    -kdepth*0.5, kdepth*0.5, krate            ;LFO FOR THE PHASER (RANDOMH SHAPE)
    endif    
    aoutL    phaser1    ainL, cpsoct((klfo+(kdepth*0.5)+kfreq)), kstages, kfback    ;PHASER1 IS APPLIED TO THE INPUT AUDIO
    aoutR    phaser1    ainR, cpsoct((klfo+(kdepth*0.5)+kfreq)), kstages, kfback    ;PHASER1 IS APPLIED TO THE INPUT AUDIO
        xout    aoutL,aoutR                            ;SEND AUDIO BACK TO CALLER INSTRUMENT
endop

        instr 1
kporttime    linseg        0,0.001,0.05
krate        chnget        "rate"
kdepth         chnget         "depth"
kdepth        portk        kdepth,kporttime
kfreq         chnget         "freq"
kfreq        portk        kfreq,kporttime
kfback         chnget         "fback"
kstages     chnget         "stages"
klevel         chnget         "level"
kmix        chnget        "mix"
kshape        chnget        "shape"
kshape        init        1

/* INPUT */
kinput        chnget    "input"
if kinput=1 then
 a1 inch 1
 a2 inch 2
elseif kinput=2 then
 a1        vco2        0.1,200
 a2        =        a1
else
 a1        pinkish        0.1
 a2        pinkish        0.1
endif

ktrig        changed        kshape,kstages                            ; reinitialise for i-rate parms
if ktrig=1 then
 reinit     RESTART_PHASER
endif
RESTART_PHASER:
;aPhs1        Phaser        a1,krate,kdepth*8,(kfreq*5)+6,kstages,kfback*0.9,i(kshape)    ; call UDO
;aPhs2        Phaser        a2,krate,kdepth*8,(kfreq*5)+6,kstages,kfback*0.9,i(kshape)
aPhs1,aPhs2    PhaserSt    a1,a2,krate,kdepth*8,(kfreq*10)+4,kstages,kfback*0.9,i(kshape)    ; use stereo version to ensure lfo sync for random lfos

rireturn
a1        ntrpol        a1,aPhs1,kmix                            ; wet/dry mix
a2        ntrpol        a2,aPhs2,kmix
        outch 1, a1* klevel
        outch 2, a2* klevel
        endin

</CsInstruments>

<CsScore>
i 1 0 [60*60*24*7]
</CsScore>

</CsoundSynthesizer>
