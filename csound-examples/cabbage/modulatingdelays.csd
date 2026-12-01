<CsoundSynthesizer>

<CsOptions>
-n -d
</CsOptions>

<CsInstruments>
; Modulating Delays — Cabbage examples (Iain McCurdy): Effects/Time/ModulatingDelays.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; ; apeCsound: no changes
; 
; /* Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; Modulating Delays -  randomly modulating delays
; 
; ; GATE (for gating the incoming signal)
; ; On Thrsh / Off Thrsh    -    thresholds at which the gate will open and close
; ; Rise Time        -    time it takes for the gate to ramp open
; ; Rel Time        -    time it takes for the gate to ramp closed
; 
; ; SETUP
; ; Pan Width        -    extent of the random panning effect (0 = all layers centred)
; ; Spread        -    spread of the delay times of the different layers (if only 1 layer is active this control isn't really useful)
; ;                 if 'spread' is zero, all layers' delay time modulated between  'Min Time' and 'Max Time'
; ; Layers        -    Number of layers of modulating delays
; 
; ; REVERB - there is a reverb effect within the each delay buffer
; ; Amount        -    amount of reverb signal added to the output of the delay buffer - within the delay buffer -, this will therefore be mixed into the feedback signal and fed back into to reverb also
; ; Time            -    reverb time
; ; Damping        -    damping of high frequencies within the delay effect
; ; ** CAUTION MUST BE TAKEN WHEN USING HIGH LEVELS OF DELAY FEEDBACK WITH A HIGH REVERB AMOUNT AS OVERLOADING CAN QUICKLY OCCUR **
; 
; ; OUTPUT
; ; Dry            -    level control for the dry (post gate) signal
; ; Wet            -    level control for the wet (delayed) signal
; 
; ; SLIDERS
; ; Min Time        -    Minimum delay time in the delay time random modulation
; ; Max Time        -    Maximum delay time in the delay time random modulation
; ; Min Rate        -    Minimum rate in the random modulation
; ; Max Rate        -    Maximum rate in the random modulation
; ; Min F.back        -    Minimum feedback value in the modulation of delay feedback values
; ; Max F.back        -    Maximum feedback value in the modulation of delay feedback values
; ; Min Tone        -    Minimum cutoff frequency in a randomly modulting low-pass filter within each delay buffer
; ; Max Tone        -    Maximum cutoff frequency in a randomly modulting low-pass filter within each delay buffer
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

; sr is set by host
ksmps = 16
nchnls = 2
0dbfs=1


; ---- parameters (were GUI controls): automatable in the node ----
chn_k "GateActive", 1, 1, 1, 0, 1   ; Gate On/Off
chn_k "OnThreshold", 1, 2, 0.05, 0, 1   ; On Thrsh.
chn_k "OffThreshold", 1, 2, 0.01, 0, 1   ; Off Thrsh.
chn_k "RiseTime", 1, 2, 1, 0, 10   ; Rise Time
chn_k "RelTime", 1, 2, 0.01, 0, 10   ; Rel.Time
chn_k "width", 1, 2, 0.5, 0, 0.5   ; Pan Width
chn_k "spread", 1, 2, 1, 0, 4   ; Spread
chn_k "layers", 1, 1, 8, 1, 22   ; Layers
chn_k "RvbAmt", 1, 2, 0.06, 0, 0.2   ; Amount
chn_k "RvbTime", 1, 2, 7, 0.01, 10   ; Time
chn_k "damping", 1, 2, 0.5, 0, 1   ; Damping
chn_k "dry", 1, 2, 0, 0, 4   ; Dry
; @group More
chn_k "wet", 1, 2, 1, 0, 4   ; Wet
chn_k "MinTime", 1, 2, 0.131, 0.001, 10   ; Time min
chn_k "MaxTime", 1, 2, 0.9, 0.001, 10   ; Time max
chn_k "MinRate", 1, 2, 0.1, 0.001, 10   ; Rate min
chn_k "MaxRate", 1, 2, 0.2, 0.001, 10   ; Rate max
chn_k "MinFB", 1, 2, 0.95, 0, 0.999   ; F.back min
chn_k "MaxFB", 1, 2, 0.975, 0, 0.999   ; F.back max
chn_k "MinTone", 1, 2, 11, 4, 14   ; Tone min
chn_k "MaxTone", 1, 2, 14, 4, 14   ; Tone max

opcode    DelayIteration,aa,aakkkkkkkkkkkKiii
 aL,aR,kMinTime,kMaxTime,kMinRate,kMaxRate,kMinFB,kMaxFB,kwidth,kMinTone,kMaxTone,kRvbAmt,kRvbTime,kdamping,ispread,icount,ilayers    xin

 kdel        rspline    kMinTime,kMaxTime,kMinRate,kMaxRate
 kdel        limit    kdel,0.001,10
 adel        interp    kdel
 kFB        rspline    kMinFB,kMaxFB,kMinRate,kMaxRate
 kFB        limit    kFB,0,1
 
 iMaxDel    =    10
 iws        =    4
 aout1, aout2    init    0

 ktone        rspline    kMinTone, kMaxTone,kMinRate,kMaxRate
 ktone        =    cpsoct(ktone)
 
 idelOS        random    0,ispread
  
 abuf        delayr    iMaxDel+idelOS
 aout1        deltap3    adel+idelOS
 arvb         nreverb aout1, kRvbTime, kdamping
 aout1        =    aout1 + arvb*kRvbAmt
 aout1        dcblock2    aout1
 aout1        tone    aout1,ktone
         delayw    aL + aout1*kFB
         
 abuf        delayr    iMaxDel+idelOS
 aout2        deltap3    adel+idelOS
 arvb         nreverb aout2, kRvbTime, kdamping
 aout2        =    aout2 + arvb*kRvbAmt
 aout2        dcblock2    aout2
 aout2        tone    aout2,ktone
         delayw    aR + aout2*kFB

 kpan        rspline    0.5-kwidth,0.5+kwidth,kMinRate,kMaxRate
 kpan        limit    kpan,0,1
 apan        interp    kpan
 aout1        =    aout1*(1-apan)
 aout2        =    aout2*(apan)
 amix1,amix2    init    0
 
 amix1    =    0
 amix2    =    0
 
 if icount<ilayers then
  amix1,amix2    DelayIteration    aL,aR,kMinTime,kMaxTime,kMinRate,kMaxRate,kMinFB,kMaxFB,kwidth,kMinTone,kMaxTone,kRvbAmt,kRvbTime,kdamping,ispread,icount+1,ilayers
 endif
 
        xout    aout1+amix1, aout2+amix2
endop

opcode    SwitchPort, k, kki
    kin,kupport,idnport    xin
    kold            init    0
    kporttime        =    (kin < kold ? idnport : kupport)
    kout            portk    kin, kporttime
    kold            =    kout
                xout    kout
endop


instr    1
 kporttime    linseg    0,0.001,1
 aL inch 1
 aR inch 2
 ;aL,aR    diskin2    "Synthpad.wav",1,0,1
 ;aL    diskin2    "loop.wav",1,0,1
 ;aR    =    aL
 
 kMinTime    chnget    "MinTime"
 kMaxTime    chnget    "MaxTime"
 kMinTime    portk    kMinTime,kMinTime            
 kMaxTime    portk    kMaxTime,kMaxTime            
 kspread    chnget    "spread"
 kMinRate    chnget    "MinRate"
 kMaxRate    chnget    "MaxRate"
 kMinFB        chnget    "MinFB"
 kMaxFB        chnget    "MaxFB"
 kwidth        chnget    "width"
 kMinTone    chnget    "MinTone"
 kMaxTone    chnget    "MaxTone"
 kres        chnget    "res"
 klayers    chnget    "layers"
 klayers    init    1
 
 kdry        chnget    "dry"
 kwet        chnget    "wet"
 kGateActive    chnget    "GateActive"
 kOnThreshold    chnget    "OnThreshold"
 kOffThreshold    chnget    "OffThreshold"
 kRiseTime    chnget    "RiseTime"
 kRelTime    chnget    "RelTime"

 kRvbAmt    chnget    "RvbAmt"
 kRvbTime    chnget    "RvbTime"
 kdamping    chnget    "damping"
 
 /* GATE */
 if kGateActive=1 then
  krms    rms    (aL+aR)*0.5
  kthreshold    init    i(kOnThreshold)
  kon    =    1
  koff    =    0
  if krms>kthreshold then
   kgate    =    1
   kthreshold    =    kOnThreshold
           chnset    koff,"gating"
  else
   kgate    =    0
   kthreshold    =    kOffThreshold
           chnset    kon,"gating"
  endif    
  kgate    SwitchPort    kgate,kRiseTime,0.1
  kgate    expcurve    kgate,8
  agate    interp    kgate
  aL    =    aL * agate
  aR    =    aR * agate
 endif
 ktrig    trigger    kGateActive,0.5,1
 if ktrig=1 then
  chnset    koff,"gating"
 endif


 /* REINITIALISING */
 ktrig    changed    klayers,kspread
 if ktrig=1 then
  reinit UPDATE
 endif
 UPDATE:
 
 /* CALL THE UDO */
 aout1,aout2    DelayIteration    aL,aR,kMinTime,kMaxTime,kMinRate,kMaxRate,kMinFB,kMaxFB,kwidth,kMinTone,kMaxTone,kRvbAmt,kRvbTime,kdamping,i(kspread),1,i(klayers)
 rireturn

         outch 1, (aout1 * kwet) + (aL * kdry), 2, (aout2 * kwet) + (aR * kdry)
endin

</CsInstruments>  

<CsScore>
i 1 0 360000
</CsScore>

</CsoundSynthesizer>
