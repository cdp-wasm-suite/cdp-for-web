<CsoundSynthesizer>

<CsOptions>
-n -+rtmidi=NULL -M0 -dm0
</CsOptions>

<CsInstruments>
; Spring Reverb — Cabbage examples (Iain McCurdy): Effects/Time/SpringReverb.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; ; apeCsound: 18 cabbageGetValue -> chnget; 7 cabbageSet/Create lines disabled; CHECK: gentable (display only); CHECK: other cabbage* opcodes still present; groupbox/plant -> groups
; 
; /* Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; Spring Reverb
; ; Iain McCurdy, 2021
; 
; ; I N P U T
; ; INPUT - how the stereo input is matrixed into the effect:
; ;  1. Left channel only (send to both outputs)
; ;  2. Sum L&R (left and right channels are mixed then sent into a mono spring reverb, same signal sent to both outputs)
; ;  3. Dual Stereo (dual spring reverbs process left and right channels independently)
; 
; ; D E L A Y S
; ; The three main echos/springs (in parallel) that comprise the reverb.
; ; Times can be adjusted independently and each spring can be activated or deactivated.
; ; Hardware spring reverbs typically contain 2 or 3 springs.
; ; Feedback - ratio of the signal that is fed back into the input (applies to all three delays/springs)
; 
; ; O U T P U T
; ; Mix - mix between the dry and wet signal
; 
; ; F E E D B A C K   F I L T E R
; ; The spectral envelope of a filter applied to the signal through the springs and applied iteratively via the feedback loop
; ; This is an envelope with two break-points and three segments.
; ; The curvature of the first two segments can be warped.
; ; The third segment functions as a simple lowpass/highcut filter
; 
; ; B O I N G
; ; A key characteristic of the spring reverb is the manner in which it spectrally smears the sound
; ;   as different frequencies are delayed by differring amounts as they move up and down the springs.
; ; Time  - time of the smear between 0Hz  to the Nyquist frequency (sr/2).
; ; Invert - flips the direction of the smear (from low-to-high to high-to-low)
; ; Shape - shape of the smear, concave to convex
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

ksmps  = 128
nchnls = 2
0dbfs  = 1

giFFTSizes[] fillarray 512,1024,2048,4096

giSpring1 ftgen 1,0,1024,9,111,1,0
giSpring2 ftgen 2,0,1024,9,131,1,0
giSpring3 ftgen 3,0,1024,9,121,1,0

; ---- parameters (were GUI controls): automatable in the node ----
; @group INPUT
chn_k "Input", 1, 1, 2, 1, 3   ; 1 L · 2 Sum L&R · 3 Dual Stereo
chn_k "LoCut", 1, 1, 50, 20, 2000   ; Low Cut
chn_k "HiCut", 1, 1, 7000, 100, 15000   ; High Cut
; @group DELAYS
chn_k "Active1", 1, 1, 1, 0, 1   ; ACTIVE
chn_k "Active2", 1, 1, 1, 0, 1   ; ACTIVE
chn_k "Active3", 1, 1, 0, 0, 1   ; ACTIVE
chn_k "Time1", 1, 2, 0.045, 0.001, 1   ; Time 1
chn_k "Time2", 1, 2, 0.053, 0.001, 1   ; Time 2
chn_k "Time3", 1, 2, 0.083, 0.001, 1   ; Time 3
chn_k "Feedback", 1, 2, 0.68, 0, 1   ; Feedback
; @group OUTPUT
chn_k "Mix", 1, 2, 0.5, 0, 1   ; Dry/Wet
; @group FEEBBACK FILTER
chn_k "DampingShape1", 1, 2, -20, -40, 40   ; Low Shape
chn_k "DampingCF", 1, 2, 0.01, 0, 0.4   ; Low Cut
chn_k "DampingShape2", 1, 2, 0.8, -40, 40   ; High Shape
chn_k "DampingHiCut", 1, 2, 1, 0, 1   ; High Cut
; @group BOING
chn_k "Boing", 1, 2, 1.4, 0.01, 4   ; Time
chn_k "Invert", 1, 1, 0, 0, 1   ; Invert
chn_k "BoingShape", 1, 2, 3, -8, 8   ; Shape

instr 1

kInput              chnget          "Input"
kLoCut              chnget          "LoCut"
kHiCut              chnget          "HiCut"
kFeedback           chnget          "Feedback"
kTime1              chnget          "Time1"
kTime2              chnget          "Time2"
kTime3              chnget          "Time3"
kActive1            chnget          "Active1"
kActive2            chnget          "Active2"
kActive3            chnget          "Active3"
kDampingShape1      chnget          "DampingShape1"     ; curvature of the (spectral) envelope segment in the masking table
kDampingShape2      chnget          "DampingShape2"     ; curvature of the (spectral) envelope segment in the masking table
kDampingCF          chnget          "DampingCF"
kDampingHiCut       chnget          "DampingHiCut"
kDampingHiCut       =               1- kDampingHiCut
kMix                chnget          "Mix"
kBoing              chnget          "Boing"
kBoingShape         chnget          "BoingShape"
kInvert             chnget          "Invert"
iFFT                =               512                ; FFT size affects quality. Larger values may blur transients however.
iBufSize            =               5                  ; max.delay time. Must be i-rate, sum both buffer delay and max spectral delay time

; Adjust the graphics of the 3 springs if 'active' or 'time' controls are adjusted
#define SPRING_GRAPHIC(N)                        ; create a macro to reduce code repetition
#
if changed:k(kTime$N, kActive$N, kBoing)==1 then
 reinit TABLE$N
endif
TABLE$N:
iAmp$N = (((i(kBoing) - 0.01) / 3.99) * 0.6) + 0.2
i_  ftgen $N, 0, 1024, -9, i(kTime$N)*80+60, iAmp$N, 0 ; function table for spring. Harmonic number is related to delay time
rireturn
; apeCsound: GUI-only, disabled -> cabbageSet  k(1),"Spring$N.ID","tableNumber",k($N)
; apeCsound: GUI-only, disabled -> cabbageSet  k(1),"Spring$N.ID","visible",kActive$N

#
$SPRING_GRAPHIC(1)                               ; expand macro for each spring
$SPRING_GRAPHIC(2)
$SPRING_GRAPHIC(3)

aL inch 1; read stereo input
aR inch 2
if kInput==2 then           ; input option 2: sum left and right input channels
 aL     sum  aL, aR
endif

aL     buthp  aL, kLoCut    ; low cut input filter
aL     butlp  aL, kHiCut    ; high cut input filter

if kInput==3 then           ; if input option 3 is chosen (Dual stereo), filter the right input channel also          
 aR     buthp  aR, kLoCut
 aR     butlp  aR, kHiCut
endif

; spectral smearing envelopes (boing)
if changed:k(kBoing,kBoingShape,kInvert)==1 then
 reinit REBUILD_TAB
endif
REBUILD_TAB:
 iftamps             ftgen           12, 0, iFFT, -16, i(kBoing)*i(kInvert), iFFT, i(kBoingShape), i(kBoing)*(1-i(kInvert))  ; amplitudes delay table
 iftfrqs             ftgen           13, 0, iFFT, -16, i(kBoing)*i(kInvert), iFFT, i(kBoingShape), i(kBoing)*(1-i(kInvert))  ; frequencies delay table
; apeCsound: GUI-only, disabled ->  cabbageSet k(1),"BoingID","tableNumber",12
rireturn

; filter envelope, 'mask' (iteratively applied within the feedback loop)
if changed(kDampingShape1,kDampingShape2,kDampingCF,kDampingHiCut)==1 then      ; if these controls are changed (i.e. they are i-rate controls)
 reinit SET_MASK_FUNCTION                                                       ; force a reinitialisation from the given label
endif
SET_MASK_FUNCTION:                                                                   ; reinit from here
iMaskTabSize      =                 iFFT/2 + 1                                       ; size of table (in points)
id1               limit             iMaskTabSize * i(kDampingCF), 1, iMaskTabSize    ; duration of first segment - low cut (in points)
id3               limit             iMaskTabSize * i(kDampingHiCut), 1, iMaskTabSize ; duration of third segment - high cut (in points)
id2               =                 iMaskTabSize - id1 - id3                         ; duration of second segment (in points)
iMask             ftgen             11, 0, iFFT/2 + 1, 16, 0, id1, i(kDampingShape1), 1, id2, i(kDampingShape2), 0    ; masking table
; apeCsound: GUI-only, disabled ->  cabbageSet k(1),"DampingID","tableNumber",11
rireturn


#define SPRING(N'CHAN)
#
fanal$CHAN                    pvsanal         a$CHAN,iFFT,iFFT/4,iFFT,1                          ; analyse signal (left channel)
fFB$N$CHAN                    pvsinit         iFFT,iFFT/4,iFFT,1                                 ; initialise feedback signal
fDelIn$N$CHAN                 pvsmix          fanal$CHAN, fFB$N$CHAN                             ; mix input with feedback signal
ihandle$N$CHAN, kPtr$N$CHAN   pvsbuffer       fDelIn$N$CHAN, iBufSize                            ; write into PV buffer
fSmear$N$CHAN                 pvsbufread2     kPtr$N$CHAN-kTime$N,   ihandle$N$CHAN, iftamps, iftfrqs ; read from buffer (with delay)
fMask$N$CHAN                  pvsmaska        fSmear$N$CHAN, iMask, 1                            ; apply spectral mask
fFB$N$CHAN                    pvsgain         fMask$N$CHAN, kFeedback                            ; create feedback signal for next pass by applying gain to the output
fSpring$N$CHAN                pvsgain         fMask$N$CHAN, kActive$N                            ; apply on/off switch for this spring
#
$SPRING(1'L)
$SPRING(2'L)
$SPRING(3'L)

; mix left channel signals
fMixL             pvsmix          fSpring1L, fSpring2L                       ; mix masked outputs (1st delay iteration will be filtered)
fMixAllL          pvsmix          fMixL, fSpring3L                           ; mix masked outputs
awetL             pvsynth         fMixAllL                                   ; resynthesise into an audio signal  
amixL             ntrpol          aL, awetL, kMix                            ; dry/wet mix

if kInput!=3 then ; if dual stereo has *not* been selected (option 1 or 2)
                  outch 1, amixL, 2, amixL
else              ; otherwise must be dual stereo
 $SPRING(1'R)
 $SPRING(2'R)
 $SPRING(3'R)

 ; mix right channel signals
 fMixR             pvsmix          fSpring1R, fSpring2R                       ; mix masked outputs (1st delay iteration will be filtered)
 fMixAllR          pvsmix          fMixR, fSpring3R                           ; mix masked outputs
 awetR             pvsynth         fMixAllR                                   ; resynthesise into an audio signal  
 amixR             ntrpol          aR, awetR, kMix                            ; dry/wet mix
                   outch 1, amixL, 2, amixR
 

endif

 kVib              rms             amixL + amixR
 kVib1             limit           (gauss:k(10)*kVib^0.25)-1,0,10
 kVib2             limit           (gauss:k(10)*kVib^0.25)-1,0,10
 kVib3             limit           (gauss:k(10)*kVib^0.25)-1,0,10
; apeCsound: GUI-only, disabled ->  cabbageSet k(1), "Spring1ID", "bounds", 5,5 + kVib1, 620, 20
; apeCsound: GUI-only, disabled ->  cabbageSet k(1), "Spring2ID", "bounds", 5,25 + kVib2, 620, 20
; apeCsound: GUI-only, disabled ->  cabbageSet k(1), "Spring3ID", "bounds", 5,45 + kVib3, 620, 20

endin                                                                                     

</CsInstruments>

<CsScore>
i 1 0 z
</CsScore>

</CsoundSynthesizer>
