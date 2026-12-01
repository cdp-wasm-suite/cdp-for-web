<CsoundSynthesizer>
<CsOptions>
-d -n
</CsOptions>
<CsInstruments>
; pv Scale — Cabbage examples (Iain McCurdy): Effects/Spectral/pvScale.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; pvScale.csd
; ; Written by Iain McCurdy, 2012. Updated 2015.
; 
; ; Pitch scaling interval can be defined either in semitones and cents or as a ratio (fraction).
; 
; ; Three methods of feedback are possible:
; ;  1: "F Sig" Direct feeding back of the fft signal
; ;  2: "Audio" feeding back of the audio signal, therefore each time the signal will be resynthesized anf then re-analysed. Additional delay will also be induced when feeding back.
; ;  3: "Iter. A number of iterations are defined, creating a stack of pitch shifted signals. This method will be CPU costly if "Iter." is high. Some CPU can be saved by reducing "FFT Size"
; 
; ; FFT Size    -    Larger values will retain spectral accuracy at the expense of time accuracy
; ;            Smaller values will improve time accuracy at the expense of spectral accuracy.
; ;            In general smaller values are preferrable with rhythmic material and larger values are preferrable with melodic material.
; 
; ; Port.        -    Portamento time applied to changed made to the pitch scaling interval
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

; sr is set by host
ksmps         =     32
nchnls         =     2
0dbfs        =    1    ;MAXIMUM AMPLITUDE

;Iain McCurdy
;http://iainmccurdy.org/csound.html
;Pitch shifting effect using pvs scale opcode.

/* FFT attribute tables */
giFFTsizes    ftgen    0, 0, 8, -2, 64, 128, 256, 512, 1024, 2048, 4096, 8192

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "IntervalMode", 1, 1, 1, 1, 2   ; 1 Semitone · 2 Ratio
chn_k "FB", 1, 2, 0, 0, 0.99   ; Feedback
chn_k "Iter", 1, 1, 1, 1, 10   ; Iter.
chn_k "FB_mode", 1, 1, 1, 1, 3   ; 1 F Sig. · 2 Audio · 3 Iter.
chn_k "formants", 1, 1, 1, 1, 3   ; 1 Ignore · 2 Keep 1 · 3 Keep 2
chn_k "FFTsize", 1, 1, 6, 1, 8   ; 1 64 · 2 128 · 3 256 · 4 512 · 5 1024 · 6 2048 · 7 4096 · 8 8192
chn_k "port", 1, 2, 0.05, 0, 30   ; Port.
chn_k "mix", 1, 2, 0.5, 0, 1   ; Mix
chn_k "lev", 1, 2, 0.5, 0, 1   ; Level
; @group Semitone
chn_k "semis", 1, 1, 7, -24, 24   ; Semitones
chn_k "cents", 1, 1, 0, -100, 100   ; Cents
; @group Ratio
chn_k "Numerator", 1, 1, 3, 1, 99   ; Numerator
chn_k "Denominator", 1, 1, 2, 1, 99   ; Denominator

opcode    pvscale_module,a,akkkkkki
    ain,kscale,kformants,kfeedback,kFB_mode,kmix,klev,iFFTsize    xin
    if(kFB_mode==0) then
     f_FB        pvsinit iFFTsize, iFFTsize/4, iFFTsize, 1, 0            ;INITIALISE FEEDBACK FSIG
     f_anal      pvsanal    ain, iFFTsize, iFFTsize/4, iFFTsize, 1            ;ANALYSE AUDIO INPUT SIGNAL AND OUTPUT AN FSIG
     f_mix        pvsmix    f_anal, f_FB                        ;MIX AUDIO INPUT WITH FEEDBACK SIGNAL
     f_scale        pvscale f_mix, kscale                    ;RESCALE FREQUENCIES
     f_FB        pvsgain f_scale, kfeedback                     ;CREATE FEEDBACK F-SIGNAL FOR NEXT PASS
     aout        pvsynth f_scale                                      ;RESYNTHESIZE THE f-SIGNAL AS AN AUDIO SIGNAL
    else
     aFB        init    0
     f_anal      pvsanal    ain+aFB, iFFTsize, iFFTsize/4, iFFTsize, 1        ;ANALYSE AUDIO INPUT SIGNAL AND OUTPUT AN FSIG
     f_scale        pvscale f_anal, kscale, kformants-1            ;RESCALE FREQUENCIES
     aout        pvsynth f_scale                                      ;RESYNTHESIZE THE f-SIGNAL AS AN AUDIO SIGNAL
     aFB        =    aout*kfeedback
    endif    
    amix        ntrpol        ain, aout, kmix                    ;CREATE DRY/WET MIX
            xout        amix*klev    
endop

opcode    pvscale_module_iter,a,akkikkip
    ain,kscale,kformants,iIter,kFB_mode,kporttime,iFFTsize,iCount    xin
    aout,amix    init    0
    f_anal      pvsanal    ain, iFFTsize, iFFTsize/4, iFFTsize, 1        ;ANALYSE AUDIO INPUT SIGNAL AND OUTPUT AN FSIG
    kscaleL        portk    kscale^iCount, kporttime 
    f_scale        pvscale f_anal, kscaleL, kformants-1        ;RESCALE FREQUENCIES
    aout        pvsynth f_scale
    if iCount<iIter then
     amix    pvscale_module_iter    ain,kscale,kformants,iIter,kFB_mode,kporttime,iFFTsize,iCount+1
    endif    
                                          ;RESYNTHESIZE THE f-SIGNAL AS AN AUDIO SIGNAL
            xout        aout+amix    
endop

instr    1
    /* GUI WIDGETS SHOWING AND HIDING FOR INTERVAL DEFINITION CONTROLS */
    kIntervalMode    chnget    "IntervalMode"
    if changed(kIntervalMode)==1 then
     if kIntervalMode==1 then
          chnset    "visible(1)","semitone_ident"
          chnset    "visible(0)","ratio_ident"
     else
          chnset    "visible(0)","semitone_ident"     
          chnset    "visible(1)","ratio_ident"
     endif
    endif

    /* GUI WIDGETS SHOWING AND HIDING FOR FEEDBACK CONTROLS */
    kFB_mode    chnget    "FB_mode"
    if changed(kFB_mode)==1 then
     if kFB_mode==3 then
          chnset    "visible(0)","feedback_ident"
          chnset    "visible(1)","iter_ident"
     else
          chnset    "visible(1)","feedback_ident"
          chnset    "visible(0)","iter_ident"
     endif
    endif
    
    ainL inch 1
    ainR inch 2
    ;ainL,ainR    diskin2    "SynthPad.wav",1,0,1
    ;ainL    vco2    0.3,300,4,0.5
    ainR    =    ainL
    kmix    chnget    "mix"
    kFB    chnget    "FB"
    kIter    chnget    "Iter"
    kformants    chnget    "formants"
    
    /* SET FFT ATTRIBUTES */
    kFFTsize    chnget    "FFTsize"
    kFFTsize    init    6
    ktrig        changed    kFFTsize,kformants,kIter
    if ktrig==1 then
     reinit update
    endif
    update:

    /* PORTAMENTO TIME FUNCTION */
    kporttime    linseg    0,0.001,1    ; ramp-up function
    kport        chnget    "port"        ; widget        
    kporttime    *=    kport        ; combine ramp-up and widget value

    iFFTsize    table    i(kFFTsize)-1, giFFTsizes
    /*-------------------*/
    
    kfeedback    chnget    "FB"
    ksemis        chnget    "semis"
    kcents        chnget    "cents"
    kNumerator    chnget    "Numerator"
    kDenominator    chnget    "Denominator"
    
    kmix        chnget    "mix"
    klev        chnget    "lev"
    
    kscale        =    kIntervalMode = 1 ? semitone(ksemis)*cent(kcents) : kNumerator/kDenominator

    if kFB_mode==3 then
     aoutL        pvscale_module_iter    ainL,kscale,kformants,i(kIter),kFB_mode,kporttime,iFFTsize
     aoutR        pvscale_module_iter    ainR,kscale,kformants,i(kIter),kFB_mode,kporttime,iFFTsize
     aoutL        ntrpol    ainL,aoutL,kmix
     aoutR        ntrpol    ainR,aoutR,kmix
     aoutL        *=    klev
     aoutR        *=    klev     
    else
     kscale        portk    kscale, kporttime
     aoutL        pvscale_module    ainL,kscale,kformants,kfeedback,kFB_mode,kmix,klev,iFFTsize
     aoutR        pvscale_module    ainR,kscale,kformants,kfeedback,kFB_mode,kmix,klev,iFFTsize
    endif
    
            outch 1, aoutR
            outch 2, aoutR
endin

</CsInstruments>

<CsScore>
i 1 0 [60*60*24*7]
</CsScore>

</CsoundSynthesizer>
