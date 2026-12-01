<CsoundSynthesizer>

<CsOptions>
-dm0 -n -+rtmidi=NULL -M0
</CsOptions>

<CsInstruments>
; Resonator — Cabbage examples (Iain McCurdy): Effects/Filters/Resonator.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; Resonator.csd
; ; Written by Iain McCurdy, 2012,2021.
; 
; ; Based on the resony opcode
; 
; ; resony is an implementation of a stack of second-order bandpass filters whose centre frequencies are arithmetically
; ; related.
; ; The 'bandwidth' and 'scaling mode' parameters are as they are in the reson opcode.
; 
; ; CONTROLS
; ; --------
; ; 'Base Freq.' (base frequency) defines the centre frequency of the first filter.
; 
; ; 'Sep' (separation) normally defines the separation between the lowest and highest filter in the stack in octaves.
; ; How this relates to what the actual frequencies of filters will be depends upon which separation mode has been selected.
; ; This is explained below. Note that in this example the operation of 'ksep' has been modified slightly to allow the
; ; opcode to be better controlled from the GUI. These modifications are clarified below. Separation can be defined in
; ; octaves using the knob 'Sep.oct.' or in semitones using the 'Sep.semi.' knob.
; ; Making changes to 'Sep.Semi', either via the slider or the number box, will causes changes in the 'Sep.Oct' slider and
; ; number box (but not vice versa).
; 
; 
; ; 'Separation Mode' defines the the way additional reson filters are arranged according to the 'Sep' value'.
; 
; ; In 'oct.total' separation mode, the pitch interval between the base frequency and (base frequency + separation is divided
; ; into equal intervals according to the number of filters that have been selected. Note that no filter is created at the
; ; frequency of (base frequency + separation). For example: if separation=1 and num.filters=2, filters will be created at
; ; the base frequency and a tritone above the base frequency (i.e. an interval of 1/2 and an octave). I suspect this is a
; ; mistake in the opcode implementation so in this example I reScale the separation interval before passing it to the
; ; resony opcode so that the interval between the lowest and highest filter in this mode will always be the interval
; ; defined in the GUI.
; 
; ; If 'hertz' separation mode is selected behaviour is somewhat curious. I have made some other modifications to the
; ; values passed to the opcode to make this mode more controllable. Without these modifications, if number of filters is
; ; '1' no filters would be created. The frequency relationship between filters in the stack always follows the harmonic
; ; series. Both 'Base Frequency' and 'Separation' normally shift this harmonic stack of filters up or down, for this reason
; ; I have disabled user control of 'Separation' in this mode, instead a value equal to the 'Number of Filters' will always
; ; be used for 'Separation'. This ensures that a harmonic stack will always be created built upon 'Base Frequency' as the
; ; fundamental. Negative values for 'separation' are allowed whenever 'separation mode' is 'octaves' (if this is the case,
; ; the stack of frequencies will extend below the base frequency). Negative values for 'separation' when 'separation mode'
; ; is 'hertz' will cause filters to 'explode'. As 'Separation' is fixed at 'Number of Filters' in this example this
; ; explosion will not occur.
; 
; ; A third option I have provided allows the defined interval to be the interval between adjacent filters rather than the
; ; interval from lowest to highest. In this mode it is probably wise to keep the separation value lowish, or reduce the
; ; number of filters (or both), otherwise filters with very high frequencies might be being requested. This could potentially
; ; lead to some rather unpleasant distortion. In actuality there is some protection against this (discussed later on).
; 
; ; 'B.width'    -    bandwidth of the filters (in hertz).
; 
; ; 'Num.' (number of filters) defines the number of filters in the stack.
; 
; ; 'Scaling Mode'    -    provides options for scaling the amplitude of the filters. If 'none' is chosen output
; ;                 amplitude can increase greatly, particularly if bandwidth is narrow (a low value).
; ;
; 
; ; In addition a lowpass and highpass filter have been added after the resony filter
; ;
; ;         +--------+   +----------+   +---------+
; ; INPUT---+ RESONY +---+ HIGHPASS +---+ LOWPASS +---OUTPUT
; ;         +--------+   +----------+   +---------+
; ;
; ; The cutoff frequencies of each of these filters are defined as ratios relative to the base frequency.
; ;
; ; Unpleasant sounds can result if reson filters are given too high cutoff frequencies. This can occur through a combination
; ; of the settings for 'BF' (base frequency), 'Num.' (number of filters), 'Sep.' (separation) and 'Separation Mode'. This
; ; instrument features a safety measure whereby if this is going to happen the 'Num.' value will be reduced. If you notice
; ; the 'Num.' slider moving by itself while you are making adjustments to other controls this is the reason. This safety
; ; mechanism is most likely to cut when 'Octs Adjacent' mode is selected.
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

; sr set by host
ksmps   =  32  ; NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls  =  2   ; NUMBER OF CHANNELS (2=STEREO)
0dbfs   =  1

massign 0,2

;Author: Iain McCurdy (2012,2021)

;			         FN_NUM | INIT_TIME | SIZE | GEN_ROUTINE | NUM_GRADES | REPEAT |  BASE_FREQ  | BASE_KEY_MIDI | TUNING_RATIOS:-0-|----1----|---2----|----3----|----4----|----5----|----6----|----7----|----8----|----9----|----10-----|---11----|---12---|---13----|----14---|----15---|---16----|----17---|---18----|---19---|----20----|---21----|---22----|---23---|----24----|----25----|----26----|----27----|----28----|----29----|----30----|----31----|----32----|----33----|----34----|----35----|----36----|
giTTable1	ftgen      0,         0,       64,       -2,          12,          2,   cpsmidinn(60),      60,                       1, 1.059463,1.1224619,1.1892069,1.2599207,1.33483924,1.414213,1.4983063,1.5874001,1.6817917,1.7817962, 1.8877471,     2	;STANDARD
giTTable2	ftgen      0,         0,       64,       -2,          24,          2,   cpsmidinn(60),      60,                       1, 1.0293022,1.059463,1.0905076,1.1224619,1.1553525,1.1892069,1.2240532,1.2599207,1.2968391,1.33483924,1.3739531,1.414213,1.4556525,1.4983063, 1.54221, 1.5874001, 1.6339145,1.6817917,1.73107,  1.7817962,1.8340067,1.8877471,1.9430623,    2	;QUARTER TONES
giTTable3	ftgen      0,         0,       64,       -2,          12,        0.5,   cpsmidinn(60),      60,                       2, 1.8877471,1.7817962,1.6817917,1.5874001,1.4983063,1.414213,1.33483924,1.2599207,1.1892069,1.1224619,1.059463,      1	;STANDARD REVERSED
giTTable4	ftgen      0,         0,       64,       -2,          24,        0.5,   cpsmidinn(60),      60,                       2, 1.9430623,1.8877471,1.8340067,1.7817962,1.73107, 1.6817917,1.6339145,1.5874001,1.54221,  1.4983063, 1.4556525,1.414213,1.3739531,1.33483924,1.2968391,1.2599207,1.2240532,1.1892069,1.1553525,1.1224619,1.0905076,1.059463, 1.0293022,    1	;QUARTER TONES REVERSED
giTTable5	ftgen      0,         0,       64,       -2,          10,          2,   cpsmidinn(60),      60,                       1, 1.0717734,1.148698,1.2311444,1.3195079, 1.4142135,1.5157165,1.6245047,1.7411011,1.8660659,     2	;DECATONIC
giTTable6	ftgen      0,         0,       64,       -2,          36,          2,   cpsmidinn(60),      60,                       1, 1.0194406,1.0392591,1.059463,1.0800596, 1.1010566,1.1224618,1.1442831,1.1665286,1.1892067,1.2123255,1.2358939,1.2599204,1.284414,1.3093838, 1.334839, 1.3607891,1.3872436,1.4142125,1.4417056,1.4697332,1.4983057,1.5274337,1.5571279,1.5873994, 1.6182594,1.6497193, 1.6817909, 1.7144859, 1.7478165, 1.7817951, 1.8164343, 1.8517469, 1.8877459, 1.9244448, 1.9618572,      2	;THIRD TONES
giTTable7	ftgen      0,         0,       64,       -2,          12,          2,   cpsmidinn(60),      60,                       1,   16/15,     9/8,     6/5,      5/4,       4/3,     45/32,     3/2,     8/5,      5/3,      9/5,       15/8,    2	;JUST INTONATION                                                                                                                                                                                                                                   
giTTable8	ftgen      0,         0,       64,       -2,          12,          2,   cpsmidinn(61),      61,                       1,   16/15,     9/8,     6/5,      5/4,       4/3,     45/32,     3/2,     8/5,      5/3,      9/5,       15/8,    2	;JUST INTONATION                                                                                                                                                                                                                                   
giTTable9	ftgen      0,         0,       64,       -2,          12,          2,   cpsmidinn(62),      62,                       1,   16/15,     9/8,     6/5,      5/4,       4/3,     45/32,     3/2,     8/5,      5/3,      9/5,       15/8,    2	;JUST INTONATION                                                                                                                                                                                                                                   
giTTable10	ftgen      0,         0,       64,       -2,          12,          2,   cpsmidinn(63),      63,                       1,   16/15,     9/8,     6/5,      5/4,       4/3,     45/32,     3/2,     8/5,      5/3,      9/5,       15/8,    2	;JUST INTONATION                                                                                                                                                                                                                                   
giTTable11	ftgen      0,         0,       64,       -2,          12,          2,   cpsmidinn(64),      64,                       1,   16/15,     9/8,     6/5,      5/4,       4/3,     45/32,     3/2,     8/5,      5/3,      9/5,       15/8,    2	;JUST INTONATION                                                                                                                                                                                                                                   
giTTable12	ftgen      0,         0,       64,       -2,          12,          2,   cpsmidinn(65),      65,                       1,   16/15,     9/8,     6/5,      5/4,       4/3,     45/32,     3/2,     8/5,      5/3,      9/5,       15/8,    2	;JUST INTONATION                                                                                                                                                                                                                                   
giTTable13	ftgen      0,         0,       64,       -2,          12,          2,   cpsmidinn(66),      66,                       1,   16/15,     9/8,     6/5,      5/4,       4/3,     45/32,     3/2,     8/5,      5/3,      9/5,       15/8,    2	;JUST INTONATION                                                                                                                                                                                                                                   
giTTable14	ftgen      0,         0,       64,       -2,          12,          2,   cpsmidinn(67),      67,                       1,   16/15,     9/8,     6/5,      5/4,       4/3,     45/32,     3/2,     8/5,      5/3,      9/5,       15/8,    2	;JUST INTONATION                                                                                                                                                                                                                                   
giTTable15	ftgen      0,         0,       64,       -2,          12,          2,   cpsmidinn(68),      68,                       1,   16/15,     9/8,     6/5,      5/4,       4/3,     45/32,     3/2,     8/5,      5/3,      9/5,       15/8,    2	;JUST INTONATION                                                                                                                                                                                                                                   
giTTable16	ftgen      0,         0,       64,       -2,          12,          2,   cpsmidinn(69),      69,                       1,   16/15,     9/8,     6/5,      5/4,       4/3,     45/32,     3/2,     8/5,      5/3,      9/5,       15/8,    2	;JUST INTONATION                                                                                                                                                                                                                                   
giTTable17	ftgen      0,         0,       64,       -2,          12,          2,   cpsmidinn(70),      70,                       1,   16/15,     9/8,     6/5,      5/4,       4/3,     45/32,     3/2,     8/5,      5/3,      9/5,       15/8,    2	;JUST INTONATION                                                                                                                                                                                                                                   
giTTable18	ftgen      0,         0,       64,       -2,          12,          2,   cpsmidinn(71),      71,                       1,   16/15,     9/8,     6/5,      5/4,       4/3,     45/32,     3/2,     8/5,      5/3,      9/5,       15/8,    2	;JUST INTONATION                                                                                                                                                                                                                                   

;A UDO IS CREATED WHICH ENCAPSULATES THE MODIFICATIONS TO THE resony OPCODE DISCUSSED IN THIS EXAMPLE 
; ---- parameters (were GUI controls): automatable in the node ----
chn_k "input", 1, 1, 1, 1, 2   ; 1 Live · 2 Noise
chn_k "basemode", 1, 1, 1, 1, 2   ; 1 Dial · 2 MIDI
chn_k "bf", 1, 2, 909, 20, 20000   ; Base Freq
chn_k "bw", 1, 2, 13, 0.005, 500   ; B.width
chn_k "num", 1, 1, 10, 1, 80   ; Num.
chn_k "sep", 1, 2, 2, -11, 11   ; Sep.oct.
chn_k "sep2", 1, 1, 24, -48, 48   ; Sep.semi.
chn_k "gain", 1, 2, 1, 0, 2   ; Level
chn_k "Detune", 1, 1, 0, 0, 1   ; Detune
chn_k "DetuneAmt", 1, 2, -10, -50, 50   ; Cents
chn_k "Attack", 1, 2, 2, 0.01, 12   ; Attack
chn_k "Release", 1, 2, 5, 0.01, 12   ; Release
; @group MIDI TUNING
chn_k "Tuning", 1, 1, 1, 1, 18   ; 1 12-TET · 2 24-TET · 3 12-TET rev. · 4 24-TET rev. · 5 10-TET · 6 …
; @group Highpass
chn_k "HPFmode", 1, 1, 1, 1, 7   ; 1 Off · 2 12dB/oct · 3 24dB/oct · 4 36dB/oct · 5 48dB/oct · 6 60dB/…
chn_k "HPF_Ratio", 1, 2, 0.1, 0.1, 16   ; Ratio
chn_k "HPFres", 1, 2, 0, 0, 1   ; Res.
; @group Lowpass
chn_k "LPFmode", 1, 1, 1, 1, 7   ; 1 Off · 2 12dB/oct · 3 24dB/oct · 4 36dB/oct · 5 48dB/oct · 6 60dB/…
chn_k "LPF_Ratio", 1, 2, 32, 0.1, 32   ; Ratio
chn_k "LPFres", 1, 2, 0, 0, 1   ; Res.
; @group Bandpass
chn_k "BPFmode", 1, 1, 1, 1, 6   ; 1 Off · 2 12 dB/oct · 3 24 dB/oct · 4 36 dB/oct · 5 48 dB/oct · 6 6…
chn_k "BPF_Ratio", 1, 2, 1.5, 0.1, 32   ; Ratio
chn_k "BPFBW", 1, 2, 0.1, 0.01, 2   ; B.Width
; @group Separation Mode
chn_k "sepmode", 1, 1, 1, 1, 3   ; 1 octs.total · 2 hertz · 3 octs.adjacent
chn_k "scl", 1, 1, 2, 1, 3   ; 1 none · 2 peak response · 3 RMS

opcode    resony2,a,akkikii
    ain, kbf, kbw, inum, ksep , isepmode, iscl    xin

    ;IF 'Octaves (Total)' MODE SELECTED...
    if isepmode==0 then
     ireScale    divz    inum,inum-1,1    ;PREVENT ERROR IF NUMBER OF FILTERS = ZERO
     ksep    =    ksep * ireScale        ;RESCALE SEPARATION
      
    ;IF 'Hertz' MODE SELECTED...
    elseif isepmode==1 then
     inum    =    inum + 1        ;AMEND QUIRK WHEREBY NUMBER RESONANCES PRODUCED IN THIS MODE WOULD ACTUALLY BE 1 FEWER THAN THE VALUE DEMANDED
     ksep    =    inum            ;ksep IS NOT ESSESNTIAL IN THIS MODE, IT MERELY DOUBLES AS A BASE FREQUENCY CONTROL. THEREFORE SETTING IT TO NUMBER OF BANDS ENSURES THAT BASE FREQUENCY WILL ALWAYS BE DEFINED ACCURATELY BY kbf VALUE
             
    ;IF 'Octaves (Adjacent)' MODE SELECTED...
    elseif isepmode==2 then 
     ireScale    divz    inum,inum-1,1    ;PREVENT ERROR IF NUMBER OF FILTERS = ZERO
     ksep = ksep * ireScale            ;RESCALE SEPARATION
     ksep = ksep * (inum-1)            ;RESCALE SEPARATION INTERVAL ACCORDING TO THE NUMBER OF FILTERS CHOSEN
     isepmode    =    0                ;ESSENTIALLY WE ARE STILL USING MODE:0, JUST WITH THE ksep RESCALING OF THE PREVIOUS LINE ADDED     

    endif
    
    aout         resony     ain, kbf, kbw, inum, ksep , isepmode, iscl
            xout    aout
endop




opcode ButhpIt, a, akip
aIn,kCF,iNum,iCnt xin
aOut  =      0 
aOut  buthp  aIn, kCF
if iCnt<iNum then
 aOut  ButhpIt  aOut, kCF, iNum, iCnt+1
endif
xout aOut
endop



opcode ButlpIt, a, akip
aIn,kCF,iNum,iCnt xin
aOut  =      0
aOut  butlp  aIn, kCF
if iCnt<iNum then
 aOut  ButlpIt  aOut, kCF, iNum, iCnt+1
endif
xout aOut
endop

opcode ButbpIt, a, akkip
aIn,kCF,kBW,iNum,iCnt xin
aOut  =      0 
aOut  butbp  aIn, kCF, kBW
if iCnt<iNum then
 aOut  ButbpIt  aOut, kCF, kBW, iNum, iCnt+1
endif
xout aOut
endop


instr    1
 kporttime    linseg    0,0.001,0.005,1,0.05    ;CREATE A VARIABLE FUNCTION THAT RAPIDLY RAMPS UP TO A SET VALUE    
 kbasemode   chnget "basemode"
 gkDetune    chnget "Detune"
 gkDetuneAmt chnget "DetuneAmt"
 gkHPFres    chnget "HPFres"
 gkLPFres    chnget "LPFres"
 gkBPFmode   chnget "BPFmode"
 gkBPF_Ratio chnget "BPF_Ratio"
 gkBPF_Ratio portk  gkBPF_Ratio, kporttime
 gkBPFBW     chnget "BPFBW"

 if changed:k(kbasemode)==1 then
  if kbasemode==1 then
   event "i",2,0,-1
        chnset   "visible(1)", "DialID"
        chnset   "visible(0)", "MIDITuningID"        
  else
   event "i",-2,0,-1
        chnset   "visible(0)", "DialID"
        chnset   "visible(1)", "MIDITuningID"
  endif
 endif
 
endin


instr    2
 kporttime    linseg    0,0.001,0.005,1,0.05    ;CREATE A VARIABLE FUNCTION THAT RAPIDLY RAMPS UP TO A SET VALUE    
 loop:
 kbf         chnget    "bf"
 kbf         *=        cent( (p1-2) * 15)
 gkbw        chnget    "bw"
 gkgain      chnget    "gain"
 gknum       chnget    "num"
 gksep       chnget    "sep"                 ; octaves
 
 gksepmode   chnget    "sepmode"
 gksepmode   =         gksepmode - 1
 gksepmode   init      1
 gkscl       chnget    "scl"
 gkscl       =         gkscl - 1
 gkscl       init      1
 gkinput     chnget    "input"
 gkHPFmode   chnget    "HPFmode"
 kHPF_Ratio  chnget    "HPF_Ratio"
 gkLPFmode   chnget    "LPFmode"
 kLPF_Ratio  chnget    "LPF_Ratio"   
 kbf         portk     kbf, kporttime         ; SMOOTH MOVEMENT OF SLIDER VARIABLES
 ksep        portk     gksep, kporttime
 kLPF_Ratio  portk     kLPF_Ratio, kporttime
 kHPF_Ratio  portk     kHPF_Ratio, kporttime

 ; INDICATORS
 if changed:k(gknum)==1 then
  kcnt  =        1
  while kcnt<=80 do
   Smsg sprintfk "visible(%d)", kcnt<=gknum?1:0
   SID   sprintfk "Indic_ident%d", kcnt
         chnset    Smsg, SID
  kcnt += 1
  od
 endif
 
 if metro:k(20)==1 then
  if changed:k(int(kbf),gksep,gknum,gksepmode)==1 then
   kcnt  =        1
   while kcnt<=gknum do
    if gksepmode==0 then
     kIntvl = kbf * ( octave( (kcnt-1) * (gksep/gknum) ) )
     Smsg  sprintfk "pos(%d,176)", (kIntvl / ( (sr/5) - 20 ) ) * 890
    elseif gksepmode==1 then
     kIntvl = kbf + (kbf * (kcnt-1) ) 
     Smsg  sprintfk "pos(%d,176)", (kIntvl / ( (sr/5) - 20 ) ) * 890
    else
     kIntvl =        kbf * ( octave( (kcnt-1) * gksep) )
     Smsg   sprintfk "pos(%d,176)", (kIntvl / ( (sr/5) - 20 ) ) * 890
    endif
    SID   sprintfk "Indic_ident%d", kcnt
          chnset    Smsg, SID
   kcnt += 1
   od
  endif
 endif
 

 /* MIDI AND GUI INTEROPERABILITY */
 iMIDIflag    =    0                 ; IF MIDI ACTIVATED = 1, NON-MIDI = 0
 mididefault    1, iMIDIflag         ; IF NOTE IS MIDI ACTIVATED REPLACE iMIDIflag WITH '1'
 
 if iMIDIflag==1 then                ; IF THIS IS A MIDI ACTIVATED NOTE...
  iTuning  chnget "Tuning"
  icps     cpstmid  giTTable1 + iTuning - 1
  kBend    pchbend   0, 12
  kBend    portk     kBend, kporttime*5
  kbf      =         icps * semitone(kBend)
  kMod     midic7    1, 1, 0
  kMod     expcurve  kMod, 16
  kMod     portk     kMod, kporttime*5
  gkbw     =         0.005 + (gkbw * kMod)
  iAttack  chnget    "Attack"
  iRelease chnget    "Release"
  aAtt     cosseg    0, iAttack, 1
  aRel     transegr  1,  iRelease, -8, 0
  aEnv     = aAtt * aRel
 else
  aEnv     =         1
 endif                        ; END OF THIS CONDITIONAL BRANCH

 if gkinput==1 then
  asigL inch 1
  asigR inch 2
 else
  asigL    pinker
  asigR    pinker
 endif

 ; DISCERN FREQUENCY OF HIGHEST RESON DEPENDING ON SEPARATION MODE CHOSEN
 if gksepmode==0 then
  kmax    =    gknum==1 ? kbf : kbf * abs(ksep) * 2
 elseif gksepmode==1 then
  kmax    =    kbf * gknum
 else
  kmax    =    gknum==1 ? kbf : kbf * (gknum-1) * abs(ksep) * 2
 endif

 ; TEST HIGHEST RESON FREQUENCY. 
 ; IF IT IS TOO HIGH, UNPLEASANT NOISE WILL BE PRODUCED SO REDUCE THE NUMBER OF RESONS THEN LOOP BACK (AND TEST AGAIN)
 if kmax>(sr/5) then       ; things seems to start to sound unpleasant if resons are placed at frequencies sr/5 or higher    
  chnset    gknum-1,"num"  ; decrement 'Num.' slider...
  kgoto    loop            ; and loop back (in order to test again)
 endif


 kSwitch        changed    gkscl, gknum, gksepmode        ;GENERATE A MOMENTARY '1' PULSE IN OUTPUT 'kSwitch' IF ANY OF THE SCANNED INPUT VARIABLES CHANGE. (OUTPUT 'kSwitch' IS NORMALLY ZERO)
 if    kSwitch=1    then        ;IF I-RATE VARIABLE CHANGE TRIGGER IS '1'...
     reinit    START            ;BEGIN A REINITIALISATION PASS FROM LABEL 'START'
 endif
 START:
 
 isepmode    init    i(gksepmode)
 inum        init    i(gknum)    
 iscl        init    i(gkscl)
 
 ;CALL resony2 UDO
 aresL         resony2  asigL, kbf*(gkDetune==1?cent(-gkDetuneAmt):1), gkbw, inum, ksep , isepmode, iscl
 aresR         resony2  asigR, kbf*(gkDetune==1?cent(-gkDetuneAmt):1), gkbw, inum, ksep , isepmode, iscl

 if gkDetune==1 then
  aresL +=     resony2:a(asigL, kbf*cent(gkDetuneAmt), gkbw, inum, ksep , isepmode, iscl)
  aresR +=     resony2:a(asigR, kbf*cent(gkDetuneAmt), gkbw, inum, ksep , isepmode, iscl)
 endif
 
 rireturn    ;RETURN FROM REINITIALISATION PASS TO PERFORMANCE TIME PASSES

 if gkHPFmode>1 then
    if gkHPFmode==7 then
     aresL    bqrez    aresL, kbf*kHPF_Ratio, 1+(gkHPFres*40), 1
     aresR    bqrez    aresR, kbf*kHPF_Ratio, 1+(gkHPFres*40), 1
    else
     if changed:k(gkHPFmode)==1 then
      reinit RESTART_FILTER
     endif
     RESTART_FILTER:
     aresL ButhpIt aresL, kbf*kHPF_Ratio, i(gkHPFmode) - 1
     aresR ButhpIt aresR, kbf*kHPF_Ratio, i(gkHPFmode) - 1
     rireturn
    endif    
 endif

 if gkLPFmode>1 then
    kLFP_CF  limit   kbf*kLPF_Ratio, 1, sr/2
    if gkLPFmode==7 then
     aresL    bqrez    aresL, kLFP_CF, 1+(gkLPFres*40), 0
     aresR    bqrez    aresR, kLFP_CF, 1+(gkLPFres*40), 0
    else
     if changed:k(gkLPFmode)==1 then
      reinit RESTART_FILTER2
     endif
     RESTART_FILTER2:
     aresL ButlpIt aresL, kLFP_CF, i(gkLPFmode) - 1
     aresR ButlpIt aresR, kLFP_CF, i(gkLPFmode) - 1
     rireturn
    endif    
 endif
 
 if gkBPFmode>1 then
    kBFP_CF  limit   kbf*gkBPF_Ratio, 1, sr/3
    if changed:k(gkBPFmode)==1 then
     reinit RESTART_FILTER3
    endif
    RESTART_FILTER3:
    aresL ButbpIt aresL, kBFP_CF, kBFP_CF * gkBPFBW, i(gkBPFmode) - 1
    aresR ButbpIt aresR, kBFP_CF, kBFP_CF * gkBPFBW, i(gkBPFmode) - 1
    rireturn 
 endif
            outch 1, aresL * gkgain * aEnv
            outch 2, aresR * gkgain * aEnv ;SEND FILTER OUTPUT TO THE AUDIO OUTPUTS AND SCALE USING THE FLTK SLIDER VARIABLE gkgain
endin

instr    UpdateWidgets
    ksep2    chnget    "sep2"
    ktrig2    changed    ksep2
    if  ktrig2==1 then
     chnset    ksep2/12, "sep"
     chnset    ksep2, "sep2N"
    endif

 if changed:k(gksep)==1 then
  chnset gksep, "sepN"
 endif
 
 if changed:k(chnget:k("bf"))==1 then
  chnset chnget:k("bf"),"bfN"
 endif
endin

</CsInstruments>

<CsScore>
i 1 0.1 [3600*24*7]
i "UpdateWidgets" 0 3600    ;UPDATE SEPARATION DISPLAY BOX
</CsScore>

</CsoundSynthesizer>
