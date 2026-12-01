<CsoundSynthesizer>

<CsOptions>
-d -n
</CsOptions>

<CsInstruments>
; Multi Mode Delay — Cabbage examples (Iain McCurdy): Effects/Time/MultiModeDelay.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; MultiModeDelay.csd
; ; Written by Iain McCurdy, 2012.
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

; sr set by host
ksmps         =     32    ;NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls         =     2    ;NUMBER OF CHANNELS (2=STEREO)
0dbfs        =    1

;Author: Iain McCurdy (2012)

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "type", 1, 1, 1, 1, 2   ; 1 Ping Pong · 2 Stereo
chn_k "time", 1, 2, 0.4, 0.001, 10   ; Time
chn_k "cutoff", 1, 2, 20000, 20, 20000   ; Cutoff
chn_k "feedback", 1, 2, 0.5, 0, 1   ; Feedback
chn_k "mix", 1, 2, 0.5, 0, 1   ; Mix
chn_k "level", 1, 2, 0.7, 0, 1   ; Level

instr    1
    ktime        chnget    "time"                    ;READ WIDGETS...
    kcutoff        chnget    "cutoff"                ;
    kfeedback    chnget    "feedback"                ;
    kmix        chnget    "mix"                    ;
    klevel        chnget    "level"                    ;
    asigL inch 1
    asigR inch 2
    kporttime    linseg    0,0.01,0.03                ;CREATE A VARIABLE THAT WILL BE USED FOR PORTAMENTO TIME
    ktime        portk    ktime,kporttime                ;PORTAMENTO SMOOTHING OF DELAT TIME
    atime        interp    ktime                    ;INTERPOLATED A-RATE VERSION OF DELAY TIME
    ktype        chnget    "type"
    if ktype==1 then
     aL_OS        vdelay    asigL,(atime*1000)/2,(10*1000)/2    ;DELAYED OFFSET OF LEFT CHANNEL (FIRST 'PING')
     ;LEFT CHANNEL
     abuf        delayr    10                    ;ESTABLISH DELAY BUFFER
     aDelL        deltapi    atime                    ;TAP BUFFER
     aDelL        tone    aDelL,kcutoff                ;LOWPASS FILTER DELAY TAP 
             delayw    aL_OS+(aDelL*kfeedback)            ;WRITE INPUT AUDIO INTO BUFFER
     ;RIGHT CHANNEL
     abuf        delayr    10                    ;ESTABLISH DELAY BUFFER
     aDelR        deltapi    atime                    ;TAP BUFFER
     aDelR        tone    aDelR,kcutoff                ;LOWPASS FILTER DELAY TAP
             delayw    asigR+(aDelR*kfeedback)            ;WRITE INPUT AUDIO INTO BUFFER
     amixL        ntrpol    asigL,aDelL+aL_OS,kmix            ;MIX DRY AND WET SIGNALS (LEFT CHANNEL)
     amixR        ntrpol    asigR,aDelR,kmix            ;MIX DRY AND WET SIGNALS (RIGHT CHANNEL)
    elseif ktype==2 then
     ;LEFT CHANNEL
     abuf        delayr    10                    ;ESTABLISH DELAY BUFFER
     aDelL        deltapi    atime                    ;TAP BUFFER
     aDelL        tone    aDelL,kcutoff                ;LOWPASS FILTER DELAY TAP 
             delayw    asigL+(aDelL*kfeedback)            ;WRITE INPUT AUDIO INTO BUFFER
     ;RIGHT CHANNEL
     abuf        delayr    10                    ;ESTABLISH DELAY BUFFER
     aDelR        deltapi    atime                    ;TAP BUFFER
     aDelR        tone    aDelR,kcutoff                ;LOWPASS FILTER DELAY TAP
             delayw    asigR+(aDelR*kfeedback)            ;WRITE INPUT AUDIO INTO BUFFER
     amixL        ntrpol    asigL,aDelL,kmix            ;MIX DRY AND WET SIGNALS (LEFT CHANNEL)
     amixR        ntrpol    asigR,aDelR,kmix            ;MIX DRY AND WET SIGNALS (RIGHT CHANNEL)         
    endif
            outch 1, amixL*klevel
            outch 2, amixR*klevel ;PING PONG DELAY OUTPUTS ARE SENT OUT
endin
        
</CsInstruments>

<CsScore>
i 1 0 [3600*24*7]
</CsScore>

</CsoundSynthesizer>
