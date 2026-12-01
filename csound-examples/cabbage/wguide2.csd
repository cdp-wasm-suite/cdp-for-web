<CsoundSynthesizer>

<CsOptions>
-dm0 -n
</CsOptions>

<CsInstruments>
; wguide2 — Cabbage examples (Iain McCurdy): Effects/Filters/wguide2.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; wguide2.csd
; ; Written by Iain McCurdy, 2013.
; 
; ; For a more extensive use of this opcode see the example "Harmonics.csd"
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

;sr is set by the host
ksmps         =     32    ;NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls         =     2    ;NUMBER OF CHANNELS (2=STEREO)
0dbfs        =    1

;Author: Iain McCurdy (2012)

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "pluck", 1, 1, 0, 0, 1   ; PLUCK
chn_k "freq1", 1, 2, 160, 20, 8000   ; Freq. 1
chn_k "freq2", 1, 2, 160, 20, 8000   ; Freq. 2
chn_k "cutoff1", 1, 2, 8000, 20, 20000   ; Cutoff 1
chn_k "cutoff2", 1, 2, 8000, 20, 20000   ; Cutoff 1
chn_k "feedback1", 1, 2, 0.2, -0.999, 0.999   ; F.back 1
chn_k "feedback2", 1, 2, 0.2, -0.999, 0.999   ; F.back 2
chn_k "mix", 1, 2, 0.7, 0, 1   ; Mix
chn_k "level", 1, 2, 0.7, 0, 1   ; Level

instr    1
    kporttime    linseg    0,0.001,0.05
    gkfreq1        chnget    "freq1"                    ;READ WIDGETS...
    gkfreq1        portk    gkfreq1,kporttime
    afreq1        interp    gkfreq1
    gkfreq2        chnget    "freq2"                    ;READ WIDGETS...
    gkfreq2        portk    gkfreq2,kporttime
    afreq2        interp    gkfreq2
    gkcutoff1    chnget    "cutoff1"                ;
    gkcutoff2    chnget    "cutoff2"                ;
    gkfeedback1    chnget    "feedback1"                ;
    gkfeedback2    chnget    "feedback2"                ;
    gkmix        chnget    "mix"                    ;
    gklevel        chnget    "level"                    ;
    ;asigL, asigR    diskin2    "Seashore.wav",1,0,1            ;USE SOUND FILE FOR TESTING
    asigL inch 1
    asigR inch 2

     kFBtot    =    gkfeedback1 + gkfeedback2        ; protect against combined feedbacks greater than 0.5
     if kFBtot>0.5 then
      gkfeedback1    =    gkfeedback1 / (kFBtot*2)
      gkfeedback2    =    gkfeedback2 / (kFBtot*2)
     else
      gkfeedback1    =    gkfeedback1
      gkfeedback2    =    gkfeedback2
     endif
    
    aplk    init    0
    kpluck    chnget    "pluck"                    ; pluck button
    if changed(kpluck)==1 then
     aplk    =    1
     asigL    +=    aplk
     asigR    +=    aplk
    endif
    
    aresL    wguide2 asigL, afreq1, afreq2, gkcutoff1, gkcutoff2, gkfeedback1, gkfeedback2
    aresR    wguide2 asigR, afreq1, afreq2, gkcutoff1, gkcutoff2, gkfeedback1, gkfeedback2
    aresL    dcblock2    aresL    ;BLOCK DC OFFSET
    aresR    dcblock2    aresR    ;BLOCK DC OFFSET           
    amixL        ntrpol    asigL,aresL,gkmix
    amixR        ntrpol    asigR,aresR,gkmix
            outch 1, amixL*gklevel
            outch 2, amixR*gklevel ;WGUIDE1 OUTPUTS ARE SENT OUT
endin
        
</CsInstruments>

<CsScore>
i 1 0 [3600*24*7]
</CsScore>


</CsoundSynthesizer>
