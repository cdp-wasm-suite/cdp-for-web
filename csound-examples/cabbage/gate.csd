<CsoundSynthesizer>

<CsOptions>
-dm0 -n
</CsOptions>

<CsInstruments>
; Gate — Cabbage examples (Iain McCurdy): Effects/Dynamics/Gate.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; ; apeCsound: groupbox/plant -> groups
; 
; /* Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; Gate.csd
; ; Written by Iain McCurdy, 2015.
; 
; ; Two 'Processing Configutions' are available:
; ;  'Stereo Mixed'       -   the two input channels are mixed before being sent to a single envelope follower.
; ;                   Subsequent processing (gating filtering) is still carried out on the stereo input, just the gate open/closed control data will be the same on both channels
; ;  'Stereo Separate'        -   the two input channels are sent to independent envelope followers.
; ;                   Therefore gate open/closed control data for the two channels can differ.
; ; Right Channel Sidechain   -   In this mode, the gate is triggered by the signal received in the right channel but the gated signal is the left channel
; 
; ; Input signal is sent to an envelope follower and a gate state (open/closed) is assessed according to user defined thresholds.
; ; Independent thresholds and time durations can be defined for gate opening and closing.
; 
; ; Pre-filter filters the input signal through a highpass filter and lowpass filter in series.
; ; (Note this is only the signal sent into the envelope follower and the signal sent to the actual gate and the then the output is unfiltered.)
; ; This feature can be used to fine tune gate opening for particular frequency bands.
; ; E.G. Opening for a voice singing but not for low frequency rumble picked up through the microphone stand.
; 
; ; The 'Filter Gate' can gate the signal using a lowpass filter (either 12 dB/oct or 24 dB/oct).
; ; The user sets the 'Min.' (gate closed) and 'Max.' (gate open) cutoff values for the filter (in oct format)
; 
; ; 'Atten.' sets the amount of amplitude attenuation to be applied.
; ; 'Delay' delays the audio (after envelope following but before gating is applied)
; ;   This can be used to recover the attack of a sound, particularly if the attack time of the gate is long.
; ;   If delay time is zero then the delay is completely bypassed.
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

;sr is set by host
ksmps   =   32
nchnls  =   2
0dbfs   =   1

; Author: Iain McCurdy (2015)

; ---- parameters (were GUI controls): automatable in the node ----
; @group Processing Configuration
chn_k "InputMode", 1, 1, 1, 1, 3   ; 1 Stereo Mixed · 2 Stereo Separate · 3 Right Channel Side Chain
; @group On Threshold
chn_k "OnThresh", 1, 2, 0.01, 0, 0.1   ; Level
chn_k "AttTime", 1, 2, 0.04, 0, 0.3   ; Time
; @group Off Threshold
chn_k "OffThresh", 1, 2, 0.007, 0, 0.1   ; Level
chn_k "RelTime", 1, 2, 0.03, 0, 0.3   ; Time
; @group Highpass / Lowpass
chn_k "PreFiltOnOff", 1, 1, 0, 0, 1   ; Pre-Filter
chn_k "HPF", 1, 2, 200, 20, 20000   ; min
chn_k "LPF", 1, 2, 12000, 20, 20000   ; max
; @group Filter Gate
chn_k "FilterGate", 1, 1, 1, 1, 3   ; 1 Bypass · 2 12 dB/Oct · 3 24 dB/Oct
chn_k "FiltGateMin", 1, 2, 2, 2, 14   ; Min
chn_k "FiltGateMax", 1, 2, 14, 2, 14   ; Max
; @group Master
chn_k "Atten", 1, 2, 90, 0, 90   ; Atten.
chn_k "DelTim", 1, 2, 0, 0, 0.1   ; Delay
chn_k "Gain", 1, 2, 1, 0, 2   ; Gain

opcode  SwitchPort, k, kkk
    kin, kupport, kdnport   xin
    kold        init        0
    kporttime   =           (kin < kold ? kdnport : kupport)
    kout        portk       kin, kporttime
    kold        =           kout
                xout        kout
endop

instr   1
 /* READ IN WIDGETS */
 kOnThresh      chnget      "OnThresh"
 kOffThresh     chnget      "OffThresh"
 kAttTime       chnget      "AttTime"
 kRelTime       chnget      "RelTime"
 kAtten         chnget      "Atten"
 kGain          chnget      "Gain"
 kFilterGate    chnget      "FilterGate"
 kFiltGateMin   chnget      "FiltGateMin"
 kFiltGateMax   chnget      "FiltGateMax"
 kInputMode     chnget      "InputMode"
 kHPF           chnget      "HPF"
 kLPF           chnget      "LPF"
 kPreFiltOnOff  chnget      "PreFiltOnOff"
 kDelTim        chnget      "DelTim"

 kporttime      linseg      0, 0.001, 0.05        ;
 kGain          portk       kGain, kporttime

 /* INPUT */
 ;aL,aR          diskin2    "029_HPF.wav",1,0,1 ; use diskin for testing
 aL inch 1
 aR inch 2

 /* SHOW OR HIDE PRE-FILTER SLIDERS */
 if changed(kPreFiltOnOff)==1 then
  if kPreFiltOnOff==1 then
                chnset      "visible(1)","Filter"
                chnset      "visible(1)","FilterL"
  else
                chnset      "visible(0)","Filter"
                chnset      "visible(0)","FilterL"
  endif
 endif

 /* STEREO MIX MODE */
 if kInputMode==1 then

  aInSig        sum         aL, aR                   ; mix left and right inputs

  if kPreFiltOnOff==1 then                           ; if pre-filter switch is on...
   aInSig       buthp       aInSig, kHPF             ; highpass filter
   aInSig       buthp       aInSig, kHPF             ; and again to steepen slope
   aInSig       butlp       aInSig, kLPF             ; lowpass filter
   aInSig       butlp       aInSig, kLPF             ; and again to steepen slope
  endif

  kRMS          rms         aInSig                   ; scan rms of input signal

  /* OPEN AND CLOSE GATE*/
  kGate         init        1
  if kRMS < kOffThresh && kGate ==1 then
   kGate        =           0
  elseif kRMS >= kOnThresh && kGate == 0 then
   kGate        =           1
  endif

  /* TURN GATE STATUS INDICATORS ON AND OFF */
  if changed(kGate)==1 then
                chnset      1 - kGate, "GateIndicCl"
                chnset      kGate, "GateIndicOp"
  endif

  /* SMOOTH GATE OPENING AND CLOSING (CALL UDO) */
  kGateD        SwitchPort  kGate, kAttTime, kRelTime   ; smooth opening and closing

  /* AMPLITUDE GATE */
  kGateDA   scale   kGateD,1,ampdb(-kAtten) ; modify gating function according to user defined attenuation setting
  aGate interp  kGateDA                     ; create an arate version (smoother)

  /* DELAY */
  if kDelTim>0 then
   aL           vdelay      aL, kDelTim*1000, 100
   aR           vdelay      aR, kDelTim*1000, 100
  endif

  /* APPLY GATE */
  aL            *=          aGate
  aR            *=          aGate

  /* FILTER GATE */
  if kFilterGate>1 then
   kcfoct       scale       kGateD,kFiltGateMax,kFiltGateMin
   acf          interp      cpsoct(kcfoct)
   if kFilterGate==2 then
    aL          tone        aL, acf
    aR          tone        aR, acf
   else
    aL          butlp       aL, acf
    aR          butlp       aR, acf
   endif
  endif

 /* STEREO SEPARATE MODE */
 elseif kInputMode==2 then

 aInSigL        =           aL
 aInSigR        =           aR

  if kPreFiltOnOff==1 then
   aInSigL      buthp       aInSigL,kHPF
   aInSigL      buthp       aInSigL,kHPF
   aInSigL      butlp       aInSigL,kLPF
   aInSigL      butlp       aInSigL,kLPF
   aInSigR      buthp       aInSigR,kHPF
   aInSigR      buthp       aInSigR,kHPF
   aInSigR      butlp       aInSigR,kLPF
   aInSigR      butlp       aInSigR,kLPF
  endif


  kRMSL rms aInSigL*2
  kRMSR rms aInSigR*2

  kGateL,kGateR init    1

  if kRMSL < kOffThresh && kGateL ==1 then
   kGateL       =           0
  elseif kRMSL >= kOnThresh && kGateL == 0 then
   kGateL       =           1
  endif

  if kRMSR < kOffThresh && kGateR ==1 then
   kGateR       =           0
  elseif kRMSR >= kOnThresh && kGateR == 0 then
   kGateR       =           1
  endif

  if changed(kGateL)==1 then
                chnset       1 - kGateL, "GateIndicCl"
                chnset       kGateL, "GateIndicOp"
  endif

  kGateDL       SwitchPort   kGateL, kAttTime, kRelTime  ; smooth opening and closing
  kGateDR       SwitchPort   kGateR, kAttTime, kRelTime  ; smooth opening and closing

  kGateDAL      scale        kGateDL, 1, ampdb(-kAtten)
  kGateDAR      scale        kGateDR, 1, ampdb(-kAtten)

  aGateL        interp       kGateDAL
  aGateR        interp       kGateDAR

  /* DELAY */
  if kDelTim>0 then
   aL           vdelay       aL, kDelTim * 1000, 100
   aR           vdelay       aR, kDelTim * 1000, 100
  endif

  /* APPLY GATE */
  aL            *=           aGateL
  aR            *=           aGateR

  if kFilterGate>1 then
   kcfoctL      scale        kGateDL, kFiltGateMax, kFiltGateMin
   kcfoctR      scale        kGateDR, kFiltGateMax, kFiltGateMin
   acfL         interp       cpsoct(kcfoctL)
   acfR         interp       cpsoct(kcfoctR)
   if kFilterGate==2 then
    aL          tone         aL, acfL
    aR          tone         aR, acfR
   else
    aL          butlp        aL, acfL
    aR          butlp        aR, acfR
   endif
  endif

 ; Right Channel Side Chain
 else

  if kPreFiltOnOff==1 then                               ; if pre-filter switch is on...
   aR           buthp        aR, kHPF                    ; highpass filter
   aR           buthp        aR, kHPF                    ; and again to steepen slope
   aR           butlp        aR, kLPF                    ; lowpass filter
   aR           butlp        aR, kLPF                    ; and again to steepen slope
  endif


  kRMS          rms          aR                          ; scan rms of input signal

  /* OPEN AND CLOSE GATE*/
  kGate         init         1
  if kRMS < kOffThresh && kGate ==1 then
   kGate        =            0
  elseif kRMS >= kOnThresh && kGate == 0 then
   kGate        =            1
  endif

  /* TURN GATE STATUS INDICATORS ON AND OFF */
  if changed(kGate)==1 then
                chnset       1 - kGate, "GateIndicCl"
                chnset       kGate, "GateIndicOp"
  endif

  /* SMOOTH GATE OPENING AND CLOSING (CALL UDO) */
  kGateD        SwitchPort   kGate, kAttTime, kRelTime   ; smooth opening and closing

  /* AMPLITUDE GATE */
  kGateDA       scale        kGateD,1,ampdb(-kAtten)     ; modify gating function according to user defined attenuation setting
  aGate         interp       kGateDA                     ; create an arate version (smoother)

  /* DELAY */
  if kDelTim>0 then
   aL           vdelay       aL, kDelTim*1000, 100
  endif

  /* APPLY GATE */
  aL            *=           aGate

  /* FILTER GATE */
  if kFilterGate>1 then
   kcfoct       scale        kGateD, kFiltGateMax, kFiltGateMin
   acf          interp       cpsoct(kcfoct)
   if kFilterGate==2 then
    aL          tone         aL, acf
   else
    aL          butlp        aL, acf
   endif
  endif
  aR            =            aL

 endif
                outch 1, aL * kGain, 2, aR * kGain

endin

</CsInstruments>

<CsScore>
i 1 0 [3600*24*7]
</CsScore>

</CsoundSynthesizer>
