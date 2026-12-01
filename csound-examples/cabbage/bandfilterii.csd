<CsoundSynthesizer>

<CsOptions>
-dm0 -n -+rtmidi=NULL -M0
</CsOptions>

<CsInstruments>
; Band Filter II — Cabbage examples (Iain McCurdy): Effects/Filters/BandFilterII.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; BandFilterII.csd
; ; Written by Iain McCurdy, 2015.
; 
; ; Modify filter limits using the xypad
; 
; ; The limit double slider is more just for display.
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

;sr is set by host
ksmps   =   32
nchnls  =   2
0dbfs   =   1

; Author: Iain McCurdy (2015)

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "TestSound", 1, 1, 0, 0, 1   ; Test Sound
chn_k "shift", 1, 2, 0.5, 0, 1   ; x:cutoff y:bandwidth X
chn_k "width", 1, 2, 0.5, 0, 1   ; x:cutoff y:bandwidth Y
chn_k "HPF_active", 1, 1, 1, 0, 1   ; HPF Active
chn_k "HPF_type", 1, 1, 2, 1, 6   ; 1 6dB/oct · 2 12dB/oct · 3 24dB/oct · 4 36dB/oct · 5 48dB/oct · 6 R…
chn_k "HPF_res", 1, 2, 0, 0, 1   ; Res
chn_k "LPF_active", 1, 1, 1, 0, 1   ; LPF Active
chn_k "LPF_type", 1, 1, 2, 1, 6   ; 1 6dB/oct · 2 12dB/oct · 3 24dB/oct · 4 36dB/oct · 5 48dB/oct · 6 R…
chn_k "LPF_res", 1, 2, 0, 0, 1   ; Res
chn_k "PassRej", 1, 1, 1, 1, 3   ; 1 Bandpass · 2 Bandreject · 3 Bypass
chn_k "Smoothing", 1, 2, 0.03, 0, 0.1   ; Smoothing
chn_k "Gain", 1, 2, 1, 0, 1   ; Gain

opcode HighpassNetwork, aa, aakkk
 aL,aR,kHPF,kHPF_res,kHPF_type  xin
 if kHPF_type==1 then 
  aL      atone                aL, cpsoct(kHPF)
  aR      atone                aR, cpsoct(kHPF)
 elseif kHPF_type==2 then 
  aL      buthp                aL, cpsoct(kHPF)
  aR      buthp                aR, cpsoct(kHPF)
 elseif kHPF_type==3 then 
  aL      buthp                aL, cpsoct(kHPF)
  aR      buthp                aR, cpsoct(kHPF)
  aL      buthp                aL, cpsoct(kHPF)
  aR      buthp                aR, cpsoct(kHPF)
 elseif kHPF_type==4 then 
  aL      buthp                aL, cpsoct(kHPF)
  aR      buthp                aR, cpsoct(kHPF)
  aL      buthp                aL, cpsoct(kHPF)
  aR      buthp                aR, cpsoct(kHPF)
  aL      buthp                aL, cpsoct(kHPF)
  aR      buthp                aR, cpsoct(kHPF)
 elseif kHPF_type==5 then 
  aL      buthp                aL, cpsoct(kHPF)
  aR      buthp                aR, cpsoct(kHPF)
  aL      buthp                aL, cpsoct(kHPF)
  aR      buthp                aR, cpsoct(kHPF)
  aL      buthp                aL, cpsoct(kHPF)
  aR      buthp                aR, cpsoct(kHPF)
  aL      buthp                aL, cpsoct(kHPF)
  aR      buthp                aR, cpsoct(kHPF)
 elseif kHPF_type==6 then  
  aL      bqrez                aL, cpsoct(kHPF), 1 + (kHPF_res * 40), 1
  aR      bqrez                aR, cpsoct(kHPF), 1 + (kHPF_res * 40), 1
 endif
          xout                 aL, aR
endop

opcode LowpassNetwork,aa,aakkk
 aL,aR,kLPF,kLPF_res,kLPF_type  xin
 if kLPF_type==1 then                                           
  aL          tone             aL, cpsoct(kLPF)                                
  aR          tone             aR, cpsoct(kLPF)
 elseif kLPF_type==2 then 
  aL          butlp            aL, cpsoct(kLPF)
  aR          butlp            aR, cpsoct(kLPF)
 elseif kLPF_type==3 then 
  aL          butlp            aL, cpsoct(kLPF)
  aR          butlp            aR, cpsoct(kLPF)
  aL          butlp            aL, cpsoct(kLPF)
  aR          butlp            aR, cpsoct(kLPF)
 elseif kLPF_type==4 then 
  aL          butlp            aL, cpsoct(kLPF)
  aR          butlp            aR, cpsoct(kLPF)
  aL          butlp            aL, cpsoct(kLPF)
  aR          butlp            aR, cpsoct(kLPF)
  aL          butlp            aL, cpsoct(kLPF)
  aR          butlp            aR, cpsoct(kLPF)
 elseif kLPF_type==5 then 
  aL          butlp            aL, cpsoct(kLPF)
  aR          butlp            aR, cpsoct(kLPF)
  aL          butlp            aL, cpsoct(kLPF)
  aR          butlp            aR, cpsoct(kLPF)
  aL          butlp            aL, cpsoct(kLPF)
  aR          butlp            aR, cpsoct(kLPF)
  aL          butlp            aL, cpsoct(kLPF)
  aR          butlp            aR, cpsoct(kLPF)
 elseif kLPF_type==6 then
  aL          moogladder       aL,cpsoct(kLPF),kLPF_res
  aR          moogladder       aR,cpsoct(kLPF),kLPF_res
 endif
              xout             aL, aR
endop

instr   1
 kshift       chnget           "shift"
 kwidth       chnget           "width"
 kgain        chnget           "Gain"
 kPassRej     chnget           "PassRej"
 kPassRej     init             1
 kTestSound   chnget           "TestSound"
 kSmoothing   chnget           "Smoothing"
 
 kLPF_type    chnget           "LPF_type"
 kHPF_type    chnget           "HPF_type"
 kLPF_type    init             2
 kHPF_type    init             2
 kLPF_res     chnget           "LPF_res"
 kHPF_res     chnget           "HPF_res"

 kLPF_active  chnget           "LPF_active"
 kHPF_active  chnget           "HPF_active"

 if changed(kHPF_type)==1 then
  if kHPF_type==6 then
              chnset           "visible(1)", "HPF_resID"
  else
              chnset           "visible(0)", "HPF_resID"
  endif
 endif  

 if changed(kLPF_type)==1 then
  if kLPF_type==6 then
              chnset           "visible(1)", "LPF_resID"
  else
              chnset           "visible(0)", "LPF_resID"
  endif
 endif  

 kLim1        limit            scale:k(limit:k(kshift - (kwidth * kshift),0,1), 14, 4), 4, 14
 kLim2        limit            scale:k(limit:k(kshift + (kwidth * kshift),0,1), 14, 4), 4, 14
 
              chnset           kLim1,"Lim1"
              chnset           kLim2,"Lim2"

 if kTestSound==1 then
  aL          pinkish          0.5                      ; use for testing
  aR          pinkish          0.5                      ; use for testing
 else
  aL inch 1
  aR inch 2
 endif
 
 kporttime    linseg           0, 0.01, 1
 kporttime    *=               kSmoothing
 kLim1        portk            kLim1, kporttime
 kLim2        portk            kLim2, kporttime
 
 if kPassRej==1 then
  if kHPF_active==1 then
   aL,aR      HighpassNetwork  aL, aR, kLim1, kHPF_res, kHPF_type
  endif
  if kLPF_active==1 then
   aL,aR    LowpassNetwork     aL, aR, kLim2, kLPF_res, kLPF_type
  endif
 elseif kPassRej==2 then
  if kHPF_active==1 then
   aL1,aR1  HighpassNetwork    aL, aR, kLim2, kHPF_res, kHPF_type
  endif
  if kLPF_active==1 then  
   aL2,aR2  LowpassNetwork     aL, aR, kLim1, kLPF_res, kLPF_type
  endif
  aL1, aR1, aL2, aR2  init    0
  aL        sum                aL1, aL2
  aR        sum                aR1, aR2
            clear              aL1, aR1, aL2, aR2
 endif

            outch 1, aL * kgain
            outch 2, aR * kgain

endin

</CsInstruments>

<CsScore>
i 1 0 [3600*24*7]
</CsScore>

</CsoundSynthesizer>
