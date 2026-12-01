<CsoundSynthesizer>

<CsOptions>
-d -n
</CsOptions>

<CsInstruments>
; Exciter — Cabbage examples (Iain McCurdy): Effects/Dynamics/Exciter.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; Exciter.csd
; ; Written by Iain McCurdy, 2015.
; 
; ; An exciter is a device that uses harmonic distortion to add a high frequency shimmer to a signal. It is a common tool in mastering.
; ; Csound includes an opcode called 'exciter' which is an implementation of the 'Calf' exciter plugin.
; ; 'Frequency' and 'Ceiling' define the frequency range across which harmonics will be created.
; ; We also have control over the amount of harmonics created and the blend between the 2nd and 3rd order harmonics.
; ; The effect of these parameters is subtle and the user might find it useful to at first set 'Dry/Wet Mix' to maximum (100% wet) in order to hear the effect more clearly.
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

; sr set by host
ksmps  =  32
nchnls =  2
0dbfs  =  1

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "freq", 1, 2, 3000, 20, 20000   ; Frequency
chn_k "ceil", 1, 2, 20000, 20, 20000   ; Ceiling
chn_k "harms", 1, 2, 10, 0.1, 10   ; Harmonics
chn_k "blend", 1, 2, 10, -10, 10   ; Blend
chn_k "mix", 1, 2, 0.5, 0, 1   ; Mix
chn_k "level", 1, 2, 0.5, 0, 1   ; Level

instr 1
 kporttime  linseg    0, 0.001, 0.05                      ; ramping up value used for portamento time                                                   
 kfreq      chnget    "freq"                              ; read in widgets
 kceil      chnget    "ceil"
 kharms     chnget    "harms"
 kblend     chnget    "blend"
 klevel     chnget    "level"
 kmix       chnget    "mix"
 kmix       portk     kmix, kporttime
 klevel     portk     klevel, kporttime
 
 a1 inch 1
 a2 inch 2
; a1,a2      diskin2  "ClassicalGuitar.wav",1,0,1         ; test with a sound file
 
 aE1        exciter    a1, kfreq, kceil, kharms, kblend
 aE2        exciter    a1, kfreq, kceil, kharms, kblend

 a1         ntrpol     a1, aE1, kmix                      ; dry/wet mix
 a2         ntrpol     a2, aE2, kmix
            outch 1, a1*klevel
            outch 2, a2*klevel ; send to outputs and apply amplitude level control
endin

</CsInstruments>

<CsScore>                                              
i 1 0 [60*60*24*7]                                        ; play note for a week
</CsScore>

</CsoundSynthesizer>
