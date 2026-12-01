<CsoundSynthesizer>

<CsOptions>
-dm0 -n -+rtmidi=NULL -M0
</CsOptions>

<CsInstruments>
; Band Filter — Cabbage examples (Iain McCurdy): Effects/Filters/BandFilter.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; BandFilter.csd
; ; Written by Iain McCurdy, 2012.
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

;sr is set by host
ksmps   =   32
nchnls  =   2
0dbfs   =   1

; Author: Iain McCurdy (2012)

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "cf", 1, 2, 0.5, 0, 1   ; x:cutoff | y:bandwidth X
chn_k "bw", 1, 2, 0.3, 0, 1   ; x:cutoff | y:bandwidth Y
chn_k "balance", 1, 1, 0, 0, 1   ; balance
chn_k "type", 1, 1, 1, 1, 4   ; 1 reson · 2 butterbp · 3 areson · 4 butterbr
chn_k "mix", 1, 2, 1, 0, 1   ; Mix
chn_k "level", 1, 2, 1, 0, 1   ; Level

instr   1
    kcf          chnget      "cf"
    kbw          chnget      "bw"
    kbalance     chnget      "balance"
    ktype        chnget      "type"
    kmix         chnget      "mix"
    klevel       chnget      "level"
    kporttime    linseg      0, 0.001, 0.05

    kcf          expcurve    kcf, 4
    kcf          scale       kcf, 18000, 20

    kbw          expcurve    kbw, 16
    kbw          scale       kbw,3,0.01

    aL inch 1
    aR inch 2
    ;aL,aR        diskin2     "seashore.wav",1,0,1
    ;aL           pinkish     1   ;USE FOR TESTING
    ;aR           pinkish     1
    
    kbw          limit        kbw * kcf,1,20000
    
                 chnset       kcf, "cfDisp"                  ; send actual values for cutoff and bandwidth to GUI value boxes
                 chnset       kbw, "bwDisp"

    kcf          portk        kcf, kporttime
    kbw          portk        kbw, kporttime   

    if ktype==1 then                                         ; if reson chosen...
     aFiltL      reson        aL, kcf, kbw,1
     aFiltR      reson        aR, kcf, kbw,1
    elseif ktype==2 then                                     ; or if butterworth bandpass is chosen
     aFiltL      butbp        aL, kcf, kbw
     aFiltR      butbp        aR, kcf, kbw
    elseif ktype==3 then                                     ; or if areson  is chosen...
     aFiltL      areson       aL, kcf, kbw, 1
     aFiltR      areson       aR, kcf, kbw, 1
    else                                                     ; otherwise must be butterworth band reject
     aFiltL      butbr        aL, kcf, kbw
     aFiltR      butbr        aR, kcf, kbw
    endif
    if kbalance==1 then     ;if 'balance' switch is on...
     aFiltL      balance      aFiltL, aL, 0.3   
     aFiltR      balance      aFiltR, aR, 0.3
    endif
    amixL        ntrpol       aL, aFiltL, kmix               ; create wet/dry mix
    amixR        ntrpol       aR, aFiltR, kmix
                 outch 1, amixL * klevel
                 outch 2, amixR * klevel
endin

</CsInstruments>

<CsScore>
i 1 0 [3600*24*7]
</CsScore>

</CsoundSynthesizer>
