<CsoundSynthesizer>

<CsOptions>
-d -n
</CsOptions>

<CsInstruments>
; pvs Warp — Cabbage examples (Iain McCurdy): Effects/Spectral/pvsWarp.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; pvsWarp.csd
; ; Written by Iain McCurdy, 2012.
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

; sr is set by host
ksmps         =     32
nchnls         =     2
0dbfs        =    1    ;MAXIMUM AMPLITUDE

;Author: Iain McCurdy (2012)
;http://iainmccurdy.org/csound.html

/* FFT attribute tables */
giFFTattributes1    ftgen    0, 0, 4, -2,   64,  32,   64, 1
giFFTattributes2    ftgen    0, 0, 4, -2,  128,  64,  128, 1
giFFTattributes3    ftgen    0, 0, 4, -2,  256, 128,  256, 1
giFFTattributes4    ftgen    0, 0, 4, -2,  512, 128,  512, 1
giFFTattributes5    ftgen    0, 0, 4, -2, 1024, 256, 1024, 1
giFFTattributes6    ftgen    0, 0, 4, -2, 2048, 512, 2048, 1
giFFTattributes7    ftgen    0, 0, 4, -2, 4096,1024, 4096, 1
giFFTattributes8    ftgen    0, 0, 4, -2, 8192,2048, 8192, 1

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "scal", 1, 2, 1, 0.1, 4   ; Scale
chn_k "shift", 1, 2, 0, -5000, 5000   ; Shift
chn_k "FB", 1, 2, 0, 0, 0.99   ; Feedback
chn_k "att_table", 1, 1, 4, 1, 7   ; 1 128 · 2 256 · 3 512 · 4 1024 · 5 2048 · 6 4096 · 7 8192
chn_k "DelayComp", 1, 1, 0, 0, 1   ; Delay Comp.
chn_k "mix", 1, 2, 1, 0, 1   ; Mix
chn_k "lev", 1, 2, 0.5, 0, 1   ; Level

opcode    pvswarp_module,a,akkkkiiiii
    ain,kscal,kshift,kfeedback,kmix,iFFTsize,ioverlap,iwinsize,iwintype,iDelayComp    xin
    aout        init    0
    ;f_FB        pvsinit iFFTsize,ioverlap,iwinsize,iwintype, 0            ;INITIALISE FEEDBACK FSIG
    f_anal      pvsanal    ain+(aout*kfeedback), iFFTsize, ioverlap, iwinsize, iwintype        ;ANALYSE AUDIO INPUT SIGNAL AND OUTPUT AN FSIG
    ;f_mix        pvsmix    f_anal, f_FB                        ;MIX AUDIO INPUT WITH FEEDBACK SIGNAL
    f_warp        pvswarp    f_anal, kscal, kshift                    ;WARP SPECTRAL ENVELOPE VALUES OF AN F-SIGNAL USING BOTH SCALING AND SHIFTING
    ;f_FB        pvsgain f_warp, kfeedback                     ;CREATE FEEDBACK F-SIGNAL FOR NEXT PASS
    aout        pvsynth f_warp                                      ;RESYNTHESIZE THE f-SIGNAL AS AN AUDIO SIGNAL
    if(kfeedback>0) then
     aout        clip    aout,0,0dbfs
    endif
    if iDelayComp==1 then
     ain    delay    ain,iwinsize/sr
    endif
    amix        ntrpol        ain, aout, kmix                    ;CREATE DRY/WET MIX
            xout        amix    
endop

instr    1
    ainL inch 1
    ainR inch 2
    ;ainL,ainR    diskin    "SynthPad.wav",1,0,1    ;USE FOR TESTING
    kscal        chnget    "scal"
    kshift        chnget    "shift"
    kfeedback    chnget    "FB"
    kmix        chnget    "mix"
    klev        chnget    "lev"
    kDelayComp    chnget    "DelayComp"
    ainL        =    ainL*klev
    ainR        =    ainR*klev

    /* SET FFT ATTRIBUTES */
    katt_table    chnget    "att_table"    ; FFT atribute table
    katt_table    init    5
    ktrig        changed    katt_table,kDelayComp
    if ktrig==1 then
     reinit update
    endif
    update:
    iFFTsize    table    0, giFFTattributes1 + i(katt_table) - 1
    ioverlap    table    1, giFFTattributes1 + i(katt_table) - 1
    iwinsize    table    2, giFFTattributes1 + i(katt_table) - 1
    iwintype    table    3, giFFTattributes1 + i(katt_table) - 1
    /*-------------------*/

    aoutL        pvswarp_module    ainL,kscal,kshift,kfeedback,kmix,iFFTsize,ioverlap,iwinsize,iwintype,i(kDelayComp)
    aoutR        pvswarp_module    ainR,kscal,kshift,kfeedback,kmix,iFFTsize,ioverlap,iwinsize,iwintype,i(kDelayComp)
            outch 1, aoutL
            outch 2, aoutR
endin

</CsInstruments>

<CsScore>
i 1 0 [60*60*24*7]
</CsScore>

</CsoundSynthesizer>
