<CsoundSynthesizer>

<CsOptions>
-dm0 -n -+rtmidi=NULL -M0
</CsOptions>

<CsInstruments>
; Harp Filter — Cabbage examples (Iain McCurdy): Effects/Filters/HarpFilter.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; HarpFilter.csd
; 
; ; Creates a stack of waveguides simulating a resonating bank of strings
; ; ** WARNING **     THIS EFFECT CAN APPLY VAST AMOUNTS OF RESONATING FEEDBACK THEREFORE LARGE AMOUNTS OF GAIN ARE POSSIBLE.
; ;                    TAKE PARTICULAR CARE WHEN USING A LIVE AUDIO INPUT.
; ;                    IF IN DOUBT, REDUCE THE FEEDBACK VALUE.
; 
; ; Tunings of strings are not controlled individually but are instead defined using several global controls.
; 
; ; Frequency        -    Base frequency of the stack of waveguide filters
; ; Cutoff        -    Cutoff frequency of a 1st order lowpass filter within the feedback loop of each waveguide unit
; ; Spacing        -    The spacing method used between adjacent waveguide filters: Geometric or Arithmetic
; ; Interval        -    Interval factor between adjacent filters.
; ;                 If 'Spacing' is geometric then Interval is applied geometrically, each time multiplying it to the previous frequency to derive the next.
; ;                 In this mode the value Interval actually defines an interval in semitones so an interval of 12 will produce a ratio of 2
; ;                 e.g. if base frequency is 200 and interval is 12, the sequence is 200,400,800,1600
; ;                 If 'Spacing' is 'Arithmetic' then this is applied arithmetically each time adding base_frequency to the frequency of the previous filter to derive the frequency of the next.
; ;                 e.g. if base frequency is 200, interval is 1, the sequence is 200,400,600,800 etc... i.e. harmonic
; ; Number        -    The number of waveguides to be created
; ; Lowest        -    The Lowest filter in the sequence. i.e. shift the stacks up in steps as this is increased.
; ; Reflect        -    If activated, additional waveguide filters are created at frequencies reflected beneath the base frequency according to the geometric or arithmetric rules. Activating 'Reflect' will double the number of filters used.
; ; Strength        -    number of series iterations of the filters (single/double/triple). Increasing numbers of iterations sharpens the filtering effect and increases the resonance.
; ; Filter Type    -    choose between wguide1 and streson. streson will provide better tuning but wguide1 will provide smoother results when modulating its cutoff frequency.
; ; Width            -    offsets the frequencies of the left and right channels to imbue added stereo width
; ; Random        -    range of random offsets added to waveguide frequencies
; ; Lowcut        -    Inserts a 24dB/oct highpass filter after each waveguide, the cutoff of which corresponds to the cutoff of that filter.
; ; Port.            -    Portamento time applied to changes made to frequency for each waveguide (and by extension also changes made to 'Interval'). Large portamento times are possible thereby permitting slow morphs.
; ; Feedback        -    feedback ratio of each waveguide unit.
; ;                 negative feedback will shift the fundemental down one octave and only odd harmonics will be preset
; ; Attack        -    Attack time of each new note played
; ; Decay            -    Decay time of the input sound once a note is released
; ; Release        -    Release time of the outputs of the waveguides after a note is released
; ; Level            -    Output amplitude control
; Adapted for cdp-web (GUI controls → chn_k parameters; MIDI keyboard → ;@note phrase). The original GUI section is not included.

; sr is set by host
ksmps         =     32    ;NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls         =     2    ;NUMBER OF CHANNELS (2=STEREO)
0dbfs        =    1
        seed    0
        massign    0,2

giTriDist    ftgen    0,0,1024,21,3,1

gkFilterType    init    1

;A RECURSIVE UDO IS USED TO CREATE THE STACK OF WGUIDE1S
; ---- parameters (were GUI controls): automatable in the node ----
chn_k "input", 1, 1, 1, 1, 3   ; 1 Freq. · 2 Note Number · 3 Keyboard
chn_k "InSigMode", 1, 1, 1, 1, 4   ; 1 Live · 2 Dust · 3 P.Noise · 4 W.Noise
chn_k "freq", 1, 2, 150, 1, 5000   ; freq
chn_k "NoteNumber", 1, 2, 50, 10, 110   ; NoteNumber
chn_k "type", 1, 1, 2, 1, 2   ; 1 Geometric · 2 Arithmetic
chn_k "dual", 1, 1, 0, 0, 1   ; Reflect
chn_k "Iterations", 1, 1, 1, 1, 4   ; 1 Single · 2 Double · 3 Triple · 4 Quadruple
chn_k "FilterType", 1, 1, 1, 1, 2   ; 1 wguide1 · 2 streson
chn_k "interval", 1, 2, 0.25, -12, 12   ; Interval
chn_k "max", 1, 1, 11, 1, 100   ; Number
chn_k "min", 1, 1, 1, 1, 100   ; Lowest
chn_k "StWidth", 1, 2, 0, -0.5, 0.5   ; Width
; @group More
chn_k "RndFactor", 1, 2, 0, 0, 5   ; Random
chn_k "Tune", 1, 1, 0, -100, 100   ; Tune
chn_k "LowCut", 1, 1, 0, 0, 1   ; Low Cut
chn_k "Portamento", 1, 2, 0.1, 0.1, 99   ; Port.
chn_k "feedback", 1, 2, 0.99, -0.99999, 0.99999   ; Feedback
chn_k "Att", 1, 2, 0.05, 0.05, 10   ; Attack
chn_k "Dec", 1, 2, 0.05, 0.05, 2   ; Decay
chn_k "Rel", 1, 2, 15, 0.05, 20   ; Release
chn_k "Mix", 1, 2, 1, 0, 1   ; Mix
chn_k "amp", 1, 2, 0.1, 0, 2   ; Level
; @group LPF Cutoff
chn_k "CutoffMode", 1, 1, 1, 1, 2   ; 1 Fixed · 2 Ratio
chn_k "cutoff", 1, 1, 8000, 20, 22000   ; Hertz
chn_k "CutoffRatio", 1, 1, 21, 1, 60   ; Ratio

; Played from a MIDI keyboard in the original. These notes are played
; into it instead — edit them freely: ;@note start dur key velocity
;@note  0.10  0.35  60 96
;@note  0.50  0.35  64 100
;@note  0.90  0.35  67 104
;@note  1.30  0.35  72 110
;@note  1.80  1.40  60 90
;@note  1.80  1.40  67 90
;@note  1.80  1.40  76 90

opcode    filterstack, a, akkkkkkkkii                    ;OPCODE DEFINITION
ain,kfreq,kRndFactor,kcutoff,kLowCut,kfeedback,kint,kPortTime,ktype,icount,imax    xin        ;INPUT ARG NAMES
    amix    =    0
    iRnd    trirand    1
    kRnd    =    iRnd * kRndFactor
    if ktype==0 then                        ;IF GEOMETRIC MODE HAS BEEN CHOSEN...
     kfreq2    =    kfreq*semitone(kint*(icount-1) + kRnd)            ;DEFINE FREQUENCY FOR THIS WGUIDE1 ACCORDING TO THE BASE FREQUENCY, INTERVAL AND THE COUNTER (LOCATION IN SERIES)
    else                                ;OTHERWISE MUST BE ARITHMETIC MODE
     kfreq2    =    (kfreq+(kfreq*(icount-1)*kint)) * semitone(kRnd)            ;DEFINE FREQUENCY FOR THIS WGUIDE1 ACCORDING TO THE BASE FREQUENCY, INTERVAL AND THE COUNTER (LOCATION IN SERIES)
    endif                                ;END OF CONDITIONAL
    if abs(kfreq2)>sr/3||abs(kfreq2)<20 then            ;IF FREQUENCY IS OUTSIDE OF A SENSIBLE RANGE JUMP THE CREATION OF THE WGUIDE1 ALTOGETHER
     asig    =    0
    else
     kramp    linseg    0,0.001,1
     kfreq2    portk    kfreq2,kPortTime*kramp
     if gkFilterType==1 then
      asig    wguide1 ain, kfreq2, kcutoff, kfeedback            ;CREATE THE WGUIDE1 SIGNAL
     else
      asig    streson    ain, kfreq2, kfeedback
;      asig    butlp    asig,a(kcutoff)
      asig    clfilt    asig,kcutoff,0,2
     endif
     if kLowCut==1 then
      asig    buthp    asig,kfreq2
      asig    buthp    asig,kfreq2      
     endif
    endif
    if icount<imax then                        ;IF THERE ARE STILL MORE WGUIDES TO CREATE IN THE STACK...
      amix        filterstack    ain,kfreq,kRndFactor,kcutoff,kLowCut,kfeedback,kint,kPortTime,ktype,icount+1,imax    ;CALL THE UDO AGAIN
    endif                                ;END OF CONDITIONAL
    skip:                                ;LABEL - SKIP TO HERE IF THE FREQUENCY WAS OUT OF RANGE
            xout        asig + amix            ;SEND MIX OF ALL AUDIO BACK TO CALLER INSTRUMENT
endop                                    ;END OF UDO


instr    1
    gkInSigMode        chnget    "InSigMode"                ; input audio signal
    gkinput        chnget        "input"                    ; frequency input method (slider/keyboard)
    gkinput        init        1
    if gkInSigMode==1 then
     gasigL inch 1
     gasigR inch 2
    elseif gkInSigMode==2 then                        ; &&gkinput!=1(temporaraily shelved) ; don't generate dust if 'keyboard' input is selected. It will be generated in instr 2.
     gasigL    dust2    0.5,10*randomh:k(0.5,2,4)
     gasigR    dust2    0.5,10*randomh:k(0.5,2,4)
     gasigL    tone    gasigL,cpsoct(randomh:k(4,14,50))
     gasigR    tone    gasigR,cpsoct(randomh:k(4,14,50))
    elseif gkInSigMode==3 then
     gasigL        =    pinker()*0.2
     gasigR        =    pinker()*0.2
    else
     gasigL    noise    0.2,0
     gasigR    noise    0.2,0
    endif
    
    kporttime    linseg        0,0.001,0.03
    
    gkfreq        chnget        "freq"
    gkNoteNumber        chnget        "NoteNumber"
    ;gkfreq        portk        gkfreq,kporttime
    gkCutoffMode    chnget        "CutoffMode"
    gkcutoff    chnget        "cutoff"
    gkcutoff    portk        gkcutoff,kporttime
    gkCutoffRatio    chnget        "CutoffRatio"
    gkfeedback    chnget        "feedback"
    gkfeedback    portk        gkfeedback,kporttime
    gkinterval    chnget        "interval"
    ;gkinterval    portk        gkinterval,kporttime
    gkmax        chnget        "max"
    gkmin        chnget        "min"
    ktype        chnget        "type"
    ktype        init        2
    gktype        =        ktype - 1    ; COMBOBOX TO 0-1
    gkAtt        chnget        "Att"
    gkDec        chnget        "Dec"
    gkRel        chnget        "Rel"
    gkMix        chnget        "Mix"
    gkamp        chnget        "amp"
    gkPortamento    chnget        "Portamento"
    gkdual        chnget        "dual"
    gkLowCut    chnget        "LowCut"
    gkStWidth    chnget        "StWidth"
    gkRndFactor    chnget        "RndFactor"
    gkTune        chnget        "Tune"
    gkTune        *=        0.01                ; CONVERT FROM CENTS TO SEMITONES
    gkLDiff        =        semitone(-gkStWidth+gkTune)
    gkRDiff        =        semitone(gkStWidth+gkTune)    
    gkIterations    chnget    "Iterations"
    gkFilterType    chnget    "FilterType"
    if changed(gkCutoffMode)==1 then
     if gkCutoffMode==1 then
      chnset    "visible(1)","cutoff_ident"
      chnset    "visible(0)","CutoffRatio_ident"
     else
      chnset    "visible(0)","cutoff_ident"
      chnset    "visible(1)","CutoffRatio_ident"
     endif   
    endif

    if changed(gkinput)==1 then
     if gkinput==1 then                    ; frequency
      chnset    "visible(1)","freqID0"
      chnset    "visible(1)","freqID1"
      chnset    "visible(1)","freqID2"
      chnset    "visible(0)","NNID0"
      chnset    "visible(0)","NNID1"
      chnset    "visible(0)","NNID2"
     elseif gkinput==2 then                ; note number
      chnset    "visible(0)","freqID0"
      chnset    "visible(0)","freqID1"
      chnset    "visible(0)","freqID2"
      chnset    "visible(1)","NNID0"
      chnset    "visible(1)","NNID1"
      chnset    "visible(1)","NNID2"
     else                                ; keyboard
      chnset    "visible(0)","freqID0"
      chnset    "visible(0)","freqID1"
      chnset    "visible(0)","freqID2"
      chnset    "visible(0)","NNID0"
      chnset    "visible(0)","NNID1"
      chnset    "visible(0)","NNID2"     
     endif   
    endif
    
    event_i    "i",2,0.001,-1                ; start instr 2 at startup

    if changed(gkinput)==1 then            ; 
     if gkinput<3 then
      event    "i",2,0,-1
     endif
    endif
endin
        
instr    2
    /* MIDI AND GUI INTEROPERABILITY */
    iMIDIflag    =    0            ; IF MIDI ACTIVATED = 1, NON-MIDI = 0
    mididefault    1, iMIDIflag            ; IF NOTE IS MIDI ACTIVATED REPLACE iMIDIflag WITH '1'

    if iMIDIflag==1 then                ; IF THIS IS A MIDI ACTIVATED NOTE...
     inum    notnum
     ivel    veloc    0,1
     p1    =    p1 + (rnd(1000)*0.0001)
     if gkinput<3 then
      turnoff
     endif
     icps    cpsmidi                    ; READ MIDI PITCH VALUES - THIS VALUE CAN BE MAPPED TO GRAIN DENSITY AND/OR PITCH DEPENDING ON THE SETTING OF THE MIDI MAPPING SWITCHES
     kfreq    init        icps
    else
     if gkinput==1 then                        ; frequency input
      kfreq    =        gkfreq
     elseif gkinput==2 then                    ; note number input
      kfreq    =        cpsmidinn(gkNoteNumber)
     endif
    endif                        ; END OF THIS CONDITIONAL BRANCH

    if trigger:k(gkinput,2.5,0)==1&&iMIDIflag==0 then        ; turnoff non-midi notes if keyboard mode is selected
     turnoff
    endif
    
    kRelease    release
    
    /* INPUT SIGNAL ENVELOPE */
    aenv        linsegr    0,i(gkAtt),1,i(gkDec),0
    
    
    ; generating asig within MIDI instrument seems unreliable so is shelved in the meantime...
    /*
    ;print    i(gkInSigMode)
    if i(gkInSigMode)==2&&iMIDIflag==1 then                ; ensure a unique dust distribution if keyboard mode is selected
     ;asigL    dust2    0.5,10*randomh:k(0.5,2,4)            ; dust2 seems unreliable at the moment, use gausstrig instead...
     ;asigR    dust2    0.5,10*randomh:k(0.5,2,4)
     asigL    gausstrig 0.5, 15, 5
     asigR    gausstrig 0.5, 15, 5
     asigL    tone    asigL,cpsoct(randomh:k(4,14,50))
     asigR    tone    asigR,cpsoct(randomh:k(4,14,50))
     asigL    =        asigL*aenv
     asigR    =        asigR*aenv
    else
     asigL    =        gasigL * aenv
     asigR    =        gasigR * aenv
    endif
    */
    
    asigL    =        gasigL * aenv
    asigR    =        gasigR * aenv
    
    
    /* DERIVE LOWPASS FILETR CUTOFF DEPENDING UPON MODE SELECTION */
    if gkCutoffMode==2 then
     kcutoff    limit    gkCutoffRatio*kfreq,20,sr/2
    else
     kcutoff    =    gkcutoff
    endif    

    /*PORTAMENTO TIME FUNCTION*/
    kPortTime    linseg    0,0.001,1
    kPortTime    *=    gkPortamento

    kchange        changed        gkmax,gkmin,gkIterations,gkdual,gkFilterType,gkLowCut        ;reiniting can also smooths interruptions and prevent very loud clicks
    if kchange==1 then                    ;IF NUMBER OF WGUIDE1S NEEDED OR THE START POINT IN THE SERIES HAS CHANGED...
      reinit    update                    ;REINITIALISE THE STACK CREATION
    endif            
    update:                            ;REINIT FROM HERE
    ;CALL THE UDO. (ONCE FOR EACH CHANNEL.)
    aresL        filterstack    asigL, kfreq*gkLDiff, gkRndFactor, kcutoff, gkLowCut, gkfeedback, gkinterval, kPortTime, gktype, i(gkmin), i(gkmax)+i(gkmin)-1
    aresR        filterstack    asigR, kfreq*gkRDiff, gkRndFactor, kcutoff, gkLowCut, gkfeedback, gkinterval, kPortTime, gktype, i(gkmin), i(gkmax)+i(gkmin)-1
    if i(gkIterations)>1 then
     aresL        filterstack    aresL*0.03, kfreq*gkLDiff, gkRndFactor, kcutoff, gkLowCut, gkfeedback, gkinterval, kPortTime, gktype, i(gkmin), i(gkmax)+i(gkmin)-1
     aresR        filterstack    aresR*0.03, kfreq*gkRDiff, gkRndFactor, kcutoff, gkLowCut, gkfeedback, gkinterval, kPortTime, gktype, i(gkmin), i(gkmax)+i(gkmin)-1
    endif
    if i(gkIterations)>2 then
     aresL        filterstack    aresL*0.03, kfreq*gkLDiff, gkRndFactor, kcutoff, gkLowCut, gkfeedback, gkinterval, kPortTime, gktype, i(gkmin), i(gkmax)+i(gkmin)-1
     aresR        filterstack    aresR*0.03, kfreq*gkRDiff, gkRndFactor, kcutoff, gkLowCut, gkfeedback, gkinterval, kPortTime, gktype, i(gkmin), i(gkmax)+i(gkmin)-1
    endif
    if i(gkIterations)>3 then
     aresL        filterstack    aresL*0.03, kfreq*gkLDiff, gkRndFactor, kcutoff, gkLowCut, gkfeedback, gkinterval, kPortTime, gktype, i(gkmin), i(gkmax)+i(gkmin)-1
     aresR        filterstack    aresR*0.03, kfreq*gkRDiff, gkRndFactor, kcutoff, gkLowCut, gkfeedback, gkinterval, kPortTime, gktype, i(gkmin), i(gkmax)+i(gkmin)-1
    endif

    if i(gkdual)==1 then    ;DUAL DIRECTION WGUIDE1S SELECTED (NOTE NEGATIVE 'kinterval'
     if i(gkmin)==1 then    ;DON'T DOUBLE UP FUNDEMENTAL IF 'Lowest' IS '1'
      imin    =    i(gkmin)+1
      imax    =    i(gkmax)+i(gkmin)-2
     else
      imin    =    i(gkmin)
      imax    =    i(gkmax)+i(gkmin)-1
     endif
     if gkmin==1&&gkmax==1 kgoto skip    ;IF 'Num.wguides' AND 'Lowest' ARE BOTH '1', DON'T CREATE ANY REFLECTED WGUIDE1S AT ALL     
     aresL2    filterstack    asigL, kfreq*gkLDiff, gkRndFactor, kcutoff, gkLowCut, gkfeedback, -gkinterval, kPortTime, gktype, imin, imax
     aresR2    filterstack    asigR, kfreq*gkRDiff, gkRndFactor, kcutoff, gkLowCut, gkfeedback, -gkinterval, kPortTime, gktype, imin, imax
     if i(gkIterations)>1 then
      aresL2    filterstack    aresL2*0.03, kfreq*gkLDiff, gkRndFactor, kcutoff, gkLowCut, gkfeedback, -gkinterval, kPortTime, gktype, imin, imax
      aresR2    filterstack    aresR2*0.03, kfreq*gkRDiff, gkRndFactor, kcutoff, gkLowCut, gkfeedback, -gkinterval, kPortTime, gktype, imin, imax
     endif
     if i(gkIterations)>2 then
      aresL2    filterstack    aresL2*0.03, kfreq*gkLDiff, gkRndFactor, kcutoff, gkLowCut, gkfeedback, -gkinterval, kPortTime, gktype, imin, imax
      aresR2    filterstack    aresR2*0.03, kfreq*gkRDiff, gkRndFactor, kcutoff, gkLowCut, gkfeedback, -gkinterval, kPortTime, gktype, imin, imax
     endif
     if i(gkIterations)>3 then
      aresL2    filterstack    aresL2*0.03, kfreq*gkLDiff, gkRndFactor, kcutoff, gkLowCut, gkfeedback, -gkinterval, kPortTime, gktype, imin, imax
      aresR2    filterstack    aresR2*0.03, kfreq*gkRDiff, gkRndFactor, kcutoff, gkLowCut, gkfeedback, -gkinterval, kPortTime, gktype, imin, imax
     endif
     aresL    +=                aresL2
     aresR    +=                aresR2
     skip:
    endif
    aresL    dcblock2    aresL
    aresR    dcblock2    aresR
    rireturn                        ;RETURN FROM REINIT
    

    /* EXTEND RELEASE */
    kenv        linsegr    1,i(gkRel),0
    aresL        =    aresL * kenv
    aresR        =    aresR * kenv
    ktime        timeinsts
    krms        rms    aresL,3
    if krms<0.00001&&ktime>0.2&&iMIDIflag==1 then
     turnoff2    p1,4,0
    endif

    /* WET_DRY MIX */
    aOutL    ntrpol    asigL, aresL, gkMix
    aOutR    ntrpol    asigR, aresR, gkMix
    
            outch 1, aOutL*gkamp
            outch 2, aOutR*gkamp ;SEND wguide OUTPUT TO THE AUDIO OUTPUTS AND SCALE USING THE FLTK SLIDER VARIABLE gkamp
endin

</CsInstruments>

<CsScore>
i 1 0 [3600*24*7]
</CsScore>

</CsoundSynthesizer>
