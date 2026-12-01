<CsoundSynthesizer>
<CsOptions>
-d -n
</CsOptions>
<CsInstruments>
; Flanger — Cabbage examples (Iain McCurdy): Effects/Modulation/Flanger.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; Flanger.csd
; ; Written by Iain McCurdy, 2012.
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

; sr set by host
ksmps = 32
nchnls = 2
0dbfs = 1

;Author: Iain McCurdy (2012)

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "rate", 1, 2, 0.15, 0.001, 40   ; Rate
chn_k "depth", 1, 2, 0.005, 0, 0.01   ; Depth
chn_k "delay", 1, 2, 0.0001, 0.00002, 0.1   ; Offset
chn_k "fback", 1, 2, 0, -1, 1   ; Feedback
chn_k "mix", 1, 2, 0.5, 0, 1   ; Mix
chn_k "level", 1, 2, 1, 0, 1   ; Level
chn_k "ThruZero", 1, 1, 1, 0, 1   ; Thru.Zero
chn_k "lfoshape", 1, 1, 1, 1, 5   ; 1 parabola · 2 sine · 3 triangle · 4 randomi · 5 randomh

opcode    Flanger,a,akkkkk
    ain,krate,kdepth,kdelay,kfback,klfoshape    xin            ;read in input arguments
    iparabola    ftgentmp    0, 0, 131072, 19, 0.5, 1, 180, 1    ;u-shape parabola for lfo
    isine        ftgentmp    0, 0, 131072, 19, 1, 0.5, 0,   0.5     ;sine-shape for lfo
    itriangle    ftgentmp    0, 0, 131072, 7, 0,131072/2,1,131072/2,0;triangle-shape for lfo
    adlt        interp        kdelay                            ;a new a-rate variable 'adlt' is created by interpolating the k-rate variable 'kdlt'
    if klfoshape==1 then
     amod        oscili        kdepth, krate, iparabola            ;oscillator that makes use of the positive domain only u-shape parabola
    elseif klfoshape==2 then
     amod        oscili        kdepth, krate, isine            ;oscillator that makes use of the positive domain only sine wave
    elseif klfoshape==3 then
     amod        oscili        kdepth, krate, itriangle            ;oscillator that makes use of the positive domain only triangle
    elseif klfoshape==4 then    
     amod        randomi        0,kdepth,krate,1
    else    
     amod        randomh        0,kdepth,krate,1
    endif
    adlt        sum        adlt, amod                ;static delay time and modulating delay time are summed
    adelsig        flanger     ain, adlt, kfback , 1.2            ;flanger signal created
    adelsig        dcblock        adelsig
    aout        sum        ain*0.5, adelsig*0.5            ;create dry/wet mix 
            xout        aout                    ;send audio back to caller instrument
endop

instr 1
    krate chnget "rate"                ;read in widgets
    kdepth chnget "depth"
    kdelay chnget "delay"
    kfback chnget "fback"
    klevel chnget "level"
    klfoshape chnget "lfoshape"
    kThruZero chnget "ThruZero"
    kmix chnget "mix"
    
    a1 inch 1
    a2 inch 2 ;read live stereo audio input
    ;a1    pinkish    0.2                ;for testing...
    ;a2    pinkish    0.2

    kporttime    linseg    0,0.001,0.1
    kdelay    portk    kdelay,kporttime

    afla1    Flanger    a1,krate,kdepth,kdelay,kfback,klfoshape    ;call udo (left channel)
    afla2    Flanger    a2,krate,kdepth,kdelay,kfback,klfoshape    ;call udo (right channel)

    if kThruZero==1 then                ;if 'Thru.Zero' mode is selected...
     a1    delay    a1,0.00002
     a2    delay    a2,0.00002
     a1    ntrpol    -a1,afla1,kmix            ;invert delayed dry signal and mix with flanger signal
     a2    ntrpol    -a2,afla2,kmix
    else                        ;otherwise... (standard flanger)
     a1    ntrpol    a1,afla1,kmix            ;create mix between dry signal and flanger signal
     a2    ntrpol    a2,afla2,kmix
    endif
        outch 1, a1*klevel
        outch 2, a2*klevel ;send audio to outputs, scale amplitude according to GUI knob value
endin

</CsInstruments>

<CsScore>
i 1 0 [60*60*24*7]
</CsScore>

</CsoundSynthesizer>
