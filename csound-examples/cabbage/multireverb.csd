<CsoundSynthesizer>

<CsOptions>
-d -n
</CsOptions>

<CsInstruments>
; Multi Reverb — Cabbage examples (Iain McCurdy): Effects/Reverbs/MultiReverb.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; MultiReverb.csd
; ; Written by Iain McCurdy, 2012
; 
; ; Reverb effect that employs screverb and freeverb opcodes.
; ; Pitch Mod. is only used by reverbsc.
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

; sr is set by host
ksmps     =     32    ;NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls     =     2    ;NUMBER OF CHANNELS (2=STEREO)
0dbfs    =    1

; Author: Iain McCurdy (2012)

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "scType", 1, 1, 1, 0, 1   ; screverb
chn_k "freeType", 1, 1, 0, 0, 1   ; freeverb
chn_k "fblvl", 1, 2, 0.8, 0, 1   ; Size
chn_k "fco", 1, 2, 0.6, 0, 1   ; Damping
chn_k "pitchm", 1, 2, 1, 0, 20   ; Pitch Mod.
chn_k "mix", 1, 2, 1, 0, 1   ; Mix
chn_k "amp", 1, 2, 1, 0, 1   ; Level

instr    1
    kscType        chnget    "scType"
    kfreeType    chnget    "freeType"
    ktype        =    (kscType==1?0:1)
    kfblvl        chnget    "fblvl"
    kfco        chnget    "fco"
    kpitchm        chnget    "pitchm"
    kmix        chnget    "mix"
    kamp        chnget    "amp"

    
    if changed(ktype)==1||timeinstk()==1 then
     Smsg    sprintfk    "visible(%d)",1-ktype
     chnset    Smsg,"pitchmID"
    endif

    ainL inch 1
    ainR inch 2
    denorm        ainL, ainR    ;DENORMALIZE BOTH CHANNELS OF AUDIO SIGNAL
    if ktype==0 then
     kfco    expcurve    kfco, 4    ;CREATE A MAPPING CURVE TO GIVE A NON LINEAR RESPONSE
     kfco    scale    kfco,20000,20    ;RESCALE 0 - 1 TO 20 TO 20000
     kSwitch        changed        kpitchm    ;GENERATE A MOMENTARY '1' PULSE IN OUTPUT 'kSwitch' IF ANY OF THE SCANNED INPUT VARIABLES CHANGE. (OUTPUT 'kSwitch' IS NORMALLY ZERO)
     if    kSwitch=1    then    ;IF kSwitch=1 THEN
        reinit    UPDATE        ;BEGIN A REINITIALIZATION PASS FROM LABEL 'UPDATE'
     endif                ;END OF CONDITIONAL BRANCHING
     UPDATE:                ;A LABEL
     arvbL, arvbR     reverbsc     ainL, ainR, kfblvl, kfco, sr, i(kpitchm)
     rireturn            ;RETURN TO PERFORMANCE TIME PASSES
    else
     arvbL, arvbR     freeverb     ainL, ainR, kfblvl, 1-kfco
    endif
    amixL        ntrpol        ainL, arvbL, kmix    ;CREATE A DRY/WET MIX BETWEEN THE DRY AND THE REVERBERATED SIGNAL
    amixR        ntrpol        ainR, arvbR, kmix    ;CREATE A DRY/WET MIX BETWEEN THE DRY AND THE REVERBERATED SIGNAL
            outch 1, amixL * kamp
            outch 2, amixR * kamp
endin
        
</CsInstruments>

<CsScore>
i 1 0 [3600*24*7]
</CsScore>

</CsoundSynthesizer>
