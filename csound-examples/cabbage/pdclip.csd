<CsoundSynthesizer>

<CsOptions>
-d -n
</CsOptions>

<CsInstruments>
; pdclip — Cabbage examples (Iain McCurdy): Effects/Distortion/pdclip.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; pdclip.csd
; ; Written by Iain McCurdy, 2012.
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

;sr is set by the host
ksmps   =   32      ; NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls  =   2       ; NUMBER OF CHANNELS (2=STEREO)
0dbfs   =   1

;Author: Iain McCurdy (2012)

gisine     ftgen   0, 0, 4096, 10, 1
i_         ftgen   1000, 0, 256, 10, 1

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "InGain", 1, 2, 1, 0, 5   ; Input Gain
chn_k "width", 1, 2, 0, 0, 1   ; Width
chn_k "center", 1, 2, 0, -1, 1   ; Centre
chn_k "level", 1, 2, 0.7, 0, 1   ; Level
chn_k "bipolar", 1, 1, 2, 1, 2   ; 1 Unipolar · 2 Bipolar
chn_k "TestTone", 1, 1, 0, 0, 1   ; Sine Tone

instr   1
    kporttime      linseg    0, 0.001, 0.05         ; portamento time ramps up from zero
    gkInGain       chnget    "InGain"               ; READ WIDGETS...
    gkInGain       portk     gkInGain,kporttime
    gkwidth        chnget    "width"
    gkwidth        portk     gkwidth,kporttime
    gkcenter       chnget    "center"
    gkcenter       portk     gkcenter,kporttime
    gkbipolar      chnget    "bipolar"
    gkbipolar      init      1
    gkbipolar      =   gkbipolar-1
    gklevel        chnget    "level"
    gklevel        portk     gklevel,kporttime
    gkTestTone     chnget    "TestTone"
    if gkTestTone==1 then                            ; if test tone selected...
     koct          rspline   4, 8, 0.2, 0.5                     
     asigL         poscil    1, cpsoct(koct), gisine ; ...generate a tone
     asigR         =   asigL                         ; right channel equal to left channel
    else                                             ; otherwise...
     asigL inch 1
     asigR inch 2 ; read live inputs
    endif

    ifullscale      =         0dbfs                  ; DEFINE FULLSCALE AMPLITUDE VALUE
    kSwitch         changed   gkbipolar              ; GENERATE A MOMENTARY '1' PULSE IN OUTPUT 'kSwitch' IF ANY OF THE SCANNED INPUT VARIABLES CHANGE. (OUTPUT 'kSwitch' IS NORMALLY ZERO)
    if  kSwitch=1   then                             ; IF A VARIABLE CHANGE INDICATOR IS RECEIVED...
        reinit  START                                ; ...BEGIN A REINITIALISATION PASS FROM LABEL 'START' 
    endif                                            ; END OF CONDITIONAL BRANCHING
    START:                                           ; LABEL
    ;CLIP THE AUDIO SIGNAL USING pdclip
    aL              pdclip    asigL * gkInGain, gkwidth, gkcenter, i(gkbipolar) ; [, ifullscale]]
    aR              pdclip    asigR * gkInGain, gkwidth, gkcenter, i(gkbipolar) ; [, ifullscale]]
    rireturn                                             ; RETURN TO PERFORMANCE PASSES FROM INITIALISATION PASS
    alevel          interp    gklevel
                    outch 1, aL * alevel
                    outch 2, aR * alevel ; pdclip OUTPUT ARE SENT TO THE SPEAKERS


    ; display transfer function
    if changed:k(gkwidth,gkcenter,gkbipolar)==1 then
     reinit REBUILD_TF
    endif
    REBUILD_TF:
    kPtr   init      0
    while kPtr<ftlen(1000) do
    kVal   init      -1
    aVal   pdclip    a(kVal), gkwidth, gkcenter, i(gkbipolar) ; [, ifullscale]]
           tablew    k(aVal), kPtr, 1000
    kPtr   +=        1
    kVal   +=        2/ftlen(1000)
    od
           chnset    "tableNumber(1000)", "TF"
    rireturn

endin
        
</CsInstruments>

<CsScore>
i 1 0 [3600*24*7]
</CsScore>

</CsoundSynthesizer>
