<CsoundSynthesizer>

<CsOptions>   
-dm0 -n
</CsOptions>

<CsInstruments>
; Buffer Freeze — Cabbage examples (Iain McCurdy): Effects/Spectral/BufferFreeze.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; BufferFreeze.csd
; ; Written by Iain McCurdy, 2014, updated 2016
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

; sr set by host
ksmps         =     16    ; NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls         =     2    ; NUMBER OF CHANNELS
0dbfs        =    1    ; MAXIMUM AMPLITUDE
             
giDispBuffer    ftgen    1,0, -600,-2, 0    ; define live audio buffer table for display. It makes sense if this corresponds to the display size in pixels.
giAudBuffer    ftgen    2,0, 2^18,10, 0    ; define live audio buffer table

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "ptr", 1, 2, 1, 0, 1   ; ptr
chn_k "freeze", 1, 1, 0, 0, 1   ; Freeze
chn_k "InGain", 1, 2, 1, 0, 8   ; Input Gain
chn_k "DryGain", 1, 2, 1, 0, 8   ; Dry Gain
chn_k "FreezeGain", 1, 2, 1, 0, 8   ; Freeze Gain
chn_k "FFTSize", 1, 1, 4, 1, 7   ; 1 128 · 2 256 · 3 512 · 4 1024 · 5 2048 · 6 4096 · 7 8192
chn_k "PtrRand", 1, 2, 0, 0, 1   ; Ptr.Rand.
chn_k "Transpose", 1, 2, 0, -24, 24   ; Transpose
chn_k "TransRand", 1, 2, 0, 0, 24   ; Trans.Rand.

instr    1
    aL inch 1
    aR inch 2
    kfreeze    chnget    "freeze"

    koffset    init    0    
    kInGain    chnget    "InGain"
    aL    *=    kInGain
    aR    *=    kInGain
    kDryGain    chnget    "DryGain"
    kFreezeGain    chnget    "FreezeGain"
        
    if kfreeze==0 then                            ; if writing to table mode...

     ; write audio to table
     aptr    phasor    sr/ftlen(giAudBuffer)                
        tablew    aL,aptr,giAudBuffer,1

    koffset            downsamp    aptr                ; amount of offset added to freeze read pointer (NB. audio buffer does not scroll)
    
    if metro(sr*ftlen(giDispBuffer)/ftlen(giAudBuffer))==1 then        ; update according to size of display table and size of audio buffer     
         tablew    k(aL),ftlen(giDispBuffer),giDispBuffer            ; write current audio sample value (as a downsampled krate value) to table
         
     ; SHUNT ENTIRE TABLE CONTENTS ONE STEP TO THE RIGHT
     kcount    =    0
     loop:
     kval    table    kcount+1,giDispBuffer
         tablew    kval,kcount,giDispBuffer
     looplt    kcount,1,ftlen(giDispBuffer),loop    

            chnset    "tableNumber(1)", "table"                    ; update table display    

    endif
             outch 1, aL*kDryGain
             outch 2, aR*kDryGain
     
    else                                    ; otherwise freeze/read mode
    
     kptr    chnget    "ptr"
     kporttime linseg 0,0.001,0.01
     kptr portk kptr, kporttime
     kPtrRand    gauss    chnget:k("PtrRand")
     kptr    wrap    kptr+koffset+kPtrRand,0,1
     kFFTSize    chnget    "FFTSize"
     kFFTSize    init    4
     kPitch    =    semitone( chnget:k("Transpose") + gauss:k(chnget:k("TransRand")) )
     if changed(kFFTSize)==1 then
      reinit UPDATE
     endif
     UPDATE:
     iFFTSize    =    2^(i(kFFTSize)+6)
     asig     mincer     a(kptr*(ftlen(giAudBuffer)/sr)), kFreezeGain, kPitch, giAudBuffer, 0, iFFTSize
     rireturn 
        outch 1, asig
        outch 2, asig

    endif

endin

</CsInstruments>

<CsScore>
i 1 0 [3600*24*7]
</CsScore>

</CsoundSynthesizer>
