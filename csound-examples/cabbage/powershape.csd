<CsoundSynthesizer>

<CsOptions>
-d -n
</CsOptions>

<CsInstruments>
; Powershape — Cabbage examples (Iain McCurdy): Effects/Distortion/Powershape.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; Powershape.csd
; ; Iain McCurdy 2012
; ;
; ; Encapsulation of the powershape opcode used for wave distortion
; ;
; ; CONTROLS
; ; --------
; ; Test Tone --  a glissandoing test tone
; ; Amount    --  amount of distortion
; ; Level     --  output level
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

;sr is set by the host
ksmps   =       32      ; NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls  =       2       ; NUMBER OF CHANNELS (2=STEREO)
0dbfs   =       1

gisine  ftgen   0, 0, 4096, 10, 1  ;,0,1/2,0,1/4,0,1/8,0,1/16,0,1/32,0,1/64
i_      ftgen   1000, 0, 256, 10, 1

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "TestTone", 1, 1, 0, 0, 1   ; Sine Test
chn_k "amount", 1, 2, 1, 0.1, 100   ; amount
chn_k "level", 1, 2, 0.5, 0, 50   ; Level

instr   1
    kporttime      linseg      0, 0.001, 0.05               ; portamento time ramps up from zero
    gkshape        chnget      "amount"                     ; READ WIDGETS...
    gkshape        portk       gkshape, kporttime
    gklevel        chnget      "level"                      ;
    gklevel        portk       gklevel, kporttime
    gklevel        portk       gklevel, kporttime
    gkTestTone     chnget      "TestTone"
    if gkTestTone==1 then                                   ; if test tone selected...
     koct          rspline     4, 8, 0.2, 0.5                     
     asigL         poscil      1, cpsoct(koct), gisine      ; ...generate a tone
     asigR         =           asigL                        ; right channel equal to left channel
    else                                                    ; otherwise...
     asigL inch 1
     asigR inch 2 ; read live inputs
    endif
    ifullscale     =           0dbfs   ;DEFINE FULLSCALE AMPLITUDE VALUE
    aL             powershape  asigL, gkshape, ifullscale   ; CREATE POWERSHAPED SIGNAL
    aR             powershape  asigR, gkshape, ifullscale   ; CREATE POWERSHAPED SIGNAL
    alevel         interp      gklevel
                   outch 1, aL * alevel
                   outch 2, aR * alevel
    
    ; display transfer function
    if changed:k(gkshape)==1 then
     reinit REBUILD_TF
    endif
    REBUILD_TF:
    kPtr   init      0
    while kPtr<ftlen(1000) do
    kVal   init      -1
    aVal   powershape      a(kVal), gkshape, ifullscale   ; CREATE POWERSHAPED SIGNAL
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
