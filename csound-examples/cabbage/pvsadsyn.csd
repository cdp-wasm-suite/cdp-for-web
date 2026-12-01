<CsoundSynthesizer>

<CsOptions>
-d -n
</CsOptions>

<CsInstruments>
; pvs Adsyn — Cabbage examples (Iain McCurdy): Effects/Spectral/pvsAdsyn.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; ; apeCsound: 8 cabbageGetValue -> chnget; Csound 7 fix: pvsadsyn args clamped at init (see pvsadsyn_module)
; 
; /* Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; pvsAdsyn.csd
; ; Written by Iain McCurdy, 2012.
; 
; ; Encapsulation of the pvsadsyn opcode.
; ; This opcode takes a streaming phase vocoding analysis and reconstitutes it as an audio signal with user-definable parameters
; ;  for the number of bins to include, the bin from which to begin resynthesis (bin offset) and the option of skipping bins and not
; ;  resynthesising them one after another (Bin Incr.)
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

; sr is set by host
ksmps        =    32
nchnls       =    2
0dbfs        =    1    ; MAXIMUM AMPLITUDE

;Author: Iain McCurdy (2012)
;http://iainmccurdy.org/csound.html

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "fmod", 1, 2, 1, 0.25, 4   ; Freq.Mod.
chn_k "noscs", 1, 1, 256, 1, 1024   ; Num.Osc.s
chn_k "binoffset", 1, 1, 1, 0, 256   ; Bin Offset
chn_k "binincr", 1, 1, 1, 1, 32   ; Bin Incr.
chn_k "FFT", 1, 1, 4, 1, 7   ; 1 128 · 2 256 · 3 512 · 4 1024 · 5 2048 · 6 4096 · 7 8192
chn_k "feedback", 1, 2, 0, 0, 0.99   ; Feedback
chn_k "mix", 1, 2, 1, 0, 1   ; Mix
chn_k "lev", 1, 2, 0.5, 0, 5   ; Level

opcode    pvsadsyn_module,a,akkkkkki
    ain,kfmod,knoscs,kbinoffset,kbinincr,kfeedback,kmix,iFFT    xin
    aresyn       init     0
    f_anal       pvsanal  ain+(aresyn*kfeedback), iFFT, iFFT/4, iFFT, 1        ; ANALYSE AUDIO INPUT SIGNAL AND OUTPUT AN FSIG
    knossc       init     256
    ktrig        changed  knoscs,kbinoffset,kbinincr
    if ktrig==1 then
     reinit    UPDATE2
    endif
    UPDATE2:
    ; apeCsound / Csound 7: at the first init pass the k-inputs of the UDO can
    ; still be 0, and pvsadsyn aborts with "ibin incr must be positive";
    ; clamp the i-time copies to valid values (offset >= 0, incr >= 1, oscs >= 1)
    ibinoffset   =        max(0, int(i(kbinoffset)))
    ibinincr     =        max(1, int(i(kbinincr)))
    inoscs       limit    int(i(knoscs)), 1, max(1, (((iFFT*0.5)+1)-ibinoffset)/ibinincr)
    aresyn       pvsadsyn f_anal, inoscs, kfmod , ibinoffset, ibinincr    ; RESYNTHESIZE FROM THE fsig USING pvsadsyn
    rireturn
    amix         ntrpol   ain, aresyn, kmix                                     ; CREATE DRY/WET MIX
                 xout     amix
endop

instr    1
    ; audio input
    ainL inch 1
    ainR inch 2
    ;ainL poscil  0.1,330
    ;ainR = ainL
    ;ainL,ainR    diskin    "/Users/iainmccurdy/Documents/iainmccurdy.org/CsoundRealtimeExamples/SourceMaterials/SynthPad.wav",1,0,1    ;USE FOR TESTING
    kmix         chnget   "mix"
    kfmod        chnget   "fmod"
    knoscs       chnget   "noscs"
    knoscs       init              256
    kbinoffset   chnget   "binoffset"
    kbinoffset   init              1
    kbinincr     chnget   "binincr"
    kbinincr     init              1
    klev         chnget   "lev"
    kfeedback    chnget   "feedback"
    
    /* SET FFT ATTRIBUTES */
    kFFT         chnget    "FFT"
    ;;printk2 2^(katt_table+5)
    kFFT         init      4
    if changed:k(kFFT)==1 then
     reinit UPDATE
    endif
    UPDATE:
    aoutL        pvsadsyn_module    ainL,kfmod,knoscs,kbinoffset,kbinincr,kfeedback,kmix,2^(i(kFFT)+6)
    aoutR        pvsadsyn_module    ainR,kfmod,knoscs,kbinoffset,kbinincr,kfeedback,kmix,2^(i(kFFT)+6)
    rireturn
                 outch 1, aoutL*klev, 2, aoutR*klev
endin

</CsInstruments>

<CsScore>
i 1 0 z
</CsScore>

</CsoundSynthesizer>
