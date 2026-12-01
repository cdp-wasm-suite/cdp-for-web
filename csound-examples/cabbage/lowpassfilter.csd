<CsoundSynthesizer>

<CsOptions>
-d -n
</CsOptions>

<CsInstruments>
; Lowpass Filter — Cabbage examples (Iain McCurdy): Effects/Filters/LowpassFilter.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; LowpassFilter.csd
; ; Written by Iain McCurdy, 2012
; Adapted for cdp-web (GUI controls → chn_k parameters; defaults adjusted to sound offline). The original GUI section is not included.

; sr set by host
ksmps        =     32    ;NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls       =     2    ;NUMBER OF CHANNELS (2=STEREO)
0dbfs        =     1

;Author: Iain McCurdy (2012)


; ---- parameters (were GUI controls): automatable in the node ----
chn_k "input", 1, 1, 1, 1, 3   ; 1 Live · 2 Tone · 3 Noise
chn_k "cf", 1, 2, 900, 20, 20000   ; Freq.
chn_k "res", 1, 2, 0.5, 0, 1   ; Res.
chn_k "mix", 1, 2, 1, 0, 1   ; Mix
chn_k "type", 1, 1, 1, 1, 6   ; 1 12dB/oct · 2 24dB/oct · 3 36dB/oct · 4 48dB/oct · 5 60dB/oct · 6 …
chn_k "level", 1, 2, 1, 0, 1   ; Level

opcode ButlpIt, a, akip
aIn,kCF,iNum,iCnt xin
aOut  =      0 
aOut  butlp  aIn, kCF
if iCnt<iNum then
 aOut  ButlpIt  aOut, kCF, iNum, iCnt+1
endif
xout aOut
endop




instr    1
    kporttime    linseg    0,0.001,0.05
    kcf        chnget    "cf"                ;
    kres        chnget    "res"                ;
    kmix        chnget    "mix"                ;
    ktype    chnget    "type"            ;
    kResType    chnget    "ResType"            ;
    klevel        chnget    "level"                ;
    klevel        portk    klevel,kporttime
    alevel        interp    klevel
    kcf    portk    kcf,kporttime
    acf    interp    kcf
    
    if changed:k(ktype)==1 then
     if ktype==6 then
         chnset  "visible(1)", "resID"
     else
          chnset  "visible(0)", "resID"
     endif
    endif

    /* INPUT */
    kinput        chnget    "input"
    if kinput=1 then
     aL inch 1
     aR inch 2
    elseif kinput=2 then
     aL    vco2    0.2, 100
     aR    =    aL
    else
     aL    pinkish    0.2
     aR    pinkish    0.2
    endif
    
    /* FILTER */
    if ktype==6 then
     aFiltL    moogladder    aL,acf,kres
     aFiltR    moogladder    aR,acf,kres        
    else
     if changed:k(ktype)==1 then
      reinit RESTART_FILTER
     endif
     RESTART_FILTER:
     aFiltL ButlpIt aL, kcf, i(ktype)
     aFiltR ButlpIt aR, kcf, i(ktype)
     rireturn
    endif    
    
    aL    ntrpol    aL,aFiltL,kmix
    aR    ntrpol    aR,aFiltR,kmix
        outch 1, aL*alevel
        outch 2, aR*alevel
endin
        
</CsInstruments>

<CsScore>
i 1 0 [3600*24*7]
</CsScore>

</CsoundSynthesizer>
