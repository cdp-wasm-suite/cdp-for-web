<CsoundSynthesizer>
<CsOptions>
-d -n
</CsOptions>
<CsInstruments>
; Lo Fi — Cabbage examples (Iain McCurdy): Effects/Distortion/LoFi.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; LoFi.csd
; ; Written by Iain McCurdy, 2012.
; Adapted for cdp-web (GUI controls → chn_k parameters; defaults adjusted to sound offline). The original GUI section is not included.

;sr is set by the host
ksmps = 32
nchnls = 2
0dbfs = 1

;Iain McCurdy, 2012
;http://iainmccurdy.org/csound.html


; ---- parameters (were GUI controls): automatable in the node ----
chn_k "bits", 1, 2, 5, 1, 16   ; Bits
chn_k "fold", 1, 2, 6, 1, 1024   ; Foldover
chn_k "level", 1, 2, 1, 0, 1   ; Level

opcode  LoFi,a,akk
    ain,kbits,kfold xin                                 ; READ IN INPUT ARGUMENTS
    kvalues pow     2, kbits                            ; RAISES 2 TO THE POWER OF kbitdepth. THE OUTPUT VALUE REPRESENTS THE NUMBER OF POSSIBLE VALUES AT THAT PARTICULAR BIT DEPTH
    aout    =       (int((ain/0dbfs)*kvalues))/kvalues  ; BIT DEPTH REDUCE AUDIO SIGNAL
    aout    fold    aout, kfold                         ; APPLY SAMPLING RATE FOLDOVER
            xout    aout                                ; SEND AUDIO BACK TO CALLER INSTRUMENT
endop

instr 1 
kbits     chnget  "bits"
kfold     chnget  "fold"
klevel    chnget  "level"
a1 inch 1
a2 inch 2
kporttime linseg  0, 0.001, 0.01
kfold     portk   kfold, kporttime
a1        LoFi    a1, kbits * 0.6, kfold
a2        LoFi    a2, kbits * 0.6, kfold
a1        =       a1 * klevel
a2        =       a2 * klevel
          outch 1, a1
          outch 2, a2
endin

</CsInstruments>

<CsScore>
i 1 0 [60*60*24*7]
</CsScore>

</CsoundSynthesizer>
