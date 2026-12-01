<CsoundSynthesizer>

<CsOptions>
-d -n -+rtmidi=NULL -M0
</CsOptions>

<CsInstruments>
; Frequency Shifter — Cabbage examples (Iain McCurdy): Effects/Spectral/FrequencyShifter.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; FrequencyShifter.csd
; ; Iain McCurdy, 2013.
; ;
; ; Frequency shifting using the hilbert filter
; ;
; ; CONTROLS
; ; --------
; ; Input            --    Choose audio input: Live, sine tone or pink noise
; ; Polarity        --    3 options: 'Positive' = multiply 'Freq.' by 1, 'Negative' = multiply 'Freq.' by -1, 'Dual' = sum of 'Positive' and 'Negative' outputs
; ; Mix            --    Dry/Wet mix control
; ; Freq.            --    Principle frequency of the shifting frequency (before modulation by other controls)
; ; Mult.            --    multipler of shifting frequency. Can be useful for finer control of shifting frequency around zero.
; ; Feedback        --    Amount of frequency shifter that is fed back into its input
; ; Level            --    Output level
; ; Dual Mono / Stereo    --    'Dual Mono' = both channels treated in the same way. 'Stereo' = right channel 180 degrees out of phase with respect to the left
; ;                 Stereo mode most apparent if shifting frequency is close to zero
; ; zero freq        --    set 'Freq.' to zero
; ;  [LFO~]
; ; Modulate Frequency    --    Switch to activate LFO modulation  of shifting frequency
; ; Shape            --    Shape of the LFO: sine / triangle / square / random sample and hold / random splines
; ; Rate            --    Rate of LFO (in hertz)
; ; Min            --    Minimum frequency of the LFO modulation
; ; Max            --    Maximum frequency of the LFO modulation
; ; Pan Mod            --    Amount of panning modulation (strictly speaking, stereo balance modulation). Rate of modulation governed also by 'Rate'
; ; Sync LFO        --    Restart LFO. Can be useful if 'random spline' modulation becomes 'stuck' at a low frequency
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

; sr is set by host
ksmps     =     32
nchnls     =     2
0dbfs     =     1

;Iain McCurdy, 2012
;http://iainmccurdy.org/csound.html
;Frequency shifter effect based around the hilbert filter.

gisine        ftgen    0,0,4096,10,1            ;A SINE WAVE SHAPE
gicos        ftgen    0,0,4096,11,1            ;A COSINE WAVE SHAPE
gishapes    ftgen    0,0,8,-2,0,1,2,4,5

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "input", 1, 1, 1, 1, 3   ; 1 Live · 2 Tone · 3 Noise
chn_k "polarity", 1, 1, 1, 1, 3   ; 1 Positive · 2 Negative · 3 Dual
chn_k "mix", 1, 2, 0.5, 0, 1   ; Mix
chn_k "freq", 1, 2, -50, -4000, 4000   ; Freq.
chn_k "mult", 1, 2, 0.1, -1, 1   ; Mult.
chn_k "port", 1, 2, 0.1, 0, 30   ; Port.
chn_k "fback", 1, 2, 0.6, 0, 0.75   ; Feedback
chn_k "level", 1, 2, 1, 0, 1   ; Level
chn_k "Zerofreq", 1, 1, 0, 0, 1   ; Zero Freq
chn_k "ModOnOff", 1, 1, 0, 0, 1   ; LFO Modulate Freq.
chn_k "LFOShape", 1, 1, 7, 1, 7   ; 1 Sine · 2 Triangle · 3 Square · 4 Saw Up · 5 Saw Down · 6 Rand.S&H…
chn_k "LFORate", 1, 2, 1.5, 0, 30   ; Rate
chn_k "LFOMin", 1, 2, -600, -2000, 2000   ; Min
chn_k "LFOMax", 1, 2, 600, -2000, 2000   ; Max
chn_k "PanSpread", 1, 2, 1, 0, 1   ; Pan Mod.
chn_k "SyncLFO", 1, 1, 0, 0, 1   ; Sync LFO

opcode    FreqShifter,a,akkki
    adry,kmix,kfshift,kfback,ifn    xin            ;READ IN INPUT ARGUMENTS
    kWet    limit    kmix*2,0,1
    kDry    limit    (1-kmix)*2,0,1
    aFS    init    0                    ;INITILISE FEEDBACK SIGNAL (FOR FIRST K-PASS)
    ain    =    adry + (aFS * kfback)            ;ADD FEEDBACK SIGNAL TO INPUT (AMOUNT OF FEEDBACK CONTROLLED BY 'Feedback Gain' SLIDER)
    areal, aimag hilbert ain                ;HILBERT OPCODE OUTPUTS TWO PHASE SHIFTED SIGNALS, EACH 90 OUT OF PHASE WITH EACH OTHER
    ;QUADRATURE OSCILLATORS. I.E. 90 OUT OF PHASE WITH RESPECT TO EACH OTHER
    ;OUTUTS    OPCODE    AMPLITUDE | FREQ. | FUNCTION_TABLE | INITIAL_PHASE (OPTIONAL;DEFAULTS TO ZERO)
    asin     oscili       1,    kfshift,     ifn,           0
    acos     oscili       1,    kfshift,     ifn,           0.25    
    ;RING MODULATE EACH SIGNAL USING THE QUADRATURE OSCILLATORS AS MODULATORS
    amod1    =        areal * acos
    amod2    =        aimag * asin    
    ;UPSHIFTING OUTPUT
    aFS    = (amod1 - amod2)
    aout    sum    aFS*kWet, adry*kDry        ;CREATE WET/DRY MIX
        xout    aout                ;SEND AUDIO BACK TO CALLER INSTRUMENT
endop


opcode    CabbageRadio2,k,SS            ; change opcode name and number is string variable inputs
S1,S2    xin                    ; add string inputs for the required number of inputs 
kon        =    0
koff        =    0
ksum        =    0
ktrigsum    =    0
#define READ_CHANGES(NAME)    #
k$NAME    chnget    $NAME
ksum    =    ksum + k$NAME
kon$NAME    trigger    k$NAME,0.5,0
ktrigsum    =    ktrigsum + kon$NAME#

#define WRITE_CHANGES(NAME'COUNT)    #
if kon$NAME!=1 then
 chnset    koff,$NAME
else
 kval    =    $COUNT
endif#

 $READ_CHANGES(S1) 
 $READ_CHANGES(S2)                ; add macro expansions for the required number of radio buttons

if ktrigsum>0 then

 $WRITE_CHANGES(S1'1)
 $WRITE_CHANGES(S2'2)                ; add macro expansions for the required number of radio buttons

endif

kval    =    (ksum=0?0:kval)
    xout    kval
endop


instr    1
kporttime    linseg    0,0.001,1
koff    =    0
kmix        chnget    "mix"            ; read input widgets
kfreq        chnget    "freq"
kmult        chnget    "mult"
kport        chnget    "port"
kfshift        portk    kfreq*kmult,kporttime*kport
kfback        chnget    "fback"
klevel        chnget    "level"
kpolarity    chnget    "polarity"
kStereoMode    CabbageRadio2    "r1","r2"    ; call UDO
kZeroFreq    chnget    "Zerofreq"
ktrig changed    kZeroFreq
if ktrig=1 then
 chnset    koff,"freq"
endif
kModOnOff    chnget    "ModOnOff"    
kLFOShape        chnget    "LFOShape"            
kLFORate         chnget    "LFORate"             
kLFOMin          chnget    "LFOMin"              
kLFOMax          chnget    "LFOMax"              
kPanSpread    chnget    "PanSpread"        
kSyncLFO    chnget    "SyncLFO"


/* INPUT */
kinput        chnget    "input"
if kinput=1 then
 a1 inch 1
 a2 inch 2
elseif kinput=2 then
 a1    oscils    0.2, 300, 0
 a2    =    a1
else
 a1    pinkish    0.2
 a2    pinkish    0.2
endif



/* LFO */
if kModOnOff=1 then
 ktrig    changed    kLFOShape,kSyncLFO
 if ktrig==1 then
  reinit RESTART_LFO
 endif
 RESTART_LFO:
 if i(kLFOShape)=6 then
  kLFOFreq    randomh    kLFOMin,kLFOMax,kLFORate
 elseif i(kLFOShape)=7 then                ; random spline
  ;kLFOFreq    randomi    kLFOMin,kLFOMax,kLFORate,1
  ;kLFOFreq    portk    kLFOFreq,1/kLFORate
  kLFOFreq    rspline    kLFOMin,kLFOMax,kLFORate,kLFORate*2
 else
  ishape    table    i(kLFOShape)-1,gishapes
  kLFOFreq    lfo    1,kLFORate,ishape
  kLFOFreq    scale    (kLFOFreq*0.5)+0.5,kLFOMin,kLFOMax
 endif
 rireturn
endif

 
 
kfshift    =    kfshift+kLFOFreq

/* FREQUENCY SHIFTERS */
ktrig    changed    kStereoMode
if ktrig=1 then
 reinit RESTART_FREQUENCY_SHIFTERS
endif
RESTART_FREQUENCY_SHIFTERS:
if kpolarity=1 then                        ; polarity is positive...
 a1    FreqShifter    a1,kmix,kfshift,kfback,gisine    
 if i(kStereoMode)=2 then
  a2    FreqShifter    a2,kmix,kfshift,kfback,gicos    ; cosine version
 else
  a2    FreqShifter    a2,kmix,kfshift,kfback,gisine    
 endif 
elseif kpolarity=2 then                        ; polarity is negative...
 a1    FreqShifter    a1,kmix,-kfshift,kfback,gisine    
 if i(kStereoMode)=2 then
  a2    FreqShifter    a2,kmix,-kfshift,kfback,gicos    ; cosine version
 else
  a2    FreqShifter    a2,kmix,-kfshift,kfback,gisine    
 endif
else                                ; polarity is dual...
 aa    FreqShifter    a1,kmix,kfshift,kfback,gisine    ; positive
 if i(kStereoMode)=2 then
  ab    FreqShifter    a2,kmix,kfshift,kfback,gicos    ; cosine version
 else
  ab    FreqShifter    a2,kmix,kfshift,kfback,gisine    
 endif 
 ac    FreqShifter    a1,kmix,-kfshift,kfback,gisine    ; negative
 if i(kStereoMode)=2 then
  ad    FreqShifter    a2,kmix,-kfshift,kfback,gicos    ; cosine version
 else
  ad    FreqShifter    a2,kmix,-kfshift,kfback,gisine    
 endif
rireturn

 a1    =        (aa+ac)*0.5                ; sum positive and negative and attenuate
 a2    =        (ab+ad)*0.5
endif


/* PANNING */
if kModOnOff=1 then
 kpan    randomi    0.5-(kPanSpread*0.5),0.5+(kPanSpread*0.5),kLFORate,1
 kpan    portk    kpan,1/kLFORate
 a1  =     a1 * sin(kpan*$M_PI_2)
 a2  =     a2 * cos(kpan*$M_PI_2)
 ;a1    =    a1*kpan
 ;a2    =    a2*(1-kpan)
endif



a1    =    a1 * klevel                    ; scale using level control
a2    =    a2 * klevel
    outch 1, a1
    outch 2, a2
endin

</CsInstruments>
<CsScore>
i 1 0 [60*60*24*7]
</CsScore>
</CsoundSynthesizer>
