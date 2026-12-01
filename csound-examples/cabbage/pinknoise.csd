<CsoundSynthesizer>

<CsOptions>
-dm0 -n -+rtmidi=NULL -M0
</CsOptions>

<CsInstruments>
; Pink Noise — Cabbage examples (Iain McCurdy): Instruments/Noise/PinkNoise.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; PinkNoise.csd
; ; Written by Iain McCurdy, 2012
; Adapted for cdp-web (GUI controls → chn_k parameters; on/off switch defaults to on). The original GUI section is not included.

; sr set by host
ksmps         =     64
nchnls         =     2
0dbfs        =    1    ;MAXIMUM AMPLITUDE
massign    0,0

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "onoff", 1, 1, 1, 0, 1   ; On/Off
chn_k "method", 1, 1, 1, 1, 3   ; 1 Gardner · 2 Kellet · 3 Kellet 2
chn_k "amp", 1, 2, 0.5, 0, 1   ; Amplitude
chn_k "numbands", 1, 1, 20, 4, 32   ; N.Bands

instr    1
    konoff    chnget    "onoff"        ;read in on/off switch widget value
    if konoff==0 goto SKIP        ;if on/off switch is off jump to skip label
    kmethod        chnget    "method"
    kmethod    =    kmethod - 1
    knumbands    chnget    "numbands"
    kamp        chnget    "amp"
    ktrig    changed    kmethod, knumbands                ;GENERATE BANG (A MOMENTARY '1') IF ANY OF THE INPUT VARIABLES CHANGE
    if ktrig==1 then                        ;IF AN I-RATE VARIABLE HAS CHANGED
     reinit UPDATE                            ;BEGIN A REINITIALISATION PASS FROM LABEL 'UPDATE'
    endif                                ;END OF CONDITIONAL BRANCH
    UPDATE:                                ;LABEL CALLED 'UPDATE'
    if kmethod=0 then                        ;IF GARDNER METHOD HAS BEEN CHOSEN...
        asigL    pinkish    a(kamp), i(kmethod), i(knumbands)        ;GENERATE PINK NOISE
        asigR    pinkish    a(kamp), i(kmethod), i(knumbands)        ;GENERATE PINK NOISE
    else                                ;OTHERWISE (I.E. 2ND OR 3RD METHOD HAS BEEN CHOSEN)
        anoise    unirand    2                    ;WHITE NOISE BETWEEN ZERO AND 2
        anoise    =    (anoise-1)                ;OFFSET TO RANGE BETWEEN -1 AND 1
        asigL    pinkish anoise, i(kmethod)               ;GENERATE PINK NOISE
        asigR    pinkish anoise, i(kmethod)               ;GENERATE PINK NOISE
        asigL    =    asigL * kamp                ;RESCALE AMPLITUDE WITH gkpinkamp
        asigR    =    asigR * kamp                ;RESCALE AMPLITUDE WITH gkpinkamp
    endif                                ;END OF CONDITIONAL
    rireturn                            ;RETURN FROM REINITIALISATION PASS
        outch 1, asigL
        outch 2, asigR ;SEND AUDIO SIGNAL TO OUTPUT
    SKIP:                ;A label. Skip to here is on/off switch is off 
endin


</CsInstruments>

<CsScore>
i 1 0 [60*60*24*7]    ;instrument that reads in widget data
</CsScore>

</CsoundSynthesizer>
