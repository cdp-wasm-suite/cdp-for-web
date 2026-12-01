<CsoundSynthesizer>

<CsOptions>
-d -n
</CsOptions>

<CsInstruments>
; Tempo Delay — Cabbage examples (Iain McCurdy): Effects/Time/TempoDelay.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; ; apeCsound: uses host transport channels (now supported)
; 
; /* Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; TempoDelay.csd
; ; Written by Iain McCurdy, 2012.
; 
; ; Units for the delay are assumed to be demi-semiquavers.
; ; Knob for Rhy.Mult. will be replaced with a combobox once comboboxes work in plugins within hosts.
; ; Width control only applicable when ping-pong delay selected.
; ; If 'external' is selected as clock source tempo is taken from the host's BPM.
; Adapted for cdp-web (GUI controls → chn_k parameters; host tempo → Tempo parameter). The original GUI section is not included.

; sr set by host
ksmps         =     32    ;NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls         =     2    ;NUMBER OF CHANNELS (2=STEREO)
0dbfs        =    1

;Author: Iain McCurdy (2012)

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "tempo", 1, 1, 90, 40, 500   ; Tempo
chn_k "RhyMlt", 1, 1, 4, 1, 16   ; Rhy.Mult.
chn_k "damp", 1, 2, 20000, 20, 20000   ; Damping
chn_k "fback", 1, 2, 0.8, 0, 1   ; Feedback
chn_k "width", 1, 2, 1, 0, 1   ; Width
chn_k "ClockSource", 1, 1, 0, 0, 1   ; Internal
chn_k "DelType", 1, 1, 1, 0, 1   ; Simple
chn_k "mix", 1, 2, 0.5, 0, 1   ; Mix
chn_k "level", 1, 2, 1, 0, 1   ; Level
chn_k "HOST_BPM", 1, 2, 120, 40, 240   ; Tempo (BPM) — was the host tempo

instr    1
    kfback        chnget    "fback"                ;read in widgets
    kdamp        chnget    "damp"                ;
    kmix        chnget    "mix"                ;
    klevel        chnget    "level"                ;
    kbpm        chnget    "HOST_BPM"            ;
    kRhyMlt        chnget    "RhyMlt"            ;
    kClockSource    chnget    "ClockSource"            ;
    kDelType    chnget    "DelType"            ;
    kwidth        chnget    "width"                ;
    if kClockSource==0 then                ;if internal clock source has been chosen...
     ktempo    chnget    "tempo"                ;tempo taken from GUI knob control
    else
     ktempo    chnget    "bpm"                ;tempo taken from host BPM
     ktempo    limit    ktempo,40,500            ;limit range of possible tempo values. i.e. a tempo of zero would result in a delay time of infinity.
    endif

    ktime    divz    (60*kRhyMlt),(ktempo*8),0.1        ;derive delay time. 8 in the denominator indicates that kRhyMult will be in demisemiquaver divisions
    atime    interp    ktime                ;interpolate k-rate delay time to create an a-rate version which will give smoother results when tempo is modulated

    ainL inch 1;read stereo inputs
    ainR inch 2

    if kDelType==0 then                ;if 'simple' delay type is chosen...
     abuf    delayr    5
     atapL    deltap3    atime
     atapL    tone    atapL,kdamp
        delayw    ainL+(atapL*kfback)

     abuf    delayr    5
     atapR    deltap3    atime
     atapR    tone    atapR,kdamp
        delayw    ainR+(atapR*kfback)
    else                        ;otherwise 'ping-pong' delay type must have been chosen
     ;offset delay (no feedback)
     abuf    delayr    5
     afirst    deltap3    atime
     afirst    tone    afirst,kdamp
        delayw    ainL

     ;left channel delay (note that 'atime' is doubled)
     abuf    delayr    10            ;
     atapL    deltap3    atime*2
     atapL    tone    atapL,kdamp
        delayw    afirst+(atapL*kfback)

     ;right channel delay (note that 'atime' is doubled)
     abuf    delayr    10
     atapR    deltap3    atime*2
     atapR    tone    atapR,kdamp;        delayw    ainR+(atapR*kfback)
        delayw    ainR+(atapR*kfback)

     ;create width control. note that if width is zero the result is the same as 'simple' mode
     atapL    =    afirst+atapL+(atapR*(1-kwidth))
     atapR    =    atapR+(atapL*(1-kwidth))

    endif

    amixL        ntrpol        ainL, atapL, kmix    ;CREATE A DRY/WET MIX BETWEEN THE DRY AND THE EFFECT SIGNAL
    amixR        ntrpol        ainR, atapR, kmix    ;CREATE A DRY/WET MIX BETWEEN THE DRY AND THE EFFECT SIGNAL
            outch 1, amixL * klevel, 2, amixR * klevel
endin

</CsInstruments>

<CsScore>
i 1 0 [3600*24*7]
</CsScore>

</CsoundSynthesizer>
