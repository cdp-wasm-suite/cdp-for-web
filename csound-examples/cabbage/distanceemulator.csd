<CsoundSynthesizer>

<CsOptions>
-dm0 -n
</CsOptions>

<CsInstruments>
; Distance Emulator — Cabbage examples (Iain McCurdy): Effects/Reverbs/DistanceEmulator.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; DistanceEmulator.csd
; ; Written by Iain McCurdy, 2015
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

; sr set by host
ksmps         =     32    ;NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls         =     2    ;NUMBER OF CHANNELS (2=STEREO)
0dbfs        =    1


; ---- parameters (were GUI controls): automatable in the node ----
chn_k "Amp1", 1, 2, 1, 0, 1   ; Amp.1
chn_k "Amp2", 1, 2, 0.25, 0, 1   ; Amp.2
chn_k "Rvb1", 1, 2, 0, 0, 1   ; Rvb.1
chn_k "Rvb2", 1, 2, 1, 0, 1   ; Rvb.2
chn_k "RvbSize", 1, 2, 0.8, 0, 0.999   ; Size
chn_k "RvbLPF", 1, 2, 5000, 20, 20000   ; RvbLPF
chn_k "LPF1", 1, 2, 0, 0, 1   ; LPF.1
chn_k "LPF2", 1, 2, 1, 0, 1   ; LPF.2
chn_k "LPF_CF", 1, 2, 5000, 20, 20000   ; Cutoff
chn_k "HPF1", 1, 2, 0, 0, 1   ; HPF.1
chn_k "HPF2", 1, 2, 1, 0, 1   ; HPF.2
chn_k "HPF_CF", 1, 2, 150, 20, 20000   ; Cutoff
chn_k "Wid1", 1, 2, 1, 0, 1   ; Width
chn_k "Wid2", 1, 2, 1, 0, 1   ; Width
chn_k "Mor", 1, 2, 0, 0, 1   ; Morph

instr    1
 kPortTime    linseg    0,0.001,0.2
 kAmp1        chnget    "Amp1"
 kAmp2        chnget    "Amp2"
 kRvb1        chnget    "Rvb1"
 kRvb2        chnget    "Rvb2"
 kRvbSize    chnget    "RvbSize"
 kRvbLPF    chnget    "RvbLPF"
 kLPF1        chnget    "LPF1"
 kLPF2        chnget    "LPF2"
 kLPF_CF    chnget    "LPF_CF"
 kHPF1        chnget    "HPF1"
 kHPF2        chnget    "HPF2"
 kHPF_CF    chnget    "HPF_CF"
 kWid1        chnget    "Wid1"
 kWid2        chnget    "Wid2"
 kMor        chnget    "Mor"
 kMor        portk    kMor,kPortTime
 
 aL inch 1
 aR inch 2
 ;aL,aR    diskin2    "ClassicalGuitar.wav",1,0,1
 
 kAmp    ntrpol    kAmp1,kAmp2,kMor
 kRvb    ntrpol    kRvb1,kRvb2,kMor
 kLPF    ntrpol    kLPF1,kLPF2,kMor
 kHPF    ntrpol    kHPF1,kHPF2,kMor
 kWid    ntrpol    kWid1,kWid2,kMor
 kHPF    pow    kHPF,0.2
 kLPF    pow    kLPF,0.2
 
 aL    *=    kAmp^2
 aR    *=    kAmp^2

 aLPF_L    butlp    aL,kLPF_CF
 aLPF_R    butlp    aR,kLPF_CF
 aL        ntrpol        aL,aLPF_L,kLPF 
 aR        ntrpol        aR,aLPF_R,kLPF 
     
 aHPF_L    buthp    aL,kHPF_CF
 aHPF_R    buthp    aR,kHPF_CF
 aL        ntrpol        aL,aHPF_L,kHPF 
 aR        ntrpol        aR,aHPF_R,kHPF 

 aRvbL,aRvbR    reverbsc    aL,aR,kRvbSize,kRvbLPF
 aL        ntrpol        aL,aRvbL,kRvb 
 aR        ntrpol        aR,aRvbR,kRvb 
 
 aWidL        ntrpol        aL,(aL+aR)*0.75,kWid
 aWidR        ntrpol        aR,(aL+aR)*0.75,kWid
 aL        =        aWidL
 aR        =        aWidR
 
     outch 1, aL
     outch 2, aR
 
 

endin
        
</CsInstruments>

<CsScore>
i 1 0 [3600*24*7]
</CsScore>

</CsoundSynthesizer>
