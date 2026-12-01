<CsoundSynthesizer>                       

<CsOptions>
-d -n
</CsOptions>

<CsInstruments>
; Trigger Delay — Cabbage examples (Iain McCurdy): Effects/Time/TriggerDelay.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; TriggerDelay.csd
; ; Written by Iain McCurdy, 2012.
; 
; ; This example works best with sharp percussive sounds
; 
; ; A trigger impulse is generated each time the rms of the input signal crosses the defined 'Threshold' value.
; ; Each time a new trigger is generated a new random delay time (between user definable limits)
; ; - and a new random feedback value (again between user definable limits) are generated.
; 
; ; It is possible to generate feedback values of 1 and greater (which can lead to a continuous build-up of sound)
; ;  this is included intentionally and the increasing sound will be clipped and can be filtered by reducing the 'Damping' control to produce increasing distortion of the sound within the delay buffer as it repeats
; 
; ; Increasing the 'Portamento' control damps the otherwise abrupt changes in delay time.
; 
; ; 'Width' allows the user to vary the delay from a simple monophonic delay to a ping-pong style delay
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

; sr set by host
ksmps         =     32    ;NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls         =     2    ;NUMBER OF CHANNELS (2=STEREO)
0dbfs        =    1

;Author: Iain McCurdy (2012)

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "threshold", 1, 2, 0.1, 0, 1   ; Threshold
chn_k "dly1", 1, 2, 0.001, 0.0001, 2   ; Min.
chn_k "dly2", 1, 2, 0.1, 0.0001, 2   ; Max.
chn_k "fback1", 1, 2, 0.5, 0, 1.2   ; Min.
chn_k "fback2", 1, 2, 0.9, 0, 1.2   ; Max.
chn_k "porttime", 1, 2, 0, 0, 5   ; Portamento
chn_k "cf", 1, 2, 5000, 50, 10000   ; Cutoff
chn_k "bw", 1, 2, 4000, 600, 22050   ; Bandwidth
chn_k "width", 1, 2, 1, 0, 1   ; Width
chn_k "mix", 1, 2, 0.5, 0, 1   ; Mix
chn_k "level", 1, 2, 1, 0, 1   ; Level

instr    1
    kthreshold    chnget    "threshold"                ;read in widgets
    kdly1        chnget    "dly1"                ;read in widgets
    kdly2        chnget    "dly2"                ;read in widgets
    kfback1        chnget    "fback1"                ;read in widgets
    kfback2        chnget    "fback2"                ;read in widgets
    kwidth        chnget    "width"                ;
    kmix        chnget    "mix"                ;
    klevel        chnget    "level"                ;
    kporttime    chnget    "porttime"                ;
    kcf        chnget    "cf"
    kbw        chnget    "bw"
    ainL inch 1
    ainR inch 2 ;read stereo inputs

    krms    rms    (ainL+ainR)*0.5
    
    ktrig    trigger    krms, kthreshold, 0
    
    kdly    trandom    ktrig, 0, 1
    kdly    expcurve    kdly,8
    kMinDly    min    kdly1,kdly2
    kdly    =    (kdly * abs(kdly2 - kdly1) ) + kMinDly
    
    
    kramp    linseg    0,0.001,1
    
    kcf    portk    kcf, kramp * 0.05
    kbw    portk    kbw, kramp * 0.05
    
    kdly    portk    kdly, kporttime*kramp
    atime    interp    kdly

    kfback    trandom    ktrig, kfback1, kfback2
    schedkwhen ktrig, 0, 0, 2, 0, 0.2
    
    ;offset delay (no feedback)
    abuf    delayr    5
    afirst    deltap3    atime
    afirst    butbp    afirst,kcf,kbw
        delayw    ainL

    ;left channel delay (note that 'atime' is doubled) 
    abuf    delayr    10            ;
    atapL    deltap3    atime*2
    atapL    clip    atapL,0,0.9
    atapL    butbp    atapL,kcf,kbw
        delayw    afirst+(atapL*kfback)

     ;right channel delay (note that 'atime' is doubled) 
     abuf    delayr    10
     atapR    deltap3    atime*2
     atapR    clip    atapR,0,0.9
     atapR    butbp    atapR,kcf,kbw
        delayw    ainR+(atapR*kfback)
    
     ;create width control. note that if width is zero the result is the same as 'simple' mode
     atapL    =    afirst+atapL+(atapR*(1-kwidth))
     atapR    =    atapR+(atapL*(1-kwidth))
    
    amixL        ntrpol        ainL, atapL, kmix    ;CREATE A DRY/WET MIX BETWEEN THE DRY AND THE EFFECT SIGNAL
    amixR        ntrpol        ainR, atapR, kmix    ;CREATE A DRY/WET MIX BETWEEN THE DRY AND THE EFFECT SIGNAL
            outch 1, amixL * klevel
            outch 2, amixR * klevel
endin

instr 2
chnset 1-release:k(), "TriggerIndicator"
endin


</CsInstruments>

<CsScore>
i 1 0 [3600*24*7]
</CsScore>

</CsoundSynthesizer>
