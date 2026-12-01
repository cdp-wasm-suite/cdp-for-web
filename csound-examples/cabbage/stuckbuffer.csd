<CsoundSynthesizer>

<CsOptions>
-n -+rtmidi=NULL -M0
;-odac -dm0
</CsOptions>

<CsInstruments>
; Stuck Buffer — Cabbage examples (Iain McCurdy): Effects/Time/StuckBuffer.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; StuckBuffer.csd
; ; Written by Iain McCurdy 2014
; 
; ; Imitates the sound of a audio stuck buffer.
; 
; ; CONTROLS
; ; Thresh.    -    probability of there being a stuck buffer
; ; Freq.Min    -    Rate of probability test (minimum)
; ; Freq.Max    -    Rate of probability test (maximum)
; ;            Threshold setting will also affect the frequency with which new buffer sizes are generated. i.e. a threshold setting of '1' will mean that a stuck buffer will be held indefinitely.
; ; Hold (button)    -    Hold the current buffer indefinitely
; ; Size.Min.    -    Random Buffer Size (minimum)
; ; Size.Max.    -    Random Buffer Size (maximum) - (these values raised to the power of 2 give the actual buffer size in samples)
; ; Intergerise (button)    - round generated buffer size values to the nearest integer. (Fractional offset of Size.Min is retained)
; ;            This option also integerises transposition values (see below)
; ; Trans.Min.    -    Random Transpose (minimum) in octaves
; ; Trans.Max.    -    Random Transpose (maximum) in octaves. Transposition is achieved by playing a stuck buffer faster or slower
; ; Quality (combobox)    -    interpolation used in playing back the buffer: none/linear/cubic.
; ;            This will affect the quality of playback when transposed. Lower quality may be desired for 'Lo Fi' effects.
; ; Width        -    width of random panning of stuck buffers
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

; sr set by host
ksmps = 32
nchnls = 2
0dbfs=1

gibufferL    ftgen    0,0,131072,2,0    ; buffer tables
gibufferR    ftgen    0,0,131072,2,0


; ---- parameters (were GUI controls): automatable in the node ----
chn_k "thresh", 1, 2, 0.4, 0, 1   ; Thresh.
chn_k "hold", 1, 1, 0, 0, 1   ; HOLD
chn_k "FreqMin", 1, 2, 2, 0.1, 100   ; Freq.Min.
chn_k "FreqMax", 1, 2, 8, 0.1, 100   ; Freq.Max.
chn_k "SizeMin", 1, 2, 10, 2, 16   ; Size.Min.
chn_k "SizeMax", 1, 2, 14, 2, 16   ; Size.Max.
chn_k "TransMin", 1, 2, 0, -7, 7   ; Trans.Min.
chn_k "TransMax", 1, 2, 0, -7, 7   ; Trans.Max.
chn_k "interp", 1, 1, 2, 1, 3   ; 1 No Interp. · 2 Linear · 3 Cubic
chn_k "PanWidth", 1, 2, 0.5, 0, 1   ; Width
chn_k "mix", 1, 2, 0.85, 0, 1   ; Mix
chn_k "level", 1, 2, 1, 0, 1   ; Level
chn_k "integer", 1, 1, 0, 0, 1   ; INTEGERISE

instr    1

 ;aInL,aInR    diskin    "ClassicalGuitar.wav",1,0,1    ; for testing
 ;aL    diskin    "MFEM.wav",1,0,1    ; for testing
 ;aR    =    aL
 aInL inch 1
 aInR inch 2

 kporttime    linseg    0,0.01,0.05    ; portamento time
 kthresh    chnget    "thresh"
 khold        chnget    "hold"
 kthresh    +=    khold        ; add hold value to threshold value
 kFreqMin    chnget    "FreqMin"
 kFreqMax    chnget    "FreqMax"
 kSizeMin    chnget    "SizeMin"
 kSizeMax    chnget    "SizeMax"
 kinteger    chnget    "integer"
 kTransMin    chnget    "TransMin"
 kTransMax    chnget    "TransMax"
 kinterp    chnget    "interp"
 kPanWidth    chnget    "PanWidth"
 kmix        chnget    "mix"
 klevel        chnget    "level"

 kwet        limit    kmix*2,0,1
 kdry        limit    2-(kmix*2),0,1
 
 kSizeMin    portk    kSizeMin,kporttime        ; smooth changes to widgets
 kSizeMax    portk   kSizeMax,kporttime    
 kTransMin    portk    kTransMin,kporttime        
 kTransMax    portk   kTransMax,kporttime    

 krate        randomh kFreqMin,kFreqMax,1    ; rate of generation of random values
 kTestVal    randomh    0,1,krate        ; generate a random value for testing
 
 ktrig    trigger    kTestVal,kthresh,1        ; if we are exiting a stuck buffer event, generate a trigger (i.e. new buffer sizes are only generated when a stuck buffer becomes unstuck)
 ksize    trandom    ktrig,kSizeMin,kSizeMax        ; generate a new buffer size when a stuck buffer unsticks

 kpan    trandom    ktrig,0.5-(kPanWidth*0.5),0.5+(kPanWidth*0.5)    ; generate a random pan value when triggered
 ktrans    trandom    ktrig,kTransMin,kTransMax            ; generate a random transposition value when triggered

 if kinteger==1 then                ; if 'INTEGERISE' is on...
  kfrac    =    frac(kSizeMin)            ; remember fractional value of Size.Min. 
  ksize    =    int(ksize)+kfrac
  ktrans    =    int(ktrans)
 endif

 ksize    limit    ksize,kSizeMin,kSizeMax        ; limit buffer size value
 if kinterp==1 then
  ksize    =    int(2 ^ ksize)            ; create power of two value (integer)
 else
  ksize    =    2 ^ ksize            ; create power of two value
 endif
 
 ktrans    limit    ktrans,kTransMin,kTransMax    ; limit transposition
 
 ; write to buffer
 
 if kTestVal>=kthresh then            ; normal
  kPhsFrq    =    sr/ksize
 else
  kPhsFrq    =    (sr*octave(ktrans))/ksize
 endif 
 
 aphsr    phasor    kPhsFrq            ; create a moving phasor
 aphsr    =    aphsr * ksize        ; reScale scope of phasor according to buffer size
 
 if kTestVal>=kthresh then        ; normal
      tablew    aInL,aphsr,gibufferL    ; write to buffer
      tablew    aInR,aphsr,gibufferR
 else                    ; stuck buffer
  if kinterp==1 then            ; choose interpolation method:
   aL    table    aphsr,gibufferL        ; none
   aR    table    aphsr,gibufferR
  elseif kinterp==2 then        ; linear
   aL    tablei    aphsr,gibufferL
   aR    tablei    aphsr,gibufferR
  else                    ; cubic
   aL    table3    aphsr,gibufferL
   aR    table3    aphsr,gibufferR
  endif
  aL    =    aL * kpan * kwet    ; pan audio
  aR    =    aR * (1-kpan) * kwet
 endif

  aL    sum    aL*kwet, aInL*kdry
  aR    sum    aR*kwet, aInR*kdry
 
     outch 1, aL*klevel
     outch 2, aR*klevel
  aL    =    0
  aR    =    0

  ; toggle GUI "STUCK" indicator
  if trigger:k(kTestVal-khold,kthresh,0)==1 then
   chnset    k(0),"STUCK"
  elseif  trigger:k(kTestVal+khold,kthresh,1)==1 then
   chnset    k(1),"STUCK"
  endif
endin

</CsInstruments>  

<CsScore>
i 1 0 3600
e
</CsScore>

</CsoundSynthesizer>
