<CsoundSynthesizer>

<CsOptions>
-d -n
</CsOptions>

<CsInstruments>
; Ball in a Box — Cabbage examples (Iain McCurdy): Effects/Reverbs/Ball_in_a_Box.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; Ball_in_a_Box.csd
; ; Written by Iain McCurdy, 2015
; 
; ; Ball in a Box is a physical model reverb based on the notional idea of a ball (sound) within a bax (reverberant space)
; 
; ; Room Size (X, Y, Z)        -    room size in metres
; ; Source Location (X, Y, Z)    -    location of the sound as a ratio 0 to 1 of the entire space
; ; Receive Location (X, Y, Z)    -    receiver location - in metres - from the centre of the space
; ; Reverb Decay            -    main decay of the resonator (default: 0.99)
; ; High Frequency Diffusion    -    is the coefficient of diffusion at the walls, which regulates the amount of diffusion (0-1, where 0 = no diffusion, 1 = maximum diffusion - default: 1)
; ; Direct Signal Attenuation    -    the attenuation of the direct signal (0-1, default: 0.5)
; ; Early Reflection Diffusion    -    the attenuation coefficient of the early reflections (0-1, default: 0.8)
; ; Pick-up Separation        -    the distance in meters between the two pickups (your ears, for example - default: 0.3)
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

; sr set by host
ksmps         =     32
nchnls         =     2
0dbfs        =    1

;Author: Iain McCurdy (2015)

; ---- parameters (were GUI controls): automatable in the node ----
; @group Room Size X
chn_k "rx", 1, 2, 5, 0.1, 20   ; rx
chn_k "ry", 1, 2, 6, 0.1, 20   ; ry
chn_k "rz", 1, 2, 4, 0.1, 20   ; rz
; @group Source Location X
chn_k "srcx", 1, 2, 0.131, 0, 1   ; srcx
chn_k "srcy", 1, 2, 0.243, 0, 1   ; srcy
chn_k "srcz", 1, 2, 0.717, 0, 1   ; srcz
; @group Receive Location X
chn_k "rcvx", 1, 2, 7.331, -10, 10   ; rcvx
chn_k "rcvy", 1, 2, -3.973, -10, 10   ; rcvy
chn_k "rcvz", 1, 2, 6.791, -10, 10   ; rcvz
; @group Dry/Wet Mix
chn_k "mix", 1, 2, 0.5, 0, 1   ; mix
chn_k "level", 1, 2, 0.5, 0, 1   ; level
; @group Reverb Decay
chn_k "decay", 1, 2, 0.3, 0.01, 1   ; decay
chn_k "diff", 1, 2, 1, 0.01, 1   ; diff
chn_k "hydecay", 1, 2, 0.1, 0.001, 1   ; hydecay
chn_k "direct", 1, 2, 0.5, 0, 1   ; direct
chn_k "early_diff", 1, 2, 0.8, 0, 1   ; early_diff
chn_k "rdistance", 1, 2, 0.3, 0.001, 9   ; rdistance

instr    1    ; read widgets
 gkrx        chnget    "rx"        
 gkry           chnget    "ry"        
 gkrz           chnget    "rz"        
 gksrcx         chnget    "srcx"      
 gksrcy         chnget    "srcy"      
 gksrcz         chnget    "srcz"      
 gkdiff         chnget    "diff"      
 gkdecay        chnget    "decay"     
 gkrdistance    chnget    "rdistance" 
 gkhydecay      chnget    "hydecay"   
 gkdirect       chnget    "direct"    
 gkearly_diff   chnget    "early_diff"
 gkrcvx         chnget    "rcvx"      
 gkrcvy         chnget    "rcvy"      
 gkrcvz         chnget    "rcvz"
 gkmix          chnget    "mix"
 gklevel    chnget    "level"
endin

instr    2    ;REVERB
 aL inch 1
 aR inch 2 ; read 
 kSwitch        changed        gkrx, gkry, gkrz, gksrcx, gksrcy, gksrcz, gkdiff, gkdecay, gkrdistance, gkhydecay, gkdirect, gkearly_diff, gkrcvx, gkrcvy, gkrcvz    ;GENERATE A MOMENTARY '1' PULSE IN OUTPUT 'kSwitch' IF ANY OF THE SCANNED INPUT VARIABLES CHANGE. (OUTPUT 'kSwitch' IS NORMALLY ZERO)
 if    kSwitch=1    then    ;IF kSwitch=1 THEN
     reinit    UPDATE        ;BEGIN A REINITIALIZATION PASS FROM LABEL 'UPDATE'
 endif                ;END OF CONDITIONAL BRANCHING
 UPDATE:                ;A LABEL
 irx        init    i(gkrx)    ;CREATE I-RATE VARIABLES FROM K-RATE VARIABLES
 iry        init    i(gkry) ;CREATE I-RATE VARIABLES FROM K-RATE VARIABLES
 irz        init    i(gkrz) ;CREATE I-RATE VARIABLES FROM K-RATE VARIABLES
 ksrcx        init    i(gksrcx) * irx    ;THE ACTUAL LOCATION OF THE SOURCE SOUND IS DEFINED RELATIVE TO THE SIZE OF THE ROOM
 ksrcy        init    i(gksrcy) * iry    ;THE ACTUAL LOCATION OF THE SOURCE SOUND IS DEFINED RELATIVE TO THE SIZE OF THE ROOM
 ksrcz        init    i(gksrcz) * irz    ;THE ACTUAL LOCATION OF THE SOURCE SOUND IS DEFINED RELATIVE TO THE SIZE OF THE ROOM
 idiff        init    i(gkdiff) ;CREATE I-RATE VARIABLES FROM K-RATE VARIABLES
 giBaboVals    ftgen    1, 0, 8, -2, i(gkdecay), i(gkhydecay), i(gkrcvx), i(gkrcvy), i(gkrcvz), i(gkrdistance), i(gkdirect), i(gkearly_diff)
 aRvbL, aRvbR    babo    aL + aR, ksrcx, ksrcy, ksrcz, irx, iry, irz, idiff, giBaboVals    ;BABO REVERBERATOR
 rireturn            ;RETURN TO PERFORMANCE TIME PASSES
         outch 1, ((aRvbL*gkmix)+(aL*(1-gkmix)))*gklevel
         outch 2, ((aRvbR*gkmix)+(aR*(1-gkmix)))*gklevel
endin

        
</CsInstruments>

<CsScore>
i 1 0   3600
i 2 0.1 3600    ;REVERB INSTRUMENT PLAYS FOR 1 HOUR (AND KEEPS PERFORMANCE GOING)
</CsScore>

</CsoundSynthesizer>
