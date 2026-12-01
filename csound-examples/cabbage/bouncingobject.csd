<CsoundSynthesizer>

<CsOptions>   
-dm0 -n -+rtmidi=NULL -M0
</CsOptions>

<CsInstruments>
; Bouncing Object — Cabbage examples (Iain McCurdy): Instruments/Miscellaneous/BouncingObject.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; ; apeCsound: CHECK: filebutton (file choice not supported); CHECK: gentable (display only); groupbox/plant -> groups
; 
; /* Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; BouncingObject.csd
; ; Written by Iain McCurdy, 2014
; 
; ; MIDI note translates to overall transposition of the gesture
; ; MIDI velocity translates to a scaling of the gesture duration (lower velocities translate to shorter gesture durations)
; ; Using an input other than 'sample' will probably demand giving 'Element Amplitude Envelope' a percussive-type envelope.
; 
; ; Time Gap - trajectory of gap between subsequent sample iterations across the gesture (bounces)
; 
; ; Transpose - trajectory of transposition of sample iterations across the gesture (in semitones)
; 
; ; Filter - trajectory of filter cutoff frequencies across the gesture (in octave pitch format)
; 
; ; Gesture Amplitude Envelope - amplitude envelope applied across the entire gesture
; 
; ; Element Amplitude Envelope - amplitude envelope applied to each sample iteration (bounce)
; Adapted for cdp-web (GUI controls → chn_k parameters; MIDI keyboard → ;@note phrase). The original GUI section is not included.

; sr set by host
ksmps         =     32    ;NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls         =     2    ;NUMBER OF CHANNELS (1=MONO)
0dbfs        =    1    ;MAXIMUM AMPLITUDE

massign    0,2

giTabSize    =    4096

gitimes        ftgen    1,0,giTabSize,-16, 1,giTabSize,0,0
gitrans        ftgen    2,0,giTabSize,-16, 0,giTabSize,0,0
gifilter    ftgen    3,0,giTabSize,-16,14,giTabSize,0,4
giamp        ftgen    4,0,giTabSize,-16, 1,giTabSize,0,0.5
giElementAmp    ftgen    5,0,giTabSize,-16, 1,giTabSize,0,0.5

gisine        ftgen    6,0,4096,10,1

gichans        init    0
giReady        init    0
gSfilepath    init    ""


; ---- parameters (were GUI controls): automatable in the node ----
; @group Input
chn_k "GestureTrigger", 1, 1, 0, 0, 1   ; Trigger
chn_k "dur", 1, 2, 4, 0.1, 20   ; Duration
chn_k "input", 1, 1, 2, 1, 6   ; 1 Sample · 2 Sine · 3 Saw · 4 Square · 5 Tri · 6 Noise
chn_k "FiltType", 1, 1, 1, 1, 5   ; 1 Lowpass · 2 Bandpass · 3 Reson · 4 Highpass · 5 Moogladder
chn_k "bandwidth", 1, 2, 0.1, 0.05, 2   ; Bandwidth
; @group Time Gap
chn_k "TimeS", 1, 2, 0.5, 0.01, 1   ; Start
chn_k "TimeE", 1, 2, 0.05, 0.01, 1   ; End
chn_k "TimeC", 1, 2, -0.4, -40, 40   ; Curve
; @group Transpose
chn_k "TransS", 1, 2, 0, -48, 48   ; Start
chn_k "TransE", 1, 2, 0, -48, 48   ; End
chn_k "TransC", 1, 2, 0, -40, 40   ; Curve
; @group Filter
chn_k "FilterS", 1, 2, 14, 4, 14   ; Start
chn_k "FilterE", 1, 2, 5, 4, 14   ; End
chn_k "FilterC", 1, 2, -2, -40, 40   ; Curve
; @group Gesture Amplitude Envelope
chn_k "AmpS", 1, 2, 1, 0, 1   ; Start
chn_k "AmpE", 1, 2, 0.5, 0, 1   ; End
chn_k "AmpC", 1, 2, 0, -40, 40   ; Curve
; @group Element Amplitude Envelope
chn_k "ElementAmpS", 1, 2, 1, 0, 1   ; Start
chn_k "ElementAmpE", 1, 2, 1, 0, 1   ; End
chn_k "ElementAmpC", 1, 2, 0, -40, 40   ; Curve

; Played from a MIDI keyboard in the original. These notes are played
; into it instead — edit them freely: ;@note start dur key velocity
;@note  0.10  0.35  60 96
;@note  0.50  0.35  64 100
;@note  0.90  0.35  67 104
;@note  1.30  0.35  72 110
;@note  1.80  1.40  60 90
;@note  1.80  1.40  67 90
;@note  1.80  1.40  76 90

instr    1
 gkGestureTrigger    chnget    "GestureTrigger"
 gkdur        chnget    "dur"
 gkinput    chnget    "input"
 gkFiltType    chnget    "FiltType"
 gkFiltType    init    1
 gkbandwidth    chnget    "bandwidth"

 gkTimeS    chnget    "TimeS"
 gkTimeC    chnget    "TimeC"
 gkTimeE    chnget    "TimeE"

 gkTransS    chnget    "TransS"
 gkTransC    chnget    "TransC"
 gkTransE    chnget    "TransE"
 
 gkFilterS    chnget    "FilterS"
 gkFilterC    chnget    "FilterC"
 gkFilterE    chnget    "FilterE"

 gkAmpS    chnget    "AmpS"
 gkAmpC    chnget    "AmpC"
 gkAmpE    chnget    "AmpE"

 gkElementAmpS    chnget    "ElementAmpS"
 gkElementAmpC    chnget    "ElementAmpC"
 gkElementAmpE    chnget    "ElementAmpE"

 gSfilepath    chnget    "filename"
 kNewFileTrg    changed    gSfilepath        ; if a new file is loaded generate a trigger
 if kNewFileTrg==1 then                ; if a new file has been loaded...
  event    "i",99,0,0                ; call instrument to update sample storage function table 
 endif  
 
 ktrig    changed    gkTimeS,gkTimeE,gkTimeC
 if ktrig==1 then
  reinit    UPDATE
  UPDATE:
  gitimes    ftgen    1,0,giTabSize,-16,i(gkTimeS),giTabSize,i(gkTimeC),i(gkTimeE)
  rireturn
         chnset    "tableNumber(1)", "table1"
 endif

 ktrig    changed    gkTransS,gkTransE,gkTransC
 if ktrig==1 then
  reinit    UPDATE2
  UPDATE2:
  gitrans    ftgen    2,0,giTabSize,-16,i(gkTransS),giTabSize,i(gkTransC),i(gkTransE)
  rireturn
         chnset    "tableNumber(2)", "table2"
 endif

 ktrig    changed    gkFilterS,gkFilterE,gkFilterC
 if ktrig==1 then
  reinit    UPDATE3
  UPDATE3:
  gifilter    ftgen    3,0,giTabSize,-16,i(gkFilterS),giTabSize,i(gkFilterC),i(gkFilterE)
  rireturn
         chnset    "tableNumber(3)", "table3"
 endif

 ktrig    changed    gkAmpS,gkAmpE,gkAmpC
 if ktrig==1 then
  reinit    UPDATE4
  UPDATE4:
  giamp        ftgen    4,0,giTabSize,-16,i(gkAmpS),giTabSize,i(gkAmpC),i(gkAmpE)
  rireturn
         chnset    "tableNumber(4)", "table4"
 endif

 ktrig    changed    gkElementAmpS,gkElementAmpE,gkElementAmpC
 if ktrig==1 then
  reinit    UPDATE5
  UPDATE5:
  giElementAmp    ftgen    5,0,giTabSize,-16,i(gkElementAmpS),4096,i(gkElementAmpC),i(gkElementAmpE)
  rireturn
         chnset    "tableNumber(5)", "table5"
 endif

 if trigger:k(gkGestureTrigger,0.6,0)==1 then
  event    "i",3,0,gkdur,60
 endif
endin

instr    2
 inum        notnum
 ivel        veloc    0,1
 event_i    "i",3,0,i(gkdur)*ivel,inum
endin

instr    3    ; TRIGGERS GESTURE
 iInSkip    =    (i(gkdur)-p3)/i(gkdur)
 iOffset    =    p4-60
 itrans        tablei    0,gitrans,1
 ifilter    tablei    0,gifilter,1
 iamp        tablei    0,giamp,1
 itime        tablei    1,gitimes
 kphase        line        0,p3,1
 ktime        table        kphase+iInSkip,gitimes,1
 ktrans        table        kphase+iInSkip,gitrans,1
 kfilter    table        kphase,gifilter,1
 kamp        table        kphase+iInSkip,giamp,1

 ktrig        metro        1/ktime
     schedkwhen    ktrig, 0, 0, 4, 0, 0.01, ktrans+iOffset, kfilter, kamp
 
endin



instr    4    ; INDIVIDUAL IMPULSE SOUNDS
 if giReady==1||i(gkinput)!=1 then                        ; i.e. if a file has been loaded
  if i(gkinput)==1 then
   ifn        =        101
   iNChans    =        ftchnls(ifn)
   imlt        =        semitone(p4)
   p3        =        ftlen(ifn)/(sr*imlt)
  else
   p3        =        0.1
  endif
  icf        =        cpsoct(p5)
  aline        line        0,p3,1
  aenv        tablei        aline,giElementAmp,1
  ilevel    =        p6
  ;iFiltType    =        i(gkFiltType)  
  if iNChans==1||i(gkinput)!=1 then
   if i(gkinput)==1 then
    ;asig        loscil3        ilevel,imlt,ifn,1   ; commented while loscil transposition is broken
    asig        poscil        ilevel,imlt/p3,ifn
   elseif i(gkinput)==2 then
    aenv2    linseg    0,0.005,1,p3-0.005,0
    asig    poscil    aenv2*ilevel*0.2,cpsmidinn(p4+60),gisine
   elseif i(gkinput)==3 then
    kenv2    linseg    0,0.005,1,p3-0.005,0
    asig    vco2    kenv2*ilevel*0.2,cpsmidinn(p4+60),0
   elseif i(gkinput)==4 then
    kenv2    linseg    0,0.005,1,p3-0.005,0
    asig    vco2    kenv2*ilevel*0.2,cpsmidinn(p4+60),2,0.5
   elseif i(gkinput)==5 then
    kenv2    linseg    0,0.005,1,p3-0.005,0
    asig    vco2    kenv2*ilevel*0.2,cpsmidinn(p4+60),4,0.5
   elseif i(gkinput)==6 then
    kenv    linseg    0,0.005,1,p3-0.005,0
    asig    pinkish    kenv2*ilevel
   endif
   ;asig        poscil3        ilevel,imlt,ifn
   if i(gkFiltType)==1 then
    asig        butlp        asig,icf
   elseif i(gkFiltType)==2 then
    asig        butbp        asig,icf,icf*i(gkbandwidth)
   elseif i(gkFiltType)==3 then
    asig        reson        asig,icf,icf*i(gkbandwidth),1
   elseif i(gkFiltType)==4 then
    asig        buthp        asig,icf
   elseif i(gkFiltType)==5 then
    asig        moogladder    asig,icf,i(gkbandwidth)*0.49
   endif
   asig        =        asig * aenv
           outch 1, asig, 2, asig
  elseif iNChans==2 then
   aL,aR        loscil3        ilevel,imlt,ifn,1
   if i(gkFiltType)==1 then
    aL        butlp        aL,icf
    aR        butlp        aR,icf
   elseif i(gkFiltType)==2 then
    aL        butbp        aL,icf,icf*i(gkbandwidth)
    aR        butbp        aR,icf,icf*i(gkbandwidth)
   elseif i(gkFiltType)==3 then
    aL        reson        aL,icf,icf*i(gkbandwidth),1
    aR        reson        aR,icf,icf*i(gkbandwidth),1
   elseif i(gkFiltType)==4 then
    aL        buthp        aL,icf
    aR        buthp        aR,icf
   elseif i(gkFiltType)==5 then
    aL        moogladder    aL,icf,i(gkbandwidth)*0.49
    aR        moogladder    aR,icf,i(gkbandwidth)*0.49
   endif
   aL        =        aL * aenv
   aR        =        aR * aenv
           outch 1, aL, 2, aR
  endif
 endif
endin


instr    99    ; load sound file
 gitable    ftgen    101,0,0,1,gSfilepath,0,0,0        ; load sound file into a GEN 01 function table 
 gichans    filenchnls    gSfilepath            ; derive the number of channels (mono=1,stereo=2) in the sound file
 giReady     =    1                    ; if no string has yet been loaded giReady will be zero
endin



</CsInstruments>

<CsScore>
i 1 0 3600
</CsScore>

</CsoundSynthesizer>
