<CsoundSynthesizer>

<CsOptions>
-dm0 -n -+rtmidi=NULL -M0
</CsOptions>

<CsInstruments>
; Phaser1 — Cabbage examples (Iain McCurdy): Effects/Filters/Phaser1.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; phaser1.csd
; ; Written by Iain McCurdy, 2012.
; Adapted for cdp-web (GUI controls → chn_k parameters; MIDI keyboard → ;@note phrase). The original GUI section is not included.

; sr set by host
ksmps         =     32    ;NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls         =     2    ;NUMBER OF CHANNELS (2=STEREO)
0dbfs        =    1

;Author: Iain McCurdy (2012)

massign 0,2


; ---- parameters (were GUI controls): automatable in the node ----
chn_k "input", 1, 1, 1, 0, 1   ; Live
chn_k "freq", 1, 2, 160, 20, 5000   ; Frequency
chn_k "feedback", 1, 2, 0.9, -0.99, 0.99   ; Feedback
chn_k "ord", 1, 1, 32, 1, 256   ; N.Ords.
chn_k "mix", 1, 2, 1, 0, 1   ; Mix
chn_k "level", 1, 2, 0.7, 0, 1   ; Level
chn_k "FreqSource", 1, 1, 1, 1, 2   ; 1 Dial · 2 MIDI

; Played from a MIDI keyboard in the original. These notes are played
; into it instead — edit them freely: ;@note start dur key velocity
;@note  0.10  0.35  60 96
;@note  0.50  0.35  64 100
;@note  0.90  0.35  67 104
;@note  1.30  0.35  72 110
;@note  1.80  1.40  60 90
;@note  1.80  1.40  67 90
;@note  1.80  1.40  76 90

instr    1
 kFreqSource   chnget "FreqSource"
    gkfreq        chnget    "freq"                    ;READ WIDGETS...
    gkfeedback    chnget    "feedback"
    gkord        chnget    "ord"
    gkmix        chnget    "mix"
    gklevel        chnget    "level"
    gkinput        chnget    "input"

 if changed:k(kFreqSource)==1 then
  if kFreqSource==1 then
   event "i",2,0,-1
  else
   event "i",-2,0,-1
  endif
 endif
 
endin




instr    2
print p1
        kporttime    linseg    0,0.01,0.03                ;CREATE A VARIABLE THAT WILL BE USED FOR PORTAMENTO TIME

 ; MIDI AND GUI INTEROPERABILITY
 iMIDIflag    =    0                 ; IF MIDI ACTIVATED = 1, NON-MIDI = 0
 mididefault    1, iMIDIflag         ; IF NOTE IS MIDI ACTIVATED REPLACE iMIDIflag WITH '1'
 
 if iMIDIflag==1 then                ; IF THIS IS A MIDI ACTIVATED NOTE...
  icps     cpsmidi
  kfreq      =         icps
 else
  kfreq     =         gkfreq
    kfreq        portk    kfreq, kporttime            ;PORTAMENTO IS APPLIED TO 'SMOOTH' SLIDER MOVEMENT    
 endif                        ; END OF THIS CONDITIONAL BRANCH
 
    if gkinput==1 then
     asigL inch 1
     asigR inch 2
    else
     asigL    pinker
     asigR    pinker
    endif

    kSwitch        changed    gkord                    ;GENERATE A MOMENTARY '1' PULSE IN OUTPUT 'kSwitch' IF ANY OF THE SCANNED INPUT VARIABLES CHANGE. (OUTPUT 'kSwitch' IS NORMALLY ZERO)
    if    kSwitch=1    then                    ;IF I-RATE VARIABLE CHANGE TRIGGER IS '1'...
        reinit    UPDATE                        ;BEGIN A REINITIALISATION PASS FROM LABEL 'UPDATE'
    endif                                ;END OF CONDITIONAL BRANCH
    UPDATE:                                ;BEGIN A REINITIALISATION PASS FROM HERE
    aphaserl    phaser1        asigL, kfreq, gkord, gkfeedback    ;PHASER1 IS APPLIED TO THE LEFT CHANNEL
    aphaserr    phaser1        asigR, kfreq, gkord, gkfeedback    ;PHASER1 IS APPLIED TO THE RIGHT CHANNEL
    rireturn                            ;RETURN FROM REINITIALISATION PASS TO PERFORMANCE TIME PASSES
    amixL        ntrpol    asigL,aphaserl,gkmix
    amixR        ntrpol    asigR,aphaserr,gkmix
            outch 1, amixL*gklevel
            outch 2, amixR*gklevel ;PHASER OUTPUT ARE SENT TO THE SPEAKERS
endin
        
</CsInstruments>

<CsScore>
i 1 0 [3600*24*7]
</CsScore>


</CsoundSynthesizer>
