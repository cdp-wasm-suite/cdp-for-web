<CsoundSynthesizer>

<CsOptions>
-d -n
</CsOptions>

<CsInstruments>
; Filter Shaper — Cabbage examples (Iain McCurdy): Effects/Filters/FilterShaper.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; FilterShaper.csd
; ; Iain McCurdy, 2015
; 
; ; Gestural shaping using rspline random function generators applied to lowpass filter, highpass filter, panning and amplitude
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

;sr is set by the host
ksmps = 32
nchnls = 2
0dbfs = 1

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "RateMin", 1, 2, 0.5, 0.01, 20   ; Min
chn_k "RateMax", 1, 2, 3, 0.01, 20   ; Max
chn_k "Bypass", 1, 1, 0, 0, 1   ; Bypass
; @group PANNING
chn_k "PanWidth", 1, 2, 1, 0, 1   ; Width
chn_k "PanDepth", 1, 2, 1, 0, 1   ; Depth
; @group AMPLITUDE
chn_k "AmpMin", 1, 2, 0.4, 0, 2   ; Min.
chn_k "AmpMax", 1, 2, 0.8, 0, 2   ; Max.
; @group LOWPASS FILTER
chn_k "LPFtype", 1, 1, 3, 1, 5   ; 1 Bypass · 2 6 db/oct · 3 12 db/oct · 4 24 db/oct · 5 Resonant
chn_k "LPFres", 1, 2, 0.3, 0, 1   ; Res.
chn_k "LPFmin", 1, 2, 6, 4, 14   ; Min.
chn_k "LPFmax", 1, 2, 14, 4, 14   ; Max.
; @group HIGHPASS FILTER
chn_k "HPFtype", 1, 1, 3, 1, 5   ; 1 Bypass · 2 6 db/oct · 3 12 db/oct · 4 24 db/oct · 5 Resonant
chn_k "HPFres", 1, 2, 0.3, 0, 1   ; Res.
chn_k "HPFmin", 1, 2, 4, 4, 14   ; Min.
chn_k "HPFmax", 1, 2, 6, 4, 14   ; Max.

instr 1                                                         
 kRateMin    chnget "RateMin"
 kRateMax    chnget "RateMax"
 kLPFtype    chnget "LPFtype"
 kLPFres    chnget "LPFres"
 kLPFmin    chnget "LPFmin"
 kLPFmax    chnget "LPFmax"

 kHPFtype    chnget "HPFtype"
 kHPFres    chnget "HPFres"
 kHPFmin    chnget "HPFmin"
 kHPFmax    chnget "HPFmax"

 kPanWidth    chnget "PanWidth"
 kPanDepth    chnget "PanDepth"

 kAmpMin    chnget "AmpMin"
 kAmpMax    chnget "AmpMax"

 kBypass    chnget    "Bypass"
 
 aL inch 1
 aR inch 2
 
 if kBypass==1 then
      outch 1, aL
      outch 2, aR
      kgoto BYPASS
 endif
 
 ;aL    vco2    0.1,100
 ;aR    vco2    0.1,100
 
 kLPFoct    rspline    kLPFmin,kLPFmax,kRateMin,kRateMax
 kHPFoct    rspline    5,14,kRateMin,kRateMax

 kLPFoct    limit    kLPFoct,4,14
 kHPFoct    limit    kHPFoct,4,14
 
 if kLPFtype==2 then
  aL    tone    aL,cpsoct(kLPFoct)
  aR    tone    aR,cpsoct(kLPFoct)
 elseif kLPFtype==3 then
  aLPFoct    interp    kLPFoct
  aL    butlp    aL,cpsoct(aLPFoct)
  aR    butlp    aR,cpsoct(aLPFoct)
 elseif kLPFtype==4 then
  aLPFoct    interp    kLPFoct
  aL    butlp    aL,cpsoct(aLPFoct)
  aR    butlp    aR,cpsoct(aLPFoct)
  aL    butlp    aL,cpsoct(aLPFoct)
  aR    butlp    aR,cpsoct(aLPFoct)
 elseif kLPFtype==5 then
  aL    moogladder    aL,cpsoct(kLPFoct),kLPFres
  aR    moogladder    aR,cpsoct(kLPFoct),kLPFres
 endif

 if kHPFtype==2 then
  aL    atone    aL,cpsoct(kHPFoct)
  aR    atone    aR,cpsoct(kHPFoct)
 elseif kHPFtype==3 then
  aHPFoct    interp    kHPFoct
  aL    buthp    aL,cpsoct(aHPFoct)
  aR    buthp    aR,cpsoct(aHPFoct)
 elseif kHPFtype==4 then
  aHPFoct    interp    kHPFoct
  aL    buthp    aL,cpsoct(aHPFoct)
  aR    buthp    aR,cpsoct(aHPFoct)
  aL    buthp    aL,cpsoct(aHPFoct)
  aR    buthp    aR,cpsoct(aHPFoct)
 elseif kHPFtype==5 then
  aL    bqrez    aL,cpsoct(kHPFoct),1+(kHPFres*40),1
  aR    bqrez    aR,cpsoct(kHPFoct),1+(kHPFres*40),1
 endif

 aPan    rspline    -kPanWidth, kPanWidth, kRateMin, kRateMax
 aPan    =    (aPan*0.5) + 0.5 
 aOutL  =     aL * sin((aPan + 0.5) * $M_PI_2)
 aOutR  =     aR * cos((aPan + 0.5) * $M_PI_2)

 if kPanDepth>0 then
  aOutL    vdelay    aOutL, 0.1+(aPan*kPanDepth*3), 20
  aOutR    vdelay    aOutR, 0.1+((1-aPan)*kPanDepth*3), 20
 endif

 aAmp    rspline    kAmpMin, kAmpMax, kRateMin, kRateMax

    outch 1, aOutL*aAmp
    outch 2, aOutR*aAmp
 BYPASS:
endin

</CsInstruments>

<CsScore>                                              
i 1 0 [60*60*24*7]
</CsScore>

</CsoundSynthesizer>
