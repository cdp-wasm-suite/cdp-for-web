<CsoundSynthesizer>

<CsOptions>
-d -n
</CsOptions>

<CsInstruments>
; waveset — Cabbage examples (Iain McCurdy): Effects/Time/waveset.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; waveset.csd
; 
; ; 'freeze' is not technically a freeze but instead a very large number of repeats.
; 
; ; Waveset opcode can be reinitialised by three different methods:
; ; Manually, using the 'Reset' button,
; ; by a built-in metronome, the rate of which can be adjusted by the user
; ; or by the dynamics of the input sound (the threshold of this dynamic triggereing can be adjusted by the user)
; ; 'Metro' resetting is disabled when 'Metro Rate' = 0
; ; 'Threshold' (retrigering by input signal dynamics) is disabled when 'Threshold' = 1 (maximum setting)
; ; (resetting the opcode will reset its internal buffer and cancel out any time displacement induced by wavelet repetitions)
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

; sr set by host
ksmps         =     32    ;NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls         =     2    ;NUMBER OF CHANNELS (2=STEREO)
0dbfs        =    1

;Author: Iain McCurdy (2012)

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "repeats", 1, 1, 1, 1, 100   ; Repeats
chn_k "mult", 1, 1, 1, 1, 100   ; Mult.
chn_k "freeze", 1, 1, 0, 0, 1   ; Freeze
chn_k "reset", 1, 1, 0, 0, 1   ; Reset
chn_k "thresh", 1, 2, 1, 0, 1   ; Threshold
chn_k "rate", 1, 2, 0, 0, 5   ; Metro Rate
chn_k "level", 1, 2, 0.7, 0, 1   ; Level

instr    1
    krep        chnget    "repeats"                ;READ WIDGETS...
    kmult        chnget    "mult"                    ;
    klevel        chnget    "level"                    ;
    kreset        chnget    "reset"                    ;
    kthresh        chnget    "thresh"                ;
    krate        chnget    "rate"                    ;
    ktrigger    trigger    kreset,0.5,0            ;
    kmetro        metro    krate, 0.99
    kfreeze        chnget    "freeze"
    ;asigL, asigR    diskin2    "Songpan.wav",1,0,1            ;USE SOUND FILE FOR TESTING
    asigL inch 1
    asigR inch 2
    krms        rms    (asigL+asigR)*0.5
    kDynTrig    trigger    krms,kthresh,0

    if (ktrigger+kmetro+kDynTrig)>0 then
     reinit UPDATE
    endif
    UPDATE:
    aL         waveset     asigL,(krep*kmult)+(kfreeze*1000000000),5*60*sr        ;PASS THE AUDIO SIGNAL THROUGH waveset OPCODE. Input duration is defined in samples - in this example the expression given equats to a 5 minute buffer
    aR         waveset     asigR,(krep*kmult)+(kfreeze*1000000000),5*60*sr        ;PASS THE AUDIO SIGNAL THROUGH waveset OPCODE. Input duration is defined in samples - in this example the expression given equats to a 5 minute buffer
    rireturn
            outch 1, aL*klevel
            outch 2, aR*klevel ;WAVESET OUTPUT ARE SENT TO THE SPEAKERS
endin
        
</CsInstruments>

<CsScore>
i 1 0 [3600*24*7]
</CsScore>


</CsoundSynthesizer>
