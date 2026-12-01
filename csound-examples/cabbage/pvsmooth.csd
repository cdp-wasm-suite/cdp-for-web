<CsoundSynthesizer>
<CsOptions>
-dm0 -n
</CsOptions>
<CsInstruments>
; pv Smooth — Cabbage examples (Iain McCurdy): Effects/Spectral/pvSmooth.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; ; apeCsound: 8 cabbageGetValue -> chnget; 2 cabbageSet/Create lines disabled; CHECK: other cabbage* opcodes still present
; 
; /* Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; pvSmooth.csd
; ; Written by Iain McCurdy, 2012.
; ; FFT feedback is disabled if amplitude smoothing is increased beyond zero. If this is not done the instrument will fail.
; 
; ; link    -    links 'Amp.Smooth' and 'Frq.Smooth'
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

; sr set by host
ksmps        =    32
nchnls       =    2
0dbfs        =    1    ;MAXIMUM AMPLITUDE

;Iain McCurdy
;http://iainmccurdy.org/csound.html
;Spectral smoothing effect.

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "acf", 1, 2, 0, 0, 1   ; Amp.Smooth
chn_k "link", 1, 1, 0, 0, 1   ; Link
chn_k "fcf", 1, 2, 0, 0, 1   ; Frq.Smooth
chn_k "FB", 1, 2, 0, 0, 0.999   ; Feedback
chn_k "FFT", 1, 1, 4, 1, 8   ; 1 128 · 2 256 · 3 512 · 4 1024 · 5 2048 · 6 4096 · 7 8192 · 8 16384
chn_k "delay", 1, 1, 0, 0, 1   ; Delay Comp.
chn_k "mix", 1, 2, 1, 0, 1   ; Mix
chn_k "lev", 1, 2, 0.5, 0, 1   ; Level

opcode    pvsmooth_module,a,akkkkkii
    ain,kacf,kfcf,kfeedback,kmix,klev,iFFT,idelay    xin
    f_FB        pvsinit  iFFT,iFFT/4,iFFT,1, 0                             ; INITIALISE FEEDBACK FSIG
    f_anal      pvsanal  ain, iFFT,iFFT/4,iFFT,1                           ; ANALYSE AUDIO INPUT SIGNAL AND OUTPUT AN FSIG
    f_mix       pvsmix   f_anal, f_FB                                      ; MIX AUDIO INPUT WITH FEEDBACK SIGNAL
    f_smooth    pvsmooth f_mix, kacf, kfcf                                 ; BLUR AMPLITUDE AND FREQUENCY VALUES OF AN F-SIGNAL
    f_FB        pvsgain  f_smooth, kfeedback                               ; CREATE FEEDBACK F-SIGNAL FOR NEXT PASS
    aout        pvsynth  f_smooth                                          ; RESYNTHESIZE THE f-SIGNAL AS AN AUDIO SIGNAL
    if idelay==1 then
     ain        delay    ain,(iFFT)/sr
    endif
    amix        ntrpol   ain, aout, kmix                                   ; CREATE DRY/WET MIX
                xout     amix*klev
endop

instr    1
    ainL inch 1
    ainR inch 2
    ;ainL,ainR    diskin    "808loop.wav",1,0,1    ;USE FOR TESTING
    ;ainL,ainR    diskin    "SynthPad.wav",1,0,1    ;USE FOR TESTING
    ;ainL         vco2      0.1,cpsoct(rspline:k(6,9,0.2,0.1))
    ;ainR         =         ainL
    
    kdelay      chnget    "delay"
    kfeedback   chnget    "FB"
    kacf        chnget    "acf"
    kfcf        chnget    "fcf"
    klink       chnget    "link"
    if klink==1 then
     if changed(kacf)==1 then
; apeCsound: GUI-only, disabled ->                 cabbageSetValue    "fcf",kacf
     elseif changed(kfcf)==1 then
; apeCsound: GUI-only, disabled ->                 cabbageSetValue    "acf",kfcf
     endif
    endif
    kfeedback   =                  (kacf>0?0:kfeedback)        ; feedback + amplitude smoothing can cause failure so we must protect against this
    kacf        =                  1-kacf
    kfcf        =                  1-kfcf
    kporttime   linseg             0,0.001,0.02
    kmix        chnget    "mix"
    klev        chnget    "lev"
    kFFT        chnget    "FFT"
    kFFT        init      4
    if changed:k(kFFT)==1 then
     reinit update
    endif
    update:
    aoutL       pvsmooth_module    ainL,kacf,kfcf,kfeedback,kmix,klev,2^(i(kFFT)+6),i(kdelay)
    aoutR       pvsmooth_module    ainR,kacf,kfcf,kfeedback,kmix,klev,2^(i(kFFT)+6),i(kdelay)
                outch 1, aoutL, 2, aoutR
endin

</CsInstruments>

<CsScore>
i 1 0 [60*60*24*7]
</CsScore>

</CsoundSynthesizer>
