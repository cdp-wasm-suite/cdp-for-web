<CsoundSynthesizer>

<CsOptions>
-d -n
</CsOptions>

<CsInstruments>
; clip — Cabbage examples (Iain McCurdy): Effects/Distortion/clip.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

;sr is set by the host
ksmps   =   32      ; NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls  =   2       ; NUMBER OF CHANNELS (2=STEREO)
0dbfs   =   1

i_  ftgen  1000,0,256,10,1

; Author: Iain McCurdy (2012)

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "InGain", 1, 2, 1, 1, 10   ; Input Gain
chn_k "limit", 1, 2, 1, 0.001, 1   ; Limit
chn_k "arg", 1, 2, 0.5, 0, 1   ; Argument
chn_k "method", 1, 1, 1, 1, 3   ; 1 B.D.J. · 2 Sine · 3 Tanh
chn_k "GainComp", 1, 1, 0, 0, 1   ; Gain Compensation
chn_k "level", 1, 2, 0.7, 0, 10   ; Level

instr   1
    kInGain     chnget    "InGain"
    kGainComp   chnget    "GainComp"
    klimit      chnget    "limit"
    kmethod     chnget    "method"
    kmethod     init      1
    karg        chnget    "arg"
    klevel      chnget    "level"
    asigL       =         inch:a(1) * kInGain
    asigR       =         inch:a(2) * kInGain
          
    ; CLIP METER
    krmsL       =         rms:k(asigL,10) * 3
    krmsR       =         rms:k(asigR,10) * 3
    if ( trigger:k(krmsL,klimit,0)==1 || trigger:k(krmsR,klimit,0)==1 ) then
                chnset    k(1),"clip_light"
    elseif ( trigger:k(krmsL,klimit,1)==1 ||trigger:k(krmsR,klimit,1)==1 ) then
                chnset    k(0),"clip_light"
    endif

    if  changed(klimit,kmethod,karg)==1 then                          ; IF A VARIABLE CHANGE INDICATOR IS RECEIVED...
        reinit  UPDATE                                                ; ...BEGIN A REINITIALISATION PASS FROM LABEL 'START' 
    endif                                                             ; END OF CONDITIONAL BRANCHING
    UPDATE:                                                           ; LABEL
    asigL       clip        asigL, i(kmethod)-1, i(klimit), i(karg)
    asigR       clip        asigR, i(kmethod)-1, i(klimit), i(karg)

    ; display transfer function
    kPtr   init      0
    while kPtr<ftlen(1000) do
    kVal   init      -1
    aVal   clip      a(kVal), i(kmethod)-1, i(klimit), i(karg)
           tablew    k(aVal), kPtr, 1000
    kPtr   +=        1
    kVal   +=        2/ftlen(1000)
    od
           chnset    "tableNumber(1000)", "TF"
           
    rireturn                                                          ; RETURN TO PERFORMANCE PASSES FROM INITIALISATION PASS
    if (kGainComp==1) then
     asigL      =           asigL * (1/sqrt(klimit))
     asigR      =           asigR * (1/sqrt(klimit))
    endif
                outch 1, asigL * klevel
                outch 2, asigR * klevel
endin

</CsInstruments>

<CsScore>
i 1 0 [3600*24*7]
</CsScore>

</CsoundSynthesizer>
