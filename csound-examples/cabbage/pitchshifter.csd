<CsoundSynthesizer>
<CsOptions>
-d -n
</CsOptions>
<CsInstruments>
; Pitch Shifter — Cabbage examples (Iain McCurdy): Effects/Spectral/PitchShifter.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; PitchShifter.csd
; ; Written by Iain McCurdy, 2015.
; 
; ; A pitch shifter using the traditional delay buffer write-read method.
; ; Two buffers are used per channel (therefore four in total).
; ; Each overlapping buffer is gated using a hanning window in order to prevent discontinuities
; ; Snap        -    when pressed forces 'Semitones' to an integer.
; 
; ; Three modes are provided:
; ;     Feedback    -    a standard single pitchshifter unit with feedback (2 feedback modes are offered)
; ;    Interative    -    the user can choose the number of simultaneous pitchshifter units.
; ;                Pitchshifting intervals of the various units are related additively, e.g. if semitones=12, the first unit is 12, the second 24, the third 36 etc. (similar to feedback mode)
; ;    Harmonic    -    Iterative units are harmonically related. E.g. normal harmonic series of intervals is generated if semitones=12. i.e. first interval of the harmonic series is 1 octave
; 
; ; FB.Method    -    selects from two different feedback methods:
; ;              'Indiv.' - each buffer feeds back into itself
; ;              'Global' - the gated and mixed buffers from each channel are fed back into both of the buffers for that channel.
; ; Smooth    -    Basically portamento time governing the filtering of changes made to 'Semitones' and 'Delay'. If zero, portmento filtering is bypassed entirely.
; ; Window    -    Selects the window shape used to envelope the overlapping buffers
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

; sr set by host
ksmps         =     32
nchnls         =     2
0dbfs        =    1    ;MAXIMUM AMPLITUDE


giHanning    ftgen    0, 0, 4097,  20, 2
giTriangle   ftgen    0, 0, 4097,  20, 3
giHalfSine   ftgen    0, 0, 4097,   9, 0.5, 1, 0
giSquare     ftgen    0, 0, 4097,   7, 0, 64, 1, 4096-128, 1, 64, 0
giPulse      ftgen    0, 0, 4097,  20, 6, 1, 0.5
giPerc       ftgen    0, 0, 4097,  16, 0, 64, -2, 1,   4096-64, -2, 0
giRevPerc    ftgen    0, 0, 4097,  16, 0, 4096-64, -2, 1, 64, -2, 0



; ---- parameters (were GUI controls): automatable in the node ----
chn_k "IntervalMode", 1, 1, 1, 1, 2   ; 1 Semitone · 2 Ratio
chn_k "Mode", 1, 1, 1, 1, 3   ; 1 Feedback · 2 Iteration · 3 Harmonic
chn_k "Feedback", 1, 2, 0.9, 0, 1   ; Feedback
chn_k "FBMethod", 1, 1, 1, 1, 2   ; 1 Indiv. · 2 Global
chn_k "NIter", 1, 1, 3, 1, 10   ; Iterations
chn_k "Delay", 1, 2, 0.1, 0.01, 4   ; Delay
chn_k "Smooth", 1, 2, 0, 0, 99   ; Smooth
chn_k "Window", 1, 1, 1, 1, 7   ; 1 Hanning · 2 Triangle · 3 Half Sine · 4 Square · 5 Pulse · 6 Perc.…
chn_k "Mix", 1, 2, 0.5, 0, 1   ; Mix
chn_k "Level", 1, 2, 1, 0, 1   ; Level
; @group Ratio
chn_k "Numerator", 1, 1, 3, 1, 99   ; Numerator
chn_k "Denominator", 1, 1, 2, 1, 99   ; Denominator
; @group Semitones
chn_k "Semitones", 1, 2, 0, -48, 48   ; Semitones
chn_k "Snap", 1, 1, 0, 0, 1   ; Snap

opcode    pitchshifter, aa, aakkkkii    ; individual buffer feedback
    ainL,ainR,kratio,kfeedback,kDelay,kSmooth,imaxdelay,iwfn    xin
    setksmps    1

    kPortTime    linseg    0,0.001,1
    if kSmooth>0 then                    ; portamento smoothing
     kratio        portk    kratio, kPortTime*kSmooth    
     kDelay        portk    kDelay, kPortTime*kSmooth    
    endif

    aDelay        interp    kDelay

    arate        =    (kratio-1)/kDelay             ; SUBTRACT 1/1 SPEED

    aphase1        phasor    -arate                 ; MOVING PHASE 1-0
    aphase2        phasor    -arate, .5             ; MOVING PHASE 1-0 - PHASE OFFSET BY 180 DEGREES (.5 RADIANS)
    
    agate1        tablei    aphase1, iwfn, 1, 0, 1  ;
    agate2        tablei    aphase2, iwfn, 1, 0, 1  ;
    
    abuf1        delayr    imaxdelay                ; DECLARE DELAY BUFFER
    adelsig1    deltap3    aphase1 * aDelay         ; VARIABLE TAP
    aGatedSig1    =    adelsig1 * agate1
            delayw    ainL + (aGatedSig1*kfeedback) ; WRITE AUDIO TO THE BEGINNING OF THE DELAY BUFFER, MIX IN FEEDBACK SIGNAL - PROPORTION DEFINED BY gkFB
    
    abuf2        delayr    imaxdelay                ; DECLARE DELAY BUFFER
    adelsig2    deltap3    aphase2 * aDelay         ; VARIABLE TAP
    aGatedSig2    =    adelsig2 * agate2
            delayw    ainL + (aGatedSig2*kfeedback) ; WRITE AUDIO TO THE BEGINNING OF THE DELAY BUFFER, MIX IN FEEDBACK SIGNAL - PROPORTION DEFINED BY gkFB

    abuf3        delayr    imaxdelay                ; DECLARE DELAY BUFFER
    adelsig3    deltap3    aphase1 * aDelay         ; VARIABLE TAP
    aGatedSig3    =    adelsig3 * agate1
            delayw    ainR + (aGatedSig3*kfeedback) ; WRITE AUDIO TO THE BEGINNING OF THE DELAY BUFFER, MIX IN FEEDBACK SIGNAL - PROPORTION DEFINED BY gkFB
    
    abuf4        delayr    imaxdelay                ; DECLARE DELAY BUFFER
    adelsig4    deltap3    aphase2 * aDelay         ; VARIABLE TAP
    aGatedSig4    =    adelsig4 * agate2
            delayw    ainR + (aGatedSig4*kfeedback) ; WRITE AUDIO TO THE BEGINNING OF THE DELAY BUFFER, MIX IN FEEDBACK SIGNAL - PROPORTION DEFINED BY gkFB
            
    aGatedMixL    =    (aGatedSig1 + aGatedSig2) * 0.5
    aGatedMixR    =    (aGatedSig3 + aGatedSig4) * 0.5
            xout    aGatedMixL, aGatedMixR
endop


opcode    pitchshifter2, aa, aakkkkii    ; global feedback signal
    ainL,ainR,kratio,kfeedback,kDelay,kSmooth,imaxdelay,iwfn    xin
    setksmps    1

    kPortTime    linseg    0,0.001,1
    ;if kSmooth>0 then                    ; portamento smoothing
     kratio        portk    kratio, kPortTime*kSmooth    
     kDelay        portk    kDelay, kPortTime*kSmooth    
    ;endif

    aDelay        interp    kDelay

    arate        =    (kratio-1)/kDelay        ;SUBTRACT 1/1 SPEED
    aphase1        phasor    -arate                ;MOVING PHASE 1-0
    aphase2        phasor    -arate, .5            ;MOVING PHASE 1-0 - PHASE OFFSET BY 180 DEGREES (.5 RADIANS)
    
    agate1        tablei    aphase1, iwfn, 1, 0, 1        ;
    agate2        tablei    aphase2, iwfn, 1, 0, 1        ;

    aGatedMixL,aGatedMixR    init    0
    
    abuf1        delayr    imaxdelay            ;DECLARE DELAY BUFFER
    adelsig1    deltap3    aphase1 * aDelay        ;VARIABLE TAP
    aGatedSig1    =    adelsig1 * agate1
            delayw    ainL + (aGatedMixL*kfeedback)    ;WRITE AUDIO TO THE BEGINNING OF THE DELAY BUFFER, MIX IN FEEDBACK SIGNAL - PROPORTION DEFINED BY gkFB
    
    abuf2        delayr    imaxdelay            ;DECLARE DELAY BUFFER
    adelsig2    deltap3    aphase2 * aDelay        ;VARIABLE TAP
    aGatedSig2    =    adelsig2 * agate2
            delayw    ainL + (aGatedMixL*kfeedback)    ;WRITE AUDIO TO THE BEGINNING OF THE DELAY BUFFER, MIX IN FEEDBACK SIGNAL - PROPORTION DEFINED BY gkFB

    abuf3        delayr    imaxdelay            ;DECLARE DELAY BUFFER
    adelsig3    deltap3    aphase1 * aDelay        ;VARIABLE TAP
    aGatedSig3    =    adelsig3 * agate1
            delayw    ainR + (aGatedMixR*kfeedback)        ;WRITE AUDIO TO THE BEGINNING OF THE DELAY BUFFER, MIX IN FEEDBACK SIGNAL - PROPORTION DEFINED BY gkFB
    
    abuf4        delayr    imaxdelay            ;DECLARE DELAY BUFFER
    adelsig4    deltap3    aphase2 * aDelay        ;VARIABLE TAP
    aGatedSig4    =    adelsig4 * agate2
            delayw    ainR + (aGatedMixR*kfeedback)        ;WRITE AUDIO TO THE BEGINNING OF THE DELAY BUFFER, MIX IN FEEDBACK SIGNAL - PROPORTION DEFINED BY gkFB
            
    aGatedMixL    =    (aGatedSig1 + aGatedSig2) * 0.5
    aGatedMixR    =    (aGatedSig3 + aGatedSig4) * 0.5
    
            xout    aGatedMixL, aGatedMixR
endop


; ITERATIVE PITCHSHIFTER
opcode    pitchshifter3, aa, aakikkiip    ; global feedback signal
    ainL,ainR,kratio,iNIter,kDelay,kSmooth,imaxdelay,iwfn,iCount    xin
    setksmps    1

    kPortTime    linseg    0,0.001,1
    ;if kSmooth>0 then                    ; portamento smoothing
     kratioL    portk    kratio^iCount, kPortTime*kSmooth    
     kDelay        portk    kDelay, kPortTime*kSmooth    
    ;endif

    aDelay        interp    kDelay

    arate        =    (kratioL-1)/kDelay        ;SUBTRACT 1/1 SPEED
    aphase1        phasor    -arate                ;MOVING PHASE 1-0
    aphase2        phasor    -arate, .5            ;MOVING PHASE 1-0 - PHASE OFFSET BY 180 DEGREES (.5 RADIANS)
    
    agate1        tablei    aphase1, iwfn, 1, 0, 1        ;
    agate2        tablei    aphase2, iwfn, 1, 0, 1        ;

    aGatedMixL,aGatedMixR    init    0
    
    abuf1        delayr    imaxdelay            ;DECLARE DELAY BUFFER
    adelsig1    deltap3    aphase1 * aDelay        ;VARIABLE TAP
    aGatedSig1    =    adelsig1 * agate1
            delayw    ainL                ;WRITE AUDIO TO THE BEGINNING OF THE DELAY BUFFER, MIX IN FEEDBACK SIGNAL - PROPORTION DEFINED BY gkFB
    
    abuf2        delayr    imaxdelay            ;DECLARE DELAY BUFFER
    adelsig2    deltap3    aphase2 * aDelay        ;VARIABLE TAP
    aGatedSig2    =    adelsig2 * agate2
            delayw    ainL                ;WRITE AUDIO TO THE BEGINNING OF THE DELAY BUFFER, MIX IN FEEDBACK SIGNAL - PROPORTION DEFINED BY gkFB

    abuf3        delayr    imaxdelay            ;DECLARE DELAY BUFFER
    adelsig3    deltap3    aphase1 * aDelay        ;VARIABLE TAP
    aGatedSig3    =    adelsig3 * agate1
            delayw    ainR                ;WRITE AUDIO TO THE BEGINNING OF THE DELAY BUFFER, MIX IN FEEDBACK SIGNAL - PROPORTION DEFINED BY gkFB
    
    abuf4        delayr    imaxdelay            ;DECLARE DELAY BUFFER
    adelsig4    deltap3    aphase2 * aDelay        ;VARIABLE TAP
    aGatedSig4    =    adelsig4 * agate2
            delayw    ainR                ;WRITE AUDIO TO THE BEGINNING OF THE DELAY BUFFER, MIX IN FEEDBACK SIGNAL - PROPORTION DEFINED BY gkFB
            
    aGatedMixL    =    (aGatedSig1 + aGatedSig2) * 0.5
    aGatedMixR    =    (aGatedSig3 + aGatedSig4) * 0.5
    
    aMixL,aMixR    init    0
    if iCount<iNIter then
     aMixL,aMixR    pitchshifter3    ainL,ainR,kratio,iNIter,kDelay,kSmooth,imaxdelay,iwfn,iCount+1
    endif
    
            xout    aGatedMixL + aMixL, aGatedMixR + aMixR
endop


; HARMONIC ITERATIVE
opcode    pitchshifter4, aa, aakikkiip    ; global feedback signal
    ainL,ainR,kratio,iNIter,kDelay,kSmooth,imaxdelay,iwfn,iCount    xin
    setksmps    1

    kratio    =    kratio * (iCount+1)/iCount
    iratio    =    i(kratio) * (iCount+1)/iCount

    kPortTime    linseg    0,0.001,1
    if kSmooth>0 then                    ; portamento smoothing
     kratio        portk    kratio, kPortTime*kSmooth    
     kDelay        portk    kDelay, kPortTime*kSmooth    
    endif

    aDelay        interp    kDelay
    ;koctfract    =    kSemitones/12            ;TRANSPOSITION AS FRACTION OF AN OCTAVE
    ;kratio        =    cpsoct(8+koctfract)/cpsoct(8)    ;RATIO OF NEW FREQ TO A DECLARED BASE FREQUENCY (MIDDLE C)

    arate        =    (kratio-1)/kDelay        ;SUBTRACT 1/1 SPEED
    aphase1        phasor    -arate                ;MOVING PHASE 1-0
    aphase2        phasor    -arate, .5            ;MOVING PHASE 1-0 - PHASE OFFSET BY 180 DEGREES (.5 RADIANS)
    
    agate1        tablei    aphase1, iwfn, 1, 0, 1        ;
    agate2        tablei    aphase2, iwfn, 1, 0, 1        ;

    aGatedMixL,aGatedMixR    init    0
    
    abuf1        delayr    imaxdelay            ;DECLARE DELAY BUFFER
    adelsig1    deltap3    aphase1 * aDelay        ;VARIABLE TAP
    aGatedSig1    =    adelsig1 * agate1
            delayw    ainL                ;WRITE AUDIO TO THE BEGINNING OF THE DELAY BUFFER, MIX IN FEEDBACK SIGNAL - PROPORTION DEFINED BY gkFB
    
    abuf2        delayr    imaxdelay            ;DECLARE DELAY BUFFER
    adelsig2    deltap3    aphase2 * aDelay        ;VARIABLE TAP
    aGatedSig2    =    adelsig2 * agate2
            delayw    ainL                ;WRITE AUDIO TO THE BEGINNING OF THE DELAY BUFFER, MIX IN FEEDBACK SIGNAL - PROPORTION DEFINED BY gkFB

    abuf3        delayr    imaxdelay            ;DECLARE DELAY BUFFER
    adelsig3    deltap3    aphase1 * aDelay        ;VARIABLE TAP
    aGatedSig3    =    adelsig3 * agate1
            delayw    ainR                ;WRITE AUDIO TO THE BEGINNING OF THE DELAY BUFFER, MIX IN FEEDBACK SIGNAL - PROPORTION DEFINED BY gkFB
    
    abuf4        delayr    imaxdelay            ;DECLARE DELAY BUFFER
    adelsig4    deltap3    aphase2 * aDelay        ;VARIABLE TAP
    aGatedSig4    =    adelsig4 * agate2
            delayw    ainR                ;WRITE AUDIO TO THE BEGINNING OF THE DELAY BUFFER, MIX IN FEEDBACK SIGNAL - PROPORTION DEFINED BY gkFB
            
    aGatedMixL    =    (aGatedSig1 + aGatedSig2) * 0.5
    aGatedMixR    =    (aGatedSig3 + aGatedSig4) * 0.5
    
    aMixL,aMixR    init    0
    if iCount<iNIter then
     aMixL,aMixR    pitchshifter4    ainL,ainR,kratio,iNIter,kDelay,kSmooth,imaxdelay,iwfn,iCount+1
    endif
    
            xout    aGatedMixL + aMixL, aGatedMixR + aMixR
endop


instr    1
    aInL inch 1
    aInR inch 2
    ;aInL        vco2    0.2,100,4,0.5
    ;aInR        =    aInL
    
    kFeedback    chnget    "Feedback"
    kNIter        chnget    "NIter"
    kNIter        init    1
    kDelay        chnget    "Delay"
    kSmooth        chnget    "Smooth"
    kMode        chnget    "Mode"
    kIntervalMode    chnget    "IntervalMode"
    
    if changed(kIntervalMode)==1 then                ; semitones mode
     if kIntervalMode==1 then
         chnset    "visible(0)","RatioPlant_ident"
         chnset    "visible(1)","SemitonesPlant_ident"
     else                                ; ratio mode
         chnset    "visible(1)","RatioPlant_ident"
         chnset    "visible(0)","SemitonesPlant_ident"
     endif
    endif
    
    if kIntervalMode==1 then
        kSemitones    chnget    "Semitones"
        kSnap        chnget    "Snap"
        if changed(kSnap)==1 then
         ;if frac(kSemitones)!=0 then
                  chnset    round(kSemitones),"Semitones"
         ;endif
        endif
         kRatio    =    semitone(kSemitones)    
    else
        kNumerator    chnget    "Numerator"
        kDenominator    chnget    "Denominator"
        kRatio        =    kNumerator/kDenominator
        kSemitones    =    log2(kRatio)*12    
    endif
                
    if changed(kMode)==1 then
     if kMode==1 then
      chnset    "visible(1)","Feedback_ident"
      chnset    "visible(1)","FBLabel_ident"
      chnset    "visible(1)","FBMethod_ident"
      chnset    "visible(0)","NIter_ident"
     elseif kMode==2 then
      chnset    "visible(0)","Feedback_ident"
      chnset    "visible(0)","FBLabel_ident"
      chnset    "visible(0)","FBMethod_ident"
      chnset    "visible(1)","NIter_ident"
     else
      chnset    "visible(0)","Feedback_ident"
      chnset    "visible(0)","FBLabel_ident"
      chnset    "visible(0)","FBMethod_ident"
      chnset    "visible(1)","NIter_ident"
     endif
    endif
    
    
    iMaxDelay    =    4
    kWindow        chnget    "Window"
    kWindow        init    1
    if changed(kWindow)==1 then
     reinit UPDATE
    endif
    UPDATE:
    iWfn    =    giHanning + i(kWindow) - 1

    if kMode==1 then
     kFBMethod    chnget    "FBMethod"
     kFBMethod    init    1
     if kFBMethod==1 then
      aPS_L,aPS_R    pitchshifter    aInL,aInR,kRatio,kFeedback,kDelay,kSmooth,iMaxDelay,iWfn
     elseif kFBMethod==2 then
      aPS_L,aPS_R    pitchshifter2    aInL,aInR,kRatio,kFeedback,kDelay,kSmooth,iMaxDelay,iWfn    
     endif
    elseif kMode==2 then
     if changed(kNIter)==1 then
      reinit UPDATE3
     endif
     UPDATE3:
     aPS_L,aPS_R    pitchshifter3    aInL,aInR,kRatio,i(kNIter),kDelay,kSmooth,iMaxDelay,iWfn    
    elseif kMode==3 then        ; HARMONIC ITERATIVE
     if changed(kNIter)==1 then
      reinit UPDATE4
     endif
     ;aFBL,aFBR    init    0
     UPDATE4:
     ;aPS_L,aPS_R    pitchshifter4    aInL+aFBL,aInR+aFBL,semitone(kSemitones-12),i(kNIter),kDelay,kSmooth,iMaxDelay,iWfn    
     aPS_L,aPS_R    pitchshifter4    aInL,aInR,semitone(kSemitones-12),i(kNIter),kDelay,kSmooth,iMaxDelay,iWfn    
     ;aFBL    =    aPS_L*kFeedback
     ;aFBR    =    aPS_R*kFeedback
    endif

    rireturn
    kMix        chnget    "Mix"
    aMixL        ntrpol    aInL,aPS_L,kMix
    aMixR        ntrpol    aInR,aPS_R,kMix
    kLevel        chnget    "Level"
            outch 1, aMixL*kLevel
            outch 2, aMixR*kLevel
endin

</CsInstruments>

<CsScore>
i 1 0 [60*60*24*7]
</CsScore>

</CsoundSynthesizer>
