<CsoundSynthesizer>

<CsOptions>
-n -d -+rtmidi=NULL -M0 -m0d 
</CsOptions>

<CsInstruments>
; Spectral Delay — Cabbage examples (Iain McCurdy): Effects/Time/SpectralDelay.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; SpectralDelay.csd
; ; Written by Iain McCurdy, 2016
; 
; ; This effect implements a spectral delay wherein banded analysed data - amplitudes and frequencies - can be delayed on a band by band basis
; ;  and independently for each data type.
; 
; ; Delay times are typically controlled using function tables as individual controls for each delay time would be impractical.
; ; In this example the user can choosed from 9 preset table types for delaying amplitude and frequency data.
; ; In the future I will add further tables and a user-drawable table option.
; 
; ; Max.Delay        -    Maximum delay time (before scaling by the table). This is an i-rate control.
; ; FFT Size        -    FFT size affects the quality of the effect. Small FFT sizes will result in distortions of frequency data.
; ; Feedback        -    feedback around the spectral delay is performed while the signal is stoll in the format of an f-signal
; ; Dry/Wet        -    dry/wet control of the effect
; ; Level            -    output level
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

; sr set by host
ksmps = 16
nchnls = 2
0dbfs = 1

giViewTabSize    =    -235*2
giAmpTableView    ftgen    101,0,giViewTabSize,10,1
giFrqTableView    ftgen    102,0,giViewTabSize,10,1

; Tables used purely for viewing
giV1                ftgen            201,0,giViewTabSize,-7,1,abs(giViewTabSize),0                                    ; Hi to Lo
giV2                ftgen            202,0,giViewTabSize,-7,0,abs(giViewTabSize),1                                    ; Lo to Hi
giV3                ftgen            203,0,giViewTabSize,-21,1,1                                                    ; Random
giV4                ftgen            204,0,giViewTabSize,-16,0,abs(giViewTabSize)*0.25,-4,1,abs(giViewTabSize)*0.75,4,0    ; Peak 1
giV5                ftgen            205,0,giViewTabSize,-16,0,abs(giViewTabSize)*0.125,-4,1,abs(giViewTabSize)*0.75,4,0    ; Peak 2
giV6                ftgen            206,0,giViewTabSize,-16,0,abs(giViewTabSize)*0.0125,-4,1,abs(giViewTabSize)*0.075,4,0    ; Peak 3
giV7                ftgen            207,0,giViewTabSize,-19,8,1*0.5,0,1*0.5                                        ; Comb 1
giV8                ftgen            208,0,giViewTabSize,-19,16,1*0.5,0,1*0.5                                    ; Comb 2
giV9                ftgen            209,0,giViewTabSize,-7,0.9,abs(giViewTabSize),1            ; Spring
giV9                ftgen            210,0,giViewTabSize,-7,1,abs(giViewTabSize),1            ; Flat

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "MaxDelay", 1, 2, 1, 0.01, 8   ; Max.Delay
chn_k "FFTindex", 1, 1, 3, 1, 6   ; 1 64 · 2 128 · 3 256 · 4 512 · 5 1024 · 6 2048
chn_k "Feedback", 1, 2, 0.85, 0, 1   ; Feedback
chn_k "DryWetMix", 1, 2, 1, 0, 1   ; Dry/Wet Mix
chn_k "Level", 1, 2, 0.5, 0, 1   ; Level
chn_k "AmpTable", 1, 1, 3, 1, 10   ; 1 Hi to Lo · 2 Lo to Hi · 3 Random · 4 Peak 1 · 5 Peak 2 · 6 Peak 3…
chn_k "FrqTable", 1, 1, 7, 1, 10   ; 1 Hi to Lo · 2 Lo to Hi · 3 Random · 4 Peak 1 · 5 Peak 2 · 6 Peak 3…

instr    1
 ; read in widgets
 kFFTindex        chnget                "FFTindex"
 kFFTindex        init                1
 kAmpTable        chnget                "AmpTable"
 kAmpTable        init                1
 kFrqTable        chnget                "FrqTable"
 kFrqTable        init                1
 kMaxDelay        chnget                "MaxDelay"
 kDryWetMix        chnget                "DryWetMix"
 kFeedback        chnget                "Feedback"
 kLevel            chnget                "Level"

 iFFTsizes[]    fillarray    64,128,256,512,1024,2048    ; array of FFT size values

 aL inch 1
 aR inch 2
 
 ; if changed reinitialise mechanism
 if changed(kFFTindex,kAmpTable,kFrqTable,kMaxDelay)==1 then    ; if any of the variables in the brackets change...
  reinit    RESTART                                                    ; begin a reinitialisation pass from the label
 endif
 RESTART:                                                            ; a label
 
 iFFT                =                iFFTsizes[i(kFFTindex)-1]        ; retrieve FFT size value from array
 iMaxDelay            limit            i(kMaxDelay), iFFT/sr,8            ; max.delay time must be i-rate

 iftamps1            ftgen            1,0,iFFT,-7,iMaxDelay,iFFT,0                            ; Hi to Lo
 iftamps2            ftgen            2,0,iFFT,-7,0,iFFT,iMaxDelay                            ; Lo to Hi
 iftamps3            ftgen            3,0,iFFT,-21,1,iMaxDelay                                ; Random
 iftamps4            ftgen            4,0,iFFT,-16,0,iFFT*0.25,-4,iMaxDelay,iFFT*0.75,4,0        ; Peak 1
 iftamps5            ftgen            5,0,iFFT,-16,0,iFFT*0.125,-4,iMaxDelay,iFFT*0.75,4,0    ; Peak 2
 iftamps6            ftgen            6,0,iFFT,-16,0,iFFT*0.0125,-4,iMaxDelay,iFFT*0.075,4,0    ; Peak 3
 iftamps7            ftgen            7,0,iFFT,-19,8,iMaxDelay*0.5,0,iMaxDelay*0.5            ; Comb 1
 iftamps8            ftgen            8,0,iFFT,-19,16,iMaxDelay*0.5,0,iMaxDelay*0.5            ; Comb 2
 iftamps9            ftgen            9,0,iFFT,-7,iMaxDelay-(iMaxDelay*0.1),iFFT,iMaxDelay    ; Spring
 iftamps10            ftgen            10,0,iFFT,-7,iFFT,iFFT,iFFT                                ; Flat
 
 iftfrqs1            ftgen            51,0,iFFT,-7,iMaxDelay,iFFT,0                            ; Hi to Lo        
 iftfrqs2            ftgen            52,0,iFFT,-7,0,iFFT,iMaxDelay                            ; Lo to hi
 iftfrqs3            ftgen            53,0,iFFT,-21,1,iMaxDelay                                ; Random
 iftfrqs4            ftgen            54,0,iFFT,-16,0,iFFT*0.25,-4,iMaxDelay,iFFT*0.75,4,0    ; Peak 1
 iftfrqs5            ftgen            55,0,iFFT,-16,0,iFFT*0.125,-4,iMaxDelay,iFFT*0.75,4,0    ; Peak 2
 iftfrqs6            ftgen            56,0,iFFT,-16,0,iFFT*0.0125,-4,iMaxDelay,iFFT*0.075,4,0    ; Peak 3
 iftfrqs7            ftgen            57,0,iFFT,-19,8,iMaxDelay*0.5,0,iMaxDelay*0.5            ; Comb 1
 iftfrqs8            ftgen            58,0,iFFT,-19,16,iMaxDelay*0.5,0,iMaxDelay*0.5            ; Comb 2
 iftfrqs9            ftgen            59,0,iFFT,-7,iMaxDelay-(iMaxDelay*0.1),iFFT,iMaxDelay    ; Spring
 iftfrqs10            ftgen            60,0,iFFT,-7,iFFT,iFFT,iFFT                                ; Flat

                     tablecopy        101,200+i(kAmpTable)
                     tablecopy        102,200+i(kFrqTable)
                     chnset            "tableNumber(101)","AmpTableID"
                     chnset            "tableNumber(102)","FrqTableID"
                     
 fsig_outL            pvsinit            iFFT,iFFT/4,iFFT,1
 fsig_inL            pvsanal            aL,iFFT,iFFT/4,iFFT,1                                    ; analyse signal
 fsig_FBL            pvsgain            fsig_outL,kFeedback
 fsig_mixL            pvsmix            fsig_inL,fsig_FBL
 ihandleL, ktimeL    pvsbuffer        fsig_mixL, iMaxDelay                                    ; write into PV buffer
 fsig_outL             pvsbufread2        ktimeL, ihandleL, i(kAmpTable), 50+i(kFrqTable)         ; read from buffer (with delays)
 awetL                pvsynth            fsig_outL                                                ; resynthesise
 amixL                ntrpol            aL,awetL,kDryWetMix                                        ; dry/wet mix

 fsig_outR            pvsinit            iFFT,iFFT/4,iFFT,1
 fsig_inR            pvsanal            aL,iFFT,iFFT/4,iFFT,1                                    ; analyse signal
 fsig_FBR            pvsgain            fsig_outR,kFeedback
 fsig_mixR            pvsmix            fsig_inR,fsig_FBR
 ihandleR, ktimeR    pvsbuffer        fsig_mixR, iMaxDelay                                    ; write into PV buffer
 fsig_outR             pvsbufread2        ktimeR, ihandleR, i(kAmpTable), 50+i(kFrqTable)         ; read from buffer (with delays)
 awetR                pvsynth            fsig_outR                                                ; resynthesise
 amixR                ntrpol            aR,awetR,kDryWetMix                                        ; dry/wet mix
 
                     outch 1, amixL*kLevel
                     outch 2, amixR*kLevel
endin

</CsInstruments>

<CsScore>
i 1 0 -1
f 0 3700
</CsScore>

</CsoundSynthesizer>
