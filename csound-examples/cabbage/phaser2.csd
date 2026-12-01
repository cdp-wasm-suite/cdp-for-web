<CsoundSynthesizer>

<CsOptions>
-d -n
</CsOptions>

<CsInstruments>
; Phaser2 — Cabbage examples (Iain McCurdy): Effects/Filters/Phaser2.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; phaser.csd
; ; Written by Iain McCurdy, 2012.
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

; sr set by host
ksmps         =     32    ;NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls         =     2    ;NUMBER OF CHANNELS (2=STEREO)
0dbfs        =    1

;Author: Iain McCurdy (2012)

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "input", 1, 1, 1, 0, 1   ; Live
chn_k "freq", 1, 2, 100, 20, 5000   ; Frequency
chn_k "port", 1, 2, 0.1, 0, 30   ; Port.
chn_k "q", 1, 2, 1, 0.01, 10   ; Q
chn_k "ord", 1, 1, 8, 1, 256   ; N.Ords.
chn_k "sep", 1, 2, 1, -3, 3   ; Separation
chn_k "feedback", 1, 2, 0.9, -0.99, 0.99   ; Feedback
chn_k "mix", 1, 2, 1, 0, 1   ; Mix
chn_k "level", 1, 2, 0.7, 0, 1   ; Level
chn_k "mode", 1, 1, 1, 1, 2   ; 1 Equal · 2 Power

instr    1
    gkport        chnget    "port"
    kRampUp        linseg    0,0.001,1
    kfreq        chnget    "freq"                    ;READ WIDGETS...
    gkfreq        portk    kfreq,kRampUp*gkport
    kq        chnget    "q"                    ;
    gkq        portk    kq,kRampUp*gkport
    gkmode        chnget    "mode"                    ;
    gkmode        init    1
    gkmode        init    i(gkmode)-1
    ksep        chnget    "sep"                    ;
    gksep        portk    ksep,kRampUp*gkport
    gkfeedback    chnget    "feedback"                ;
    gkord        chnget    "ord"                    ;
    gkmix        chnget    "mix"                    ;
    gklevel        chnget    "level"                    ;
    gkinput        chnget    "input"                    ;
    if gkinput==1 then
     asigL inch 1
     asigR inch 2
    else
     asigL    pinker
     asigR    pinker
    endif
    kporttime    linseg    0,0.01,0.03                ;CREATE A VARIABLE THAT WILL BE USED FOR PORTAMENTO TIME
    kfreq        portk    gkfreq, kporttime            ;PORTAMENTO IS APPLIED TO 'SMOOTH' SLIDER MOVEMENT    
    kq        portk    gkq, kporttime                ;PORTAMENTO IS APPLIED TO 'SMOOTH' SLIDER MOVEMENT
    ksep        portk    gksep, kporttime                ;PORTAMENTO IS APPLIED TO 'SMOOTH' SLIDER MOVEMENT
    kSwitch        changed    gkord,gkmode                ;GENERATE A MOMENTARY '1' PULSE IN OUTPUT 'kSwitch' IF ANY OF THE SCANNED INPUT VARIABLES CHANGE. (OUTPUT 'kSwitch' IS NORMALLY ZERO)
    if    kSwitch=1    then                    ;IF I-RATE VARIABLE CHANGE TRIGGER IS '1'...
        reinit    UPDATE                        ;BEGIN A REINITIALISATION PASS FROM LABEL 'UPDATE'
    endif                                ;END OF CONDITIONAL BRANCH
    UPDATE:                                ;BEGIN A REINITIALISATION PASS FROM HERE
    aphaserl    phaser2        asigL, kfreq, kq, gkord, gkmode, ksep, gkfeedback    ; PHASER2 IS APPLIED TO THE LEFT CHANNEL
    aphaserr    phaser2        asigR, kfreq, kq, gkord, gkmode, ksep, gkfeedback    ; PHASER1 IS APPLIED TO THE RIGHT CHANNEL
    rireturn                            ;RETURN FROM REINITIALISATION PASS TO PERFORMANCE TIME PASSES

    aphaserl    dcblock2    aphaserl            ;PHASER2 CAN TEND TO PRODUCE A DC OFFSET
    aphaserr    dcblock2    aphaserr
    
    amixL        ntrpol    asigL,aphaserl,gkmix
    amixR        ntrpol    asigR,aphaserr,gkmix
            outch 1, amixL*gklevel
            outch 2, amixR*gklevel ;PHASER OUTPUTS ARE SENT OUT
endin
        
</CsInstruments>

<CsScore>
i 1 0 [3600*24*7]
</CsScore>


</CsoundSynthesizer>
