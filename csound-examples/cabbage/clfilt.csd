<CsoundSynthesizer>

<CsOptions>
-d -n
</CsOptions>

<CsInstruments>
; clfilt — Cabbage examples (Iain McCurdy): Effects/Filters/clfilt.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; clfilt.csd
; ; Written by Iain McCurdy, 2012.
; 
; ; Port.     -   portamento applied to changes that are made to 'Freq.'
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

;SR IS SET BY HOST
ksmps   =   32      ; NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls  =   2       ; NUMBER OF CHANNELS (2=STEREO)
0dbfs   =   1

;Author: Iain McCurdy (2013)

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "cf", 1, 2, 2000, 20, 20000   ; Freq.
chn_k "port", 1, 2, 0.1, 0, 50   ; Port.
chn_k "npol", 1, 1, 24, 2, 80   ; N.Poles
chn_k "pbr", 1, 2, 14, 0.1, 50   ; Ripple
chn_k "sba", 1, 2, -60, -120, -1   ; Attenuation
chn_k "type", 1, 1, 1, 1, 2   ; 1 Lowpass · 2 Highpass
chn_k "kind", 1, 1, 2, 1, 3   ; 1 Butterworth · 2 Chebychev type I · 3 Chebychev type II
chn_k "mix", 1, 2, 1, 0, 1   ; Mix
chn_k "level", 1, 2, 0.3, 0, 1   ; Level
chn_k "test", 1, 1, 0, 0, 1   ; TEST

instr   1   ; widgets input
    gkcf        chnget   "cf"
    gkport      chnget   "port"
    gknpol      chnget   "npol"
    gknpol      init     2
    gkpbr       chnget   "pbr"
    gksba       chnget   "sba"
    gktype      chnget   "type"
    gktype      =        gktype - 1
    gktype      init     0
    gkkind      chnget   "kind"
    gkkind      =        gkkind - 1
    gkkind      init     0
    gkmix       chnget   "mix"
    gklevel     chnget   "level"
    gktest      chnget   "test"
endin

instr   2   ; clfilt - multimode filter
    kporttime   linseg   0, 0.001, 1
    kcf         portk    gkcf, kporttime * gkport
    kmix        portk    gkmix, kporttime * 0.1
    klevel      portk    gklevel, kporttime
    if gktest=0 then
     aL inch 1
     aR inch 2
    else
     aL         pinkish  0.5
     aR         =        aL
    endif
    
    ktrig       changed  gktype, gknpol, gkkind, gkpbr, gksba
    if ktrig==1 then
     reinit UPDATE
    endif
    UPDATE:
    aFiltL      clfilt   aL, kcf, i(gktype), i(gknpol), i(gkkind), i(gkpbr), i(gksba)
    aFiltR      clfilt   aR, kcf, i(gktype), i(gknpol), i(gkkind), i(gkpbr), i(gksba)
    rireturn

    aL          ntrpol   aL, aFiltL, kmix
    aR          ntrpol   aR, aFiltR, kmix
                outch 1, aL * klevel
                outch 2, aR * klevel
endin
        
</CsInstruments>

<CsScore>
i 1 0 [3600*24*7]
i 2 0.01 [3600*24*7]
</CsScore>

</CsoundSynthesizer>
