<CsoundSynthesizer>

<CsOptions>
-dm0 -n -+rtmidi=NULL -M0                                              
</CsOptions>

<CsInstruments>
; gbuzz synth — Cabbage examples (Iain McCurdy): Instruments/Synths/gbuzz_synth.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; gbuzz synth
; ; Iain McCurdy 2014
; 
; ; MAIN - control of the harmonics contained within the basic tone
; 
; ; POLYPHONY - polyphonic/monophonic switching and portamento settings for monophonic mode
; 
; ; PITCH BEND - response to MIDI pitch bend changed
; 
; ; MULTIPLIER ENVELOPE - envelope that modulates the spectral emphasis of the sound
; 
; ; LOW CUT - a highpass (low-cut) filter which moves according to the note played
; 
; ; HIGH CUT - a lowpass (high-cut) filter which moves according to the note played
; 
; ; NOISE - a noise component which can be used to modulate the amplitude
; 
; ; REVERB - basic reverb
; 
; ; AMPLITUDE ENVELOPE
; 
; ; MODULATION - modulation of pitch (vibrato), amplitude (tremolo) and tone (modulates power mutliplier of gbuzz)
; Adapted for cdp-web (GUI controls → chn_k parameters; MIDI keyboard → ;@note phrase). The original GUI section is not included.

; sr set by host
ksmps        =    16
nchnls       =    2
0dbfs        =    1    ;MAXIMUM AMPLITUDE
seed       0
massign    0,2

;Author: Iain McCurdy (2012)

gicos      ftgen    0,0,131072,9,1,1,90        ;FUNCTION TABLE THAT STORES A SINGLE CYCLE OF A COSINE WAVE
gisine     ftgen    0,0,131072,10,1            ;A SINE WAVE. USED BY THE LFOs.
giwave     ftgen    999,0,131073,10,1,0,1        ;USER WAVEFORM

gasendL,gasendR    init    0

;FUNCTION TABLE USED TO RE-MAP THE RELATIONSHIP BETWEEN VELOCITY AND ATTACK TIME 
giattscl    ftgen    0,0,128,-16,2,128,-10,0.005
giNAttScl   ftgen    0,0,128,-16,8,128,-4,0.25

gkactive    init    0    ; Will contain number of active instances of instr 3 when legato mode is chosen. NB. notes in release stage will not be regarded as active. 

; ---- parameters (were GUI controls): automatable in the node ----
; @group MAIN
chn_k "level", 1, 2, 10, 0, 20   ; Level
chn_k "mul", 1, 2, 0.1, 0, 0.97   ; Power
chn_k "lh", 1, 1, 3, 1, 40   ; Lowest
chn_k "nh", 1, 1, 10, 1, 200   ; Number
chn_k "jitter", 1, 2, 0.4, 0, 1   ; Jitter
chn_k "pan", 1, 2, 0.5, 0, 1   ; Pan
chn_k "waveform", 1, 1, 3, 1, 3   ; 1 cosine · 2 sine · 3 user
chn_k "part1", 1, 1, 1, 0, 1   ; part1
chn_k "part2", 1, 1, 0, 0, 1   ; part2
chn_k "part3", 1, 1, 1, 0, 1   ; part3
chn_k "part4", 1, 1, 0, 0, 1   ; part4
chn_k "part5", 1, 1, 0, 0, 1   ; part5
chn_k "part6", 1, 1, 0, 0, 1   ; part6
chn_k "part7", 1, 1, 1, 0, 1   ; part7
chn_k "part8", 1, 1, 0, 0, 1   ; part8
chn_k "part9", 1, 1, 0, 0, 1   ; part9
chn_k "part10", 1, 1, 1, 0, 1   ; part10
chn_k "part11", 1, 1, 1, 0, 1   ; part11
chn_k "part12", 1, 1, 0, 0, 1   ; part12
chn_k "octave", 1, 1, -4, -8, 8   ; Octave
; @group POLYPHONY
chn_k "monopoly", 1, 1, 1, 0, 1   ; poly
chn_k "LegTim", 1, 2, 0.05, 0.01, 15   ; Leg.Time
chn_k "PortMode", 1, 1, 1, 1, 2   ; 1 Fixed · 2 Proportional
; @group PITCH BEND
chn_k "PBend", 1, 2, 0, -1, 1   ; P.Bend
chn_k "BendRange", 1, 1, 12, 1, 24   ; Bend Rng.
; @group MULTIPLIER ENVELOPE
chn_k "MAtt", 1, 2, 0.01, 0, 8   ; Att
chn_k "MLev", 1, 2, 0.6, 0, 1   ; Lev
chn_k "MDec", 1, 2, 3, 0, 8   ; Dec
chn_k "MSus", 1, 2, 0, 0, 1   ; Sus
chn_k "MRel", 1, 2, 0.1, 0, 8   ; Rel
; @group lowcut
chn_k "LowCutOnOff", 1, 1, 0, 0, 1   ; Low Cut
chn_k "LowCut", 1, 2, 0, 0, 30   ; Low Cut
chn_k "LowPoles", 1, 1, 2, 2, 30   ; Lo Poles
; @group highcut
chn_k "HighCutOnOff", 1, 1, 1, 0, 1   ; High Cut
chn_k "HighCut", 1, 2, 7, 1, 100   ; High Cut
chn_k "HighPoles", 1, 1, 8, 2, 30   ; Hi Poles
; @group NOISE
chn_k "NoiseAmp", 1, 2, 0, 0, 300   ; Depth
chn_k "NoiseDamp", 1, 2, 1000, 15, 10000   ; Damp
; @group REVERB
chn_k "RvbMix", 1, 2, 0.3, 0, 1   ; Mix
chn_k "RvbSize", 1, 2, 0.7, 0.3, 1   ; Size
; @group AMPLITUDE ENVELOPE
chn_k "AAtt", 1, 2, 0, 0, 8   ; Att
chn_k "ALev", 1, 2, 1, 0, 1   ; Lev
chn_k "ADec", 1, 2, 3, 0, 8   ; Dec
chn_k "ASus", 1, 2, 0, 0, 1   ; Sus
chn_k "ARel", 1, 2, 0.05, 0, 8   ; Rel
; @group MODULATION
chn_k "mod", 1, 2, 0.7, 0, 1   ; Mod.Depth
chn_k "VDel", 1, 2, 0, 0, 4   ; Delay
chn_k "VRis", 1, 2, 1.5, 0, 5   ; Rise
chn_k "VRate", 1, 2, 2.7, 0, 30   ; Rate
chn_k "VRatRnd", 1, 2, 0.5, 0, 2   ; Rate Rnd.
chn_k "VibDep", 1, 2, 0.2, 0, 1   ; Vib.Dep.
chn_k "TremDep", 1, 2, 0.3, 0, 0.5   ; Trem.Dep.
chn_k "ToneDep", 1, 2, 0, 0, 4   ; Tone Dep.

; Played from a MIDI keyboard in the original. These notes are played
; into it instead — edit them freely: ;@note start dur key velocity
;@note  0.10  0.35  60 96
;@note  0.50  0.35  64 100
;@note  0.90  0.35  67 104
;@note  1.30  0.35  72 110
;@note  1.80  1.40  60 90
;@note  1.80  1.40  67 90
;@note  1.80  1.40  76 90

opcode    FreqShifter,a,aki
    ain,kfshift,ifn    xin                    ;READ IN INPUT ARGUMENTS
    areal, aimag hilbert ain                ;HILBERT OPCODE OUTPUTS TWO PHASE SHIFTED SIGNALS, EACH 90 OUT OF PHASE WITH EACH OTHER
    asin    oscili       1,    kfshift,     ifn,          0
    acos    oscili       1,    kfshift,     ifn,          0.25    
    ;RING MODULATE EACH SIGNAL USING THE QUADRATURE OSCILLATORS AS MODULATORS
    amod1    =        areal * acos
    amod2    =        aimag * asin    
    ;UPSHIFTING OUTPUT
    aFS      =       (amod1 - amod2)
             xout    aFS                ;SEND AUDIO BACK TO CALLER INSTRUMENT
endop

opcode    SsplinePort,k,KkkO                                                ;DEFINE OPCODE
    knum,kporttime,kcurve,iopt    xin                                        ;READ IN INPUT ARGUMENTS
    kout     init    i(knum)                                                ;INITIALISE TO OUTPUT VALUE (PORTAMENTO APPLIED VALUE)
    ktrig    changed    knum                                                ;...GENERATE A TRIGGER IS A NEW NOTE NUMBER IS GENERATED (FROM INSTR. 1)
     if ktrig=1 then                                                ;IF A NEW (LEGATO) NOTE HAS BEEN PRESSED 
      reinit    S_CURVE                                                ;BEGIN A REINITIALISATION PASS FROM LABEL
     endif                                                        ;END OF CONDITIONAL BRANCH
     S_CURVE:                                                    ;A LABEL. REINITIALISATION BEGINS FROM HERE.
    if iopt!=0 then                                                    ;IF ABSOLUTE/PROPORTIONAL SWITCH IS ON... (I.E. PROPORTIONAL)
     idiff   =    1+abs(i(knum)-i(kout))                                    ;ABSOLUTE DIFFERENCE BETWEEN OLD NOTE AND NEW NOTE IN STEPS (+ 1)
     kporttime    =    kporttime*idiff                                        ;SCALE PORTAMENTO TIME ACCORDING TO THE NOTE GAP
    endif                                                        ;END OF CONDITIONAL BRANCH
    imid     =    i(kout)+((i(knum)-i(kout))/2)                                ;SPLINE MID POINT VALUE
    isspline    ftgentmp    0,0,4096,-16,i(kout),4096*0.5,i(kcurve),imid,(4096/2)-1,-i(kcurve),i(knum)    ;GENERATE 'S' SPLINE
    kspd     =    i(kporttime)/kporttime                                        ;POINTER SPEED AS A RATIO (WITH REFERENCE TO THE ORIGINAL DURATION)
    kptr     init    0                                                ;POINTER INITIAL VALUE    
    kout     tablei    kptr,isspline                                            ;READ VALUE FROM TABLE
    kptr     limit    kptr+((ftlen(isspline)/(i(kporttime)*kr))*kspd), 0, ftlen(isspline)-1                ;INCREMENT THE POINTER BY THE REQUIRED NUMBER OF TABLE POINTS IN ONE CONTROL CYCLE AND LIMIT IT BETWEEN FIRST AND LAST TABLE POINT - FINAL VALUE WILL BE HELD IF POINTER ATTEMPTS TO EXCEED TABLE DURATION
    rireturn                                                    ;RETURN FROM REINITIALISATION PASS
             xout    kout                                                                                    ;SEND PORTAMENTOED VALUES BACK TO CALLER INSTRUMENT
endop

instr    1    ; read in widgets
    kporttime   linseg    0,0.001,0.05

    gkmul       chnget    "mul"
    gklh        chnget    "lh"
    gknh        chnget    "nh"
    gkjitter    chnget    "jitter"
    gkwaveform  chnget    "waveform"
    gkoctave    chnget    "octave"
    gkpart1     chnget    "part1"
    gkpart2     chnget    "part2"
    gkpart3     chnget    "part3"
    gkpart4     chnget    "part4"
    gkpart5     chnget    "part5"
    gkpart6     chnget    "part6"
    gkpart7     chnget    "part7"
    gkpart8     chnget    "part8"
    gkpart9     chnget    "part9"
    gkpart10    chnget    "part10"
    gkpart11    chnget    "part11"
    gkpart12    chnget    "part12"
    ktrig    changed    gkpart1,gkpart2,gkpart3,gkpart4,gkpart5,gkpart6,gkpart7,gkpart8,gkpart9,gkpart10,gkpart11,gkpart12
    if ktrig==1 then
    reinit USER_WAVEFORM
     endif
    USER_WAVEFORM:
     giwave    ftgen    999,0,131073,10,i(gkpart1),i(gkpart2),i(gkpart3),i(gkpart4),i(gkpart5),i(gkpart6),i(gkpart7),i(gkpart8),i(gkpart9),i(gkpart10),i(gkpart11),i(gkpart12)        ;USER WAVEFORM
    rireturn
    
    gkmonopoly    chnget    "monopoly"
    gkLegTim      chnget    "LegTim"
    gkPortMode    chnget    "PortMode"
    
    gkpan         chnget    "pan"
    gklevel       chnget    "level"
    gkRvbMix      chnget    "RvbMix"
    gkRvbSize     chnget    "RvbSize"

    gkMAtt        chnget    "MAtt"        ; multiplier envelope
    gkMLev        chnget    "MLev"
    gkMDec        chnget    "MDec"
    gkMSus        chnget    "MSus"
    gkMRel        chnget    "MRel"

    gkAAtt         chnget    "AAtt"        ; amplitude envelope
    gkALev         chnget    "ALev"
    gkADec         chnget    "ADec"
    gkASus         chnget    "ASus"
    gkARel         chnget    "ARel"

    gkLowCutOnOff  chnget    "LowCutOnOff"
    gkLowCut       chnget    "LowCut"
    gkLowPoles     chnget    "LowPoles"
    gkHighCutOnOff chnget    "HighCutOnOff"
    gkHighCut      chnget    "HighCut"
    gkHighPoles    chnget    "HighPoles"
    
    gkmod          chnget    "mod"        ; modulation
    gkVDel         chnget    "VDel"
    gkVRis         chnget    "VRis"
    gkVRate        chnget    "VRate"
    gkVRatRnd      chnget    "VRatRnd"
    gkVibDep       chnget    "VibDep"
    gkTremDep      chnget    "TremDep"
    gkToneDep      chnget    "ToneDep"

    gkNoiseAmp     chnget    "NoiseAmp"    ; noise
    gkNoiseDamp    chnget    "NoiseDamp"
    
    gkPBend        chnget    "PBend"                    ; pitch bend
     kMOUSE_DOWN_LEFT       chnget  "MOUSE_DOWN_LEFT"
     kOff    init    0
     if trigger(kMOUSE_DOWN_LEFT,0.5,1)==1 then
                 chnset   kOff,"PBend"
     endif
    gkBendRange  chnget  "BendRange"
    gkPchBend    portk   (gkPBend)*gkBendRange, kporttime
endin

instr    2    ;triggered via MIDI
    gkNoteTrig  init     1                ; at the beginning of a new note set note trigger flag to '1'
    inum        notnum                    ; read in midi note number
    givel       veloc    0,1              ; read in midi note velocity
    gknum       =        inum             ; update a global krate variable for note pitch

                                                                                             
    ;============================================================================================================================================================
    if i(gkmonopoly)==0 then                ; if we are *not* in legato mode...
     
     ; METHOD 1: calling sub-instruments using event_1, fractional p1s and turnoff2s. (problematic on windows)   
     ;    event_i    "i",p1+1+(inum*0.001),0,-1,inum        ; call sound producing instr
     ;krel    release                        ; release flag (1 when note is released, 0 otherwise)
     ;if krel==1 then                    ; when note is released...
     ; turnoff2    p1+1+(inum*0.001),4,1            ; turn off the called instrument
     ;endif                            ; end of conditional
     
     ; METHOD 2: using subinstr (problematic on windows and mac) 
     ;a1,a2    subinstr    3,inum
     ;    outs        a1,a2

     ; METHOD 3: all instr code within the same instrument (the safest option on windows and mac, if rather inelegant)
     kporttime    linseg   0,0.001,1        ;portamento time function rises quickly from zero to a held value
     kglisstime   =        kporttime*gkLegTim    ;scale portamento time function with value from GUI knob widget
         
     /* MODULATION */
    krate         randomi  gkVRate-gkVRatRnd,gkVRate+gkVRatRnd,1,1
    kModRise      linseg   0,i(gkVDel)+0.0001, 0, i(gkVRis)+0.0001, 1
    kmod          lfo      gkmod*kModRise,krate,0
     
     kporttime    linseg   0,0.001,1        ;CREATE A FUNCTION  THAT RISES RAPIDLY FROM ZERO TO A FIXED VALUE THAT WILL BE USED FOR PORTAMENTO TIME 
     
     ;------------------------------------------------------------------------------------------------------------
     ;PITCH JITTER (THIS WILL BE USED TO ADD HUMAN-PLAYER REALISM)
     ;------------------------------------------------------------------------------------------------------------
     ;                    AMP             | MIN_FREQ. | MAX_FREQ
     kPitchJit    jitter  0.05*gkjitter*4,     1,         20
         
     ;------------------------------------------------------------------------------------------------------------
     ;AMPLITUDE JITTER (THIS WILL BE USED TO ADD HUMAN-PLAYER REALISM)
     ;------------------------------------------------------------------------------------------------------------
     ;                    AMP            | MIN_FREQ. | MAX_FREQ
     kAmpJit     jitter   0.1*gkjitter*4,     0.2,        1
     kAmpJit     =        kAmpJit+1            ;OFFSET SO IT MODULATES ABOUT '1' INSTEAD OF ABOUT ZERO
     
     knum        =        inum+kPitchJit            ;DERIVE K-RATE NOTE NUMBER VALUE INCORPORATING PITCH BEND, VIBRATO, AND PITCH JITTER    
         
     /* OSCILLATOR */
     kmul        portk    gkmul, kporttime*0.1
     ;kMulEnv    linsegr  0, i(gkMAtt)+0.0001, i(gkMLev), i(gkMDec)+0.0001, i(gkMSus), i(gkMRel)+0.0001, 0
     kMulEnv     expsegr  0.001, i(gkMAtt)+0.0001, i(gkMLev)+0.001, i(gkMDec)+0.0001, i(gkMSus)+0.001, i(gkMRel)+0.0001, 0.001
     kMulEnv     =        kMulEnv + 0.001        ; offset
     kmul        =        kmul+kMulEnv+(kmod*gkToneDep)
     kmul        limit    kmul,0,0.9
     knum        =        knum + gkPchBend + (kmod*gkVibDep)
     ifn         =        ( i(gkwaveform) < 3 ? (gicos+i(gkwaveform)-1) : giwave)
     knum        =        knum+(gkoctave*12)
     asig        gbuzz    (kAmpJit*0.1)*(1+(kmod*gkTremDep*0.9)), cpsmidinn(knum), gknh, gklh, kmul, ifn;gicos+i(gkwaveform)-1
                                                                                                                    
     /* NOISE */
     kNoiseAmp   expcurve kmul,40
     kNoiseAmp   scale    kNoiseAmp,2,0.1
     anoise      gauss    kNoiseAmp*gkNoiseAmp
     anoise      butlp    anoise,gkNoiseDamp
     asig        =        asig * (1+anoise)

     /* LOW CUT / HIGH CUT FILTERS */
     ;FILTER
     if gkLowCutOnOff=1 then
      kLowCut    portk    gkLowCut,kporttime*0.1
      kLowCut    limit    cpsmidinn(knum)*kLowCut,20,sr/2
      ktrig      changed  gkLowPoles
      if ktrig=1 then
       reinit    RESTART_LOWCUT
      endif
      RESTART_LOWCUT:                                    
      asig       clfilt   asig,kLowCut,1,i(gkLowPoles)
      rireturn
     endif
     if gkHighCutOnOff==1 then
      kHighCut   portk    gkHighCut,kporttime*0.1
      kHighCut   limit    cpsmidinn(knum)*kHighCut,20,sr/2
      ktrig      changed  gkHighPoles                                         
      if ktrig=1 then              
       reinit    RESTART_HIGHCUT
      endif
      RESTART_HIGHCUT:
      asig       clfilt   asig,kHighCut,0,i(gkHighPoles)
      rireturn
     endif

     aenv        linsegr  0,i(gkAAtt)+0.0001,i(gkALev),i(gkADec),i(gkASus),i(gkARel),0            ;AMPLITUDE ENVELOPE
     asig        =        asig * aenv
     klevel      portk    gklevel,kporttime*0.1
     kpan        portk    gkpan,kporttime*0.1
     kRvbMix     portk    gkRvbMix,kporttime*0.1
     aL,aR       pan2     asig*klevel,kpan        ;scale amplitude level and create stereo panned signal
                 outch 1, aL*(1-gkRvbSize)
                 outch 2, aR*(1-gkRvbSize) ;SEND AUDIO TO THE OUTPUTS
     gasendL     =        gasendL+aL*kRvbMix
     gasendR     =        gasendR+aR*kRvbMix
    ;============================================================================================================================================================

    
    
     
     
    else                            ;otherwise... (i.e. legato mode)
     ;iactive    active p1+1                ;check to see if there is already a note active...
     iactive    =    i(gkactive)            ;number of active notes of instr 3 (note in release are disregarded)
     if iactive==0 then                    ;...if no notes are active
      event_i    "i",p1+1,0,-1                ;...start a new held note
     endif
    endif
endin

instr    3    ;gbuzz instrument. MIDI notes are directed here.
    kporttime    linseg    0,0.001,1        ;portamento time function rises quickly from zero to a held value
    kglisstime    =    kporttime*gkLegTim    ;scale portamento time function with value from GUI knob widget

    /* MODULATION */
    krate    randomi    gkVRate-gkVRatRnd,gkVRate+gkVRatRnd,1,1
    if gkNoteTrig==1 then
     reinit RESTART_MOD_ENV
    endif
    RESTART_MOD_ENV:
    kModRise    linseg    0,i(gkVDel)+0.0001, 0, i(gkVRis)+0.0001, 1
    kmod    lfo    gkmod*kModRise,krate,0
    rireturn
    gkNoteTrig    =    0            ;reset new-note trigger (in case it was '1')
    
    if i(gkmonopoly)==1 then            ;if we are in legato mode...
     krel    release                    ;sense when  note has been released
     gkactive    =    1-krel            ;if note is in release, gkactive=0, otherwise =1
     knum    SsplinePort    gknum,kglisstime,1,i(gkPortMode)-1
     kactive    active    p1-1          ;...check number of active midi notes (previous instrument)
     if kactive==0 then                 ;if no midi notes are active...
      turnoff                           ;... turn this instrument off
     endif
    else                                ;otherwise... (polyphonic / non-legato mode)
     knum    =       p4                 ;pitch equal to the original note pitch
    endif
    ivel     init    givel
        
    ;------------------------------------------------------------------------------------------------------------
    ;PITCH JITTER (THIS WILL BE USED TO ADD HUMAN-PLAYER-LIKE INSTABILITY)
    ;------------------------------------------------------------------------------------------------------------
    ;                       AMP            	| MIN_FREQ. | MAX_FREQ
    kPitchJit    jitter     0.05*gkjitter*4,     1,         20

    ;------------------------------------------------------------------------------------------------------------
    ;AMPLITUDE JITTER (THIS WILL BE USED TO ADD HUMAN-PLAYER-LIKE INSTABILITY)
    ;------------------------------------------------------------------------------------------------------------
    ;                       AMP            | MIN_FREQ. | MAX_FREQ
    kAmpJit      jitter     0.1*gkjitter*4,     0.2,        1
    kAmpJit      =          kAmpJit+1            ;OFFSET SO IT MODULATES ABOUT '1' INSTEAD OF ABOUT ZERO
    
    knum         =          knum+kPitchJit            ;DERIVE K-RATE NOTE NUMBER VALUE INCORPORATING PITCH BEND, VIBRATO, AND PITCH JITTER    

    /* OSCILLATOR */
    kmul         portk      gkmul, kporttime*0.1
    ;kMulEnv     linsegr    0, i(gkMAtt)+0.0001, i(gkMLev), i(gkMDec)+0.0001, i(gkMSus), i(gkMRel)+0.0001, 0
    kMulEnv      expsegr    0.001, i(gkMAtt)+0.0001, i(gkMLev)+0.001, i(gkMDec)+0.0001, i(gkMSus)+0.001, i(gkMRel)+0.0001, 0.001
    kMulEnv      =          kMulEnv + 0.001        ; offset
    kmul         =          kmul+kMulEnv+(kmod*gkToneDep)
    kmul         limit      kmul,0,0.9
    knum         =          knum + gkPchBend + (kmod*gkVibDep)
    ifn          =          ( i(gkwaveform) < 3 ? (gicos+i(gkwaveform)-1) : giwave)
    asig         gbuzz      (kAmpJit*0.1)*(1+(kmod*gkTremDep*0.9)), cpsmidinn(knum+(gkoctave*12)), gknh, gklh, kmul, ifn;gicos+i(gkwaveform)-1
    
    /* NOISE */
    kNoiseAmp    expcurve   kmul,40
    kNoiseAmp    scale      kNoiseAmp,2,0.1
    anoise       gauss      kNoiseAmp*gkNoiseAmp                                                                      
    anoise       butlp      anoise,gkNoiseDamp
    asig         =          asig * (1+anoise)
    
    /* LOW CUT / HIGH CUT FILTERS */
    ;FILTER
    if gkLowCutOnOff=1 then
     kLowCut     portk      gkLowCut,kporttime*0.1
     kLowCut     limit      cpsmidinn(knum)*kLowCut,20,sr/2
     ktrig       changed    gkLowPoles
     if ktrig=1 then
      reinit    RESTART_LOWCUT
     endif
     RESTART_LOWCUT:
     asig         clfilt     asig,kLowCut,1,i(gkLowPoles)
    endif
    if gkHighCutOnOff==1 then
     kHighCut     portk     gkHighCut,kporttime*0.1
     kHighCut     limit     cpsmidinn(knum)*kHighCut,20,sr/2
     ktrig        changed   gkHighPoles
     if ktrig=1 then              
      reinit    RESTART_HIGHCUT
     endif
     RESTART_HIGHCUT:
     asig          clfilt   asig,kHighCut,0,i(gkHighPoles)
     rireturn
    endif
            
    aenv           linsegr  0,i(gkAAtt)+0.0001,i(gkALev),i(gkADec),i(gkASus),i(gkARel),0            ;AMPLITUDE ENVELOPE
    asig           =        asig * aenv
    klevel         portk    gklevel,kporttime*0.1
    kpan           portk    gkpan,kporttime*0.1
    kRvbMix        portk    gkRvbMix,kporttime*0.1
    aL,aR          pan2     asig*klevel,kpan        ;scale amplitude level and create stereo panned signal
                   outch 1, aL*(1-gkRvbSize)
                   outch 2, aR*(1-gkRvbSize) ;SEND AUDIO TO THE OUTPUTS
    gasendL        =        gasendL+aL*kRvbMix
    gasendR        =        gasendR+aR*kRvbMix
endin



instr    5    ;reverb
    if gkRvbMix==0 kgoto SKIP_REVERB
    aL,aR    reverbsc    gasendL,gasendR,gkRvbSize,12000
        outch 1, aL
        outch 2, aR
        clear        gasendL,gasendR
    SKIP_REVERB:
endin


</CsInstruments>

<CsScore>
i 1 0 3600            ; read widgets
i 5 0 3600            ; reverb
f 0 3600
</CsScore>

</CsoundSynthesizer>
