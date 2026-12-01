<CsoundSynthesizer>

<CsOptions>
-dm0 -n
</CsOptions>

<CsInstruments>
; Bounce Delay — Cabbage examples (Iain McCurdy): Effects/Time/BounceDelay.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; ; apeCsound: CHECK: gentable (display only); groupbox/plant -> groups
; 
; /* Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; BounceDelay.csd
; ; Written by Iain McCurdy, 2015,2021
; 
; ; Creates layers of delays, their delay times mathematically related so as to create the impression of sounds bouncing and coming to rest (and other sound effects).
; ; The gesture can be further shaped by applying progessive amounts of amplitude reduction, lowpass filtering and highpass filtering.
; 
; ; Total time  -    total time of the 'bounce' gesture / the length of the longest delay (0 to 6 seconds).
; ; Number      -    number of delays (1 to 128)
; ; Time Curve  -    amount of progressive time warping of the delays:
; ;                  If 'Warp' = 0 then delays are uniformly spaced
; ;                  If 'Warp' < 0 then delays are progressively more narrowly spaced (the typical 'bounce' structure)
; ;                  If 'Warp' > 0 then delays are progressively more widely spaced (a reverse 'bounce' structure)
; ; Amp.Curve   -    Delay by delay amplitude shaping
; ;                  If 'Amp.Curve' = 0, no shaping is applied.
; ;                  If 'Amp.Curve' < 0, amplitudes are progressively attenuated. The more negative this value is, the more rapidly amplitudes are reduced / the steeper the slope of the curve.
; ;                  If 'Amp.Curve' > 0, amplitudes are progressively increased (starting at silence). The larger this value is, the more rapidly amplitudes are increased / the steeper the slope of the curve.
; ; Mix         -    Dry/wet mix.
; ; Level       -    Output level
; 
; ; Lowpass Filter
; ; --------------
; ; LPF Curve    -    Delay by delay lowpass filtering. Curve shaping operates in a similar fashion to 'Amp.Curve'
; ; LFO Mode     -    Bypass, 6dB/oct, 12dB/oct
; 
; ; Highpass Filter
; ; --------------
; ; HPF Curve    -    Delay by delay highpass filtering. Curve shaping operates in a similar fashion to 'Amp.Curve'
; ; HFO Mode     -    Bypass, 6dB/oct, 12dB/oct
; 
; ; Note that the dry signal is included in amplitude and filtering shaping so depending on the three curve settings it may be filtered or even attenuated completely.
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

; sr is set by host
ksmps   =  32   ; NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls  =  2    ; NUMBER OF CHANNELS (2=STEREO)
0dbfs   =  1

iFilt ftgen 1,0,1024,2,0

giMaxDels =         128
giMaxDelTim = 6       ; maximum delay time in seconds
gkDels[]  init      giMaxDels
gkAmps[]  init      giMaxDels
gkFilts[] init      giMaxDels

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "TotalTime", 1, 2, 1.7, 0.01, 6   ; Total Time
chn_k "Number", 1, 1, 12, 1, 128   ; Number
chn_k "Warp", 1, 2, -0.1, -1, 1   ; Time Curve
chn_k "AmpCurve", 1, 2, -0.7, -1, 1   ; Amp.Curve
chn_k "Mix", 1, 2, 0.5, 0, 1   ; Mix
chn_k "Level", 1, 2, 1, 0, 1   ; Level
chn_k "FiltCurve", 1, 2, -0.8, -1, 1   ; Filt.Curve
chn_k "FiltType", 1, 1, 1, 1, 6   ; 1 Bypass · 2 Lowpass 6dB/oct · 3 Lowpass 12dB/oct · 4 Highpass 6dB/…

opcode DelayTap, a, ak[]k[]k[]kkip
    aIn, kDels[], kAmps[], kFilts[], kFiltType, kPortTime, iNumber, iCount xin
    
    kTime = kDels[iCount - 1]
    kAmp  = kAmps[iCount - 1]
    kFilt = kFilts[iCount - 1]
    
    ; Smooth delay-time changes to avoid clicks.
    kTime portk kTime, kPortTime
    
    ; vdelay3 uses milliseconds and an a-rate delay time.
    aTime interp kTime * 1000
    aTap  vdelay3 aIn, aTime, giMaxDelTim * 1000
    
    if kFiltType == 2 then
        aTap tone  aTap, cpsoct(kFilt)
    elseif kFiltType == 3 then
        aTap butlp aTap, cpsoct(kFilt)
    elseif kFiltType == 4 then
        aTap atone aTap, cpsoct(kFilt)
    elseif kFiltType == 5 then
        aTap buthp aTap, cpsoct(kFilt)
    elseif kFiltType == 6 then
        aTap butbp aTap, cpsoct(kFilt), cpsoct(kFilt) * 0.2
    endif
    
    aMix = 0
    
    if iCount < iNumber then
        aMix DelayTap aIn, kDels, kAmps, kFilts, kFiltType, kPortTime, iNumber, iCount + 1
    endif
    
    xout aTap * kAmp + aMix
endop



instr    1
    kTotTim    chnget   "TotalTime"
    kNumber    chnget   "Number"
    kWarp      chnget   "Warp"   
    kAmpCurve  chnget   "AmpCurve"
    kFiltCurve chnget   "FiltCurve"
    kFiltType  chnget   "FiltType"
    kMix       chnget   "Mix"
    kLevel     chnget   "Level"
    
    aInL inch 1
    aInR inch 2
    
    ; REBUILD DELAYS ARRAY
    if changed:k(kTotTim,kWarp,kNumber)==1 then
        kDel     = 1       ; first delay
        kTot     = kDel    ; running total
        ; create unscaled delays
        kCount   = 1    ; counter
        while kCount<=kNumber do
            gkDels[kCount-1]  =  kTot
            kDel     *=     2 ^ kWarp
            kTot     +=     kDel
            kCount   +=     1
        od
        kScale   = kTotTim/kTot
        ; scale all delays
        kCount    = 1
        while kCount<=kNumber do
            kDel   limit       gkDels[kCount-1]*kScale, 1/kr, giMaxDelTim
            ;printk2 kDel
            gkDels[kCount-1]  = kDel
            kCount += 1
        od
    endif
    
    ; REBUILD AMPS ARRAY
    if changed:k(kTotTim,kAmpCurve,kNumber)==1 then
        kAmp     = 1       ; first amplitude
        kMax     = 0    ; running total
        ; create unscaled amplitudes
        kCount   = 1    ; counter
        while kCount<=kNumber do
            kAmp     *=     2 ^ kAmpCurve
            gkAmps[kCount-1]  =  kAmp
            kMax     =      kAmp > kMax ? kAmp : kMax
            kCount   +=     1
        od
        kScale   = 1/kMax
        ; scale all amps
        kCount    = 1
        while kCount<=kNumber do
            kAmp   =       gkAmps[kCount-1]*kScale
            gkAmps[kCount-1]  = kAmp
            kCount += 1
        od
    endif
    
    ; REBUILD FILTS ARRAY
    if changed:k(kTotTim,kFiltCurve,kNumber)==1 then
        kFilt    = 1    ; first filt freq
        kMax     = 0    ; running total
        ; create unscaled freqs
        kCount   = 1    ; counter
        while kCount<=kNumber do
            kFilt    *=     2 ^ kFiltCurve
            gkFilts[kCount-1]  =  kFilt
            kMax     =      kFilt > kMax ? kFilt : kMax
            kCount   +=     1
        od
        kScale   = 10/kMax
        ; scale all Filts
        kCount    = 1
        while kCount<=kNumber do
            kFilt   =       (gkFilts[kCount-1]*kScale) + 4
            gkFilts[kCount-1]  = kFilt
            kCount += 1
        od
    endif
    if changed:k(kTotTim,kFiltCurve,kFiltType)==1 then
        reinit REBUILD_FILT_CURVE
    endif
    REBUILD_FILT_CURVE:
    iDir  =      i(kFiltCurve)>0?1:0
    iFilt  ftgen  1,0,1024,16,1-iDir,1024*i(kTotTim)/giMaxDelTim,(i(kFiltCurve)*8),iDir,0,0,0
    chnset "tableNumber(1)","Table1"
    rireturn
    
    kPortTime  linseg  0, 0.001, 0.05
    
    ; Multi-tap delay.
    ; Each tap uses vdelay3, so no delayr/deltapi pairing is required.
    ; Reinitialise the recursive UDO when the number of taps changes.
    if changed:k(kNumber)==1 then
        reinit RESTART_TAPS
    endif
    RESTART_TAPS:
    aTapL DelayTap aInL, gkDels, gkAmps, gkFilts, kFiltType, kPortTime, i(kNumber), 1
    aTapR DelayTap aInR, gkDels, gkAmps, gkFilts, kFiltType, kPortTime, i(kNumber), 1
    rireturn
    
    aMixL      ntrpol   aInL, aTapL, kMix    ; dry/wet mixing
    aMixR      ntrpol   aInR, aTapR, kMix
    
    outch 1, aMixL * kLevel, 2, aMixR * kLevel
    
    
    if changed:k(kNumber,kTotTim,kWarp,kWarp,kAmpCurve)==1 then
        kCount = 1
        while kCount<=kNumber do
            Smsg   sprintfk  "visible(1), bounds(%d,%d,1,%d)", gkDels[kCount-1]/giMaxDelTim * 450, (1-gkAmps[kCount-1]) * 120, gkAmps[kCount-1] * 120
            SID    sprintfk  "Bars_ident%d",kCount
            chnset Smsg, SID
            kCount += 1
        od
        
        kCount = kNumber+1
        while kCount<=giMaxDels do
            SID    sprintfk  "Bars_ident%d",kCount
            chnset  "visible(0)", SID
            kCount +=  1
        od
    endif
    
endin

</CsInstruments>

<CsScore>
i 1 0 [3600*24*7]
</CsScore>

</CsoundSynthesizer>
