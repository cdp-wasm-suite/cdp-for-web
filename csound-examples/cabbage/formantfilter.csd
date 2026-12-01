<CsoundSynthesizer>
<CsOptions>
-dm0 -n -+rtmidi=NULL -M0
</CsOptions>
<CsInstruments>
; Formant Filter — Cabbage examples (Iain McCurdy): Effects/Filters/FormantFilter.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; FormantFilter.csd
; 
; ; reson 1 uses reson with scaling method 1.
; ; reson 2 uses reson with scaling method 2.
; ; 'gain' controls the gain the the bandpass filtered sound only.
; ; 'BW.Mult' is a factor which all five bandwidth values are multiplied by.
; ; 'Freq.Mult.' is a factor by which all cutoff frequencies are multiplied by.
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

; sr set by host
ksmps   =   32
nchnls  =   2
0dbfs   =   1

;Author: Iain McCurdy (2012)

;FUNCTION TABLES STORING DATA FOR VARIOUS VOICE FORMANTS
;THE FIRST VALUE OF EACH TABLE DEFINES THE NUMBER OF DATA ELEMENTS IN THE TABLE
; THIS IS NEEDED BECAUSE TABLES SIZES MUST BE POWERS OF 2 TO FACILITATE INTERPOLATED TABLE READING (tablei) 
;BASS
giBFA           ftgen       0,  0, 8, -2,   4, 600,     400,    250,    350 ;FREQ
giBFE           ftgen       0,  0, 8, -2,   4, 1040,    1620,   1750,   600 ;FREQ
giBFI           ftgen       0,  0, 8, -2,   4, 2250,    2400,   2600,   2400    ;FREQ
giBFO           ftgen       0,  0, 8, -2,   4, 2450,    2800,   3050,   2675    ;FREQ
giBFU           ftgen       0,  0, 8, -2,   4, 2750,    3100,   3340,   2950    ;FREQ

giBDbA          ftgen       0, 0, 8, -2,    4, 0,   0,  0,  0   ;dB
giBDbE          ftgen       0, 0, 8, -2,    4, -7,  -12,    -30,    -20 ;dB
giBDbI          ftgen       0, 0, 8, -2,    4, -9,  -9, -16,    -32 ;dB
giBDbO          ftgen       0, 0, 8, -2,    4, -9,  -12,    -22,    -28 ;dB
giBDbU          ftgen       0, 0, 8, -2,    4, -20, -18,    -28,    -36 ;dB

giBBWA          ftgen       0, 0, 8, -2,    4, 60,  40, 60, 40  ;BAND WIDTH
giBBWE          ftgen       0, 0, 8, -2,    4, 70,  80, 90, 80  ;BAND WIDTH
giBBWI          ftgen       0, 0, 8, -2,    4, 110, 100,    100,    100 ;BAND WIDTH
giBBWO          ftgen       0, 0, 8, -2,    4, 120, 120,    120,    120 ;BAND WIDTH
giBBWU          ftgen       0, 0, 8, -2,    4, 130, 120,    120,    120 ;BAND WIDTH
;TENOR
giTFA           ftgen       0, 0, 8, -2,    5, 650,     400,    290,    400,    350 ;FREQ
giTFE           ftgen       0, 0, 8, -2,    5, 1080,    1700,   1870,   800,    600 ;FREQ
giTFI           ftgen       0, 0, 8, -2,    5, 2650,    2600,   2800,   2600,   2700    ;FREQ
giTFO           ftgen       0, 0, 8, -2,    5, 2900,    3200,   3250,   2800,   2900    ;FREQ
giTFU           ftgen       0, 0, 8, -2,    5, 3250,    3580,   3540,   3000,   3300    ;FREQ

giTDbA          ftgen       0, 0, 8, -2,    5, 0,   0,  0,  0,  0   ;dB
giTDbE          ftgen       0, 0, 8, -2,    5, -6,  -14,    -15,    -10,    -20 ;dB
giTDbI          ftgen       0, 0, 8, -2,    5, -7,  -12,    -18,    -12,    -17 ;dB
giTDbO          ftgen       0, 0, 8, -2,    5, -8,  -14,    -20,    -12,    -14 ;dB
giTDbU          ftgen       0, 0, 8, -2,    5, -22, -20,    -30,    -26,    -26 ;dB

giTBWA          ftgen       0, 0, 8, -2,    5, 80,  70, 40, 40, 40  ;BAND WIDTH
giTBWE          ftgen       0, 0, 8, -2,    5, 90,  80, 90, 80, 60  ;BAND WIDTH
giTBWI          ftgen       0, 0, 8, -2,    5, 120, 100,    100,    100,    100 ;BAND WIDTH
giTBWO          ftgen       0, 0, 8, -2,    5, 130, 120,    120,    120,    120 ;BAND WIDTH                                         
giTBWU          ftgen       0, 0, 8, -2,    5, 140, 120,    120,    120,    120 ;BAND WIDTH
;COUNTER TENOR
giCTFA          ftgen       0, 0, 8, -2,    5, 660,     440,    270,    430,    370 ;FREQ
giCTFE          ftgen       0, 0, 8, -2,    5, 1120,    1800,   1850,   820,    630 ;FREQ
giCTFI          ftgen       0, 0, 8, -2,    5, 2750,    2700,   2900,   2700,   2750    ;FREQ
giCTFO          ftgen       0, 0, 8, -2,    5, 3000,    3000,   3350,   3000,   3000    ;FREQ
giCTFU          ftgen       0, 0, 8, -2,    5, 3350,    3300,   3590,   3300,   3400    ;FREQ

giTBDbA         ftgen       0, 0, 8, -2,    5, 0,   0,  0,  0,  0   ;dB
giTBDbE         ftgen       0, 0, 8, -2,    5, -6,  -14,    -24,    -10,    -20 ;dB
giTBDbI         ftgen       0, 0, 8, -2,    5, -23, -18,    -24,    -26,    -23 ;dB
giTBDbO         ftgen       0, 0, 8, -2,    5, -24, -20,    -36,    -22,    -30 ;dB
giTBDbU         ftgen       0, 0, 8, -2,    5, -38, -20,    -36,    -34,    -30 ;dB

giTBWA          ftgen       0, 0, 8, -2,    5, 80,  70, 40, 40, 40  ;BAND WIDTH
giTBWE          ftgen       0, 0, 8, -2,    5, 90,  80, 90, 80, 60  ;BAND WIDTH
giTBWI          ftgen       0, 0, 8, -2,    5, 120, 100,    100,    100,    100 ;BAND WIDTH
giTBWO          ftgen       0, 0, 8, -2,    5, 130, 120,    120,    120,    120 ;BAND WIDTH
giTBWU          ftgen       0, 0, 8, -2,    5, 140, 120,    120,    120,    120 ;BAND WIDTH
;ALTO
giAFA           ftgen       0, 0, 8, -2,    5, 800,     400,    350,    450,    325 ;FREQ
giAFE           ftgen       0, 0, 8, -2,    5, 1150,    1600,   1700,   800,    700 ;FREQ
giAFI           ftgen       0, 0, 8, -2,    5, 2800,    2700,   2700,   2830,   2530    ;FREQ
giAFO           ftgen       0, 0, 8, -2,    5, 3500,    3300,   3700,   3500,   2500    ;FREQ
giAFU           ftgen       0, 0, 8, -2,    5, 4950,    4950,   4950,   4950,   4950    ;FREQ

giADbA          ftgen       0, 0, 8, -2,    5, 0,   0,  0,  0,  0   ;dB
giADbE          ftgen       0, 0, 8, -2,    5, -4,  -24,    -20,    -9, -12 ;dB
giADbI          ftgen       0, 0, 8, -2,    5, -20, -30,    -30,    -16,    -30 ;dB
giADbO          ftgen       0, 0, 8, -2,    5, -36, -35,    -36,    -28,    -40 ;dB
giADbU          ftgen       0, 0, 8, -2,    5, -60, -60,    -60,    -55,    -64 ;dB

giABWA          ftgen       0, 0, 8, -2,    5, 50,  60, 50, 70, 50  ;BAND WIDTH
giABWE          ftgen       0, 0, 8, -2,    5, 60,  80, 100,    80, 60  ;BAND WIDTH
giABWI          ftgen       0, 0, 8, -2,    5, 170, 120,    120,    100,    170 ;BAND WIDTH
giABWO          ftgen       0, 0, 8, -2,    5, 180, 150,    150,    130,    180 ;BAND WIDTH
giABWU          ftgen       0, 0, 8, -2,    5, 200, 200,    200,    135,    200 ;BAND WIDTH
;SOPRANO
giSFA           ftgen       0, 0, 8, -2,    5, 800,     350,    270,    450,    325 ;FREQ
giSFE           ftgen       0, 0, 8, -2,    5, 1150,    2000,   2140,   800,    700 ;FREQ
giSFI           ftgen       0, 0, 8, -2,    5, 2900,    2800,   2950,   2830,   2700    ;FREQ
giSFO           ftgen       0, 0, 8, -2,    5, 3900,    3600,   3900,   3800,   3800    ;FREQ
giSFU           ftgen       0, 0, 8, -2,    5, 4950,    4950,   4950,   4950,   4950    ;FREQ

giSDbA          ftgen       0, 0, 8, -2,    5, 0,   0,  0,  0,  0   ;dB
giSDbE          ftgen       0, 0, 8, -2,    5, -6,  -20,    -12,    -11,    -16 ;dB
giSDbI          ftgen       0, 0, 8, -2,    5, -32, -15,    -26,    -22,    -35 ;dB
giSDbO          ftgen       0, 0, 8, -2,    5, -20, -40,    -26,    -22,    -40 ;dB
giSDbU          ftgen       0, 0, 8, -2,    5, -50, -56,    -44,    -50,    -60 ;dB

giSBWA          ftgen       0, 0, 8, -2,    5, 80,  60, 60, 70, 50  ;BAND WIDTH
giSBWE          ftgen       0, 0, 8, -2,    5, 90,  90, 90, 80, 60  ;BAND WIDTH
giSBWI          ftgen       0, 0, 8, -2,    5, 120, 100,    100,    100,    170 ;BAND WIDTH
giSBWO          ftgen       0, 0, 8, -2,    5, 130, 150,    120,    130,    180 ;BAND WIDTH
giSBWU          ftgen       0, 0, 8, -2,    5, 140, 200,    120,    135,    200 ;BAND WIDTH

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "x", 1, 2, 0.5, 0, 1   ; upper edge:A E I | lower :U O X
chn_k "y", 1, 2, 0, 0, 1   ; upper edge:A E I | lower :U O Y
chn_k "voice", 1, 1, 1, 1, 5   ; 1 bass · 2 tenor · 3 countertenor · 4 alto · 5 soprano
chn_k "filter", 1, 1, 1, 1, 3   ; 1 reson 1 · 2 reson 2 · 3 butterworth
chn_k "balance", 1, 1, 0, 0, 1   ; Balance
chn_k "input", 1, 1, 1, 1, 2   ; 1 Live · 2 Noise
chn_k "BWMlt", 1, 2, 1, 0.01, 4   ; BW.Mult
chn_k "FrqMlt", 1, 2, 1, 0.25, 4   ; Freq.Mult
chn_k "mix", 1, 2, 1, 0, 1   ; Mix
chn_k "gain", 1, 2, 1, 0, 5   ; Gain
; @group f 1–5
chn_k "f1", 1, 2, 1, 0, 1   ; f1
chn_k "f2", 1, 2, 1, 0, 1   ; f2
chn_k "f3", 1, 2, 1, 0, 1   ; f3
chn_k "f4", 1, 2, 1, 0, 1   ; f4
chn_k "f5", 1, 2, 1, 0, 1   ; f5

instr   1
    gkx         chnget      "x"
    gky         chnget      "y"
    gkf1        chnget      "f1"
    gkf2        chnget      "f2"
    gkf3        chnget      "f3"
    gkf4        chnget      "f4"
    gkf5        chnget      "f5"
    gkvoice     chnget      "voice"
    gkvoice     init        1
    gkBWMlt     chnget      "BWMlt"
    gkFrqMlt    chnget      "FrqMlt"
    gkmix       chnget      "mix"
    gkgain      chnget      "gain"
    gkfilter    chnget      "filter"
    gkbalance   chnget      "balance"
    gkinput     chnget      "input"
    gkinput     init        1
endin

instr   2   
    kporttime     linseg    0, 0.001, 0.1                                                     
    
    if gkinput==1 then
     asigL inch 1
     asigR inch 2
    else
     asigL        pinkish   1
     asigR        pinkish   1
    endif
        
    kx            portk     gkx, kporttime
    ky            portk     gky, kporttime   
    
    kSwitch       changed   gkvoice                                                                                  ; GENERATE A MOMENTARY '1' PULSE IN OUTPUT 'kSwitch' IF ANY OF THE SCANNED INPUT VARIABLES CHANGE. (OUTPUT 'kSwitch' IS NORMALLY ZERO)
    if  kSwitch=1   then                                                                                             ; IF I-RATE VARIABLE CHANGE TRIGGER IS '1'...
        reinit  START                                                                                                ; BEGIN A REINITIALISATION PASS FROM LABEL 'START'
    endif
    START:      
    ;A TEXT MACRO IS DEFINED THAT WILL BE THE CODE FOR DERIVING DATA FOR EACH FORMANT. A MACRO IS USED TO AVOID HAVING TO USING CODE REPETITION AND TO EASIER FACICLITATE CODE MODIFICATION
#define FORMANT_DATA(N) 
    #
    invals        table     0, giBFA+((i(gkvoice)-1)*15)+$N-1                                                        ; NUMBER OF DATA ELEMENTS IN EACH TABLE
    invals        =         invals - 1                                    ;
    kfreq$N._U    tablei    1 + (kx * (3 / 5) * invals), giBFA + ((i(gkvoice) - 1) * 15) + $N - 1                    ; READ DATA FOR FREQUENCY (UPPER EDGE OF PANEL)
    kfreq$N._L    tablei    1 + (((1 - kx) * (1 / 5)) + (4 / 5) * invals), giBFA + ((i(gkvoice) - 1) * 15) + $N - 1  ; READ DATA FOR FREQUENCY (LOWER EDGE OF PANEL)
    kfreq$N       ntrpol    kfreq$N._L, kfreq$N._U, ky                                                               ; INTERPOLATE BETWEEN UPPER VALUE AND LOWER VALUE (DETERMINED BY Y-LOCATION ON PANEL)                          
    kfreq$N       =         kfreq$N * gkFrqMlt                                                                       ; MULTIPLY FREQUENCY VALUE BY VALUE FROM 'Frequency Multiply' SLIDER
    kdbamp$N._U   tablei    1 + (kx * (3 / 5) * invals), giBDbA + ((i(gkvoice) - 1) * 15) + $N - 1                   ; READ DATA FOR INTENSITY (UPPER EDGE OF PANEL)                                      
    kdbamp$N._L   tablei    1 + (((1 - kx) * (1 / 5)) + (4 / 5) * invals), giBDbA + ((i(gkvoice) - 1) * 15) + $N - 1 ; READ DATA FOR INTENSITY (LOWER EDGE OF PANEL)                                      
    kdbamp$N      ntrpol    kdbamp$N._L, kdbamp$N._U, ky                                                             ; INTERPOLATE BETWEEN UPPER VALUE AND LOWER VALUE (DETERMINED BY Y-LOCATION ON PANEL)
    kbw$N._U      tablei    1 + (kx * (3 / 5) * invals), giBBWA + ((i(gkvoice) - 1) * 15) + $N - 1                   ; READ DATA FOR BANDWIDTH (UPPER EDGE OF PANEL)                                      
    kbw$N._L      tablei    1 + (((1 - kx) * (1 / 5)) + (4 / 5) * invals), giBBWA + ((i(gkvoice) -1 ) * 15) + $N - 1 ; READ DATA FOR BANDWIDTH (LOWER EDGE OF PANEL)                                      
    kbw$N         ntrpol    kbw$N._L, kbw$N._U, ky                                                                   ; INTERPOLATE BETWEEN UPPER VALUE AND LOWER VALUE (DETERMINED BY Y-LOCATION ON PANEL)
    kbw$N         =         kbw$N * gkBWMlt                                                                          ; MULTIPLY BANDWIDTH VALUE BY VALUE FROM 'Bandwidth Multiply' SLIDER
    #                                                                                                                ; END OF MACRO!

;READING DATA FOR FORMANTS (MACROS IMPLEMENTED)
    $FORMANT_DATA(1)
    $FORMANT_DATA(2)
    $FORMANT_DATA(3)
    $FORMANT_DATA(4)
    $FORMANT_DATA(5)

    rireturn    ;RETURN FROM REINITIALISATION PASS TO PERFORMANCE TIME PASSES
    
    if gkfilter==1 then
     aBPF1L       reson     asigL, kfreq1, kbw1, 1          ; FORMANT 1
     aBPF1R       reson     asigR, kfreq1, kbw1, 1          ; FORMANT 1
     ;                                                        
     aBPF2L       reson     asigL, kfreq2, kbw2, 1          ; FORMANT 2
     aBPF2R       reson     asigR, kfreq2, kbw2, 1          ; FORMANT 2
     ;                                                       
     aBPF3L       reson     asigL, kfreq3, kbw3, 1          ; FORMANT 3
     aBPF3R       reson     asigR, kfreq3, kbw3, 1          ; FORMANT 3
     ;                                                        
     aBPF4L       reson     asigL, kfreq4, kbw4, 1          ; FORMANT 4
     aBPF4R       reson     asigR, kfreq4, kbw4, 1          ; FORMANT 4
     ;                                                       
     aBPF5L       reson     asigL, kfreq5, kbw5, 1          ; FORMANT 5
     aBPF5R       reson     asigR, kfreq5, kbw5, 1          ; FORMANT 5
    elseif gkfilter==2 then
     aBPF1L       reson     asigL, kfreq1, kbw1, 2          ; FORMANT 1
     aBPF1R       reson     asigR, kfreq1, kbw1, 2          ; FORMANT 1
     ;                                                        
     aBPF2L       reson     asigL, kfreq2, kbw2, 2          ; FORMANT 2
     aBPF2R       reson     asigR, kfreq2, kbw2, 2          ; FORMANT 2
     ;                                                       
     aBPF3L       reson     asigL, kfreq3, kbw3, 2          ; FORMANT 3
     aBPF3R       reson     asigR, kfreq3, kbw3, 2          ; FORMANT 3
     ;                                                        
     aBPF4L       reson     asigL, kfreq4, kbw4, 2          ; FORMANT 4
     aBPF4R       reson     asigR, kfreq4, kbw4, 2          ; FORMANT 4
     ;                                                       
     aBPF5L       reson     asigL, kfreq5, kbw5, 2          ; FORMANT 5
     aBPF5R       reson     asigR, kfreq5, kbw5, 2          ; FORMANT 5
    else
     aBPF1L       butbp     asigL, kfreq1, kbw1             ; FORMANT 1
     aBPF1R       butbp     asigR, kfreq1, kbw1             ; FORMANT 1
     ;                                                        
     aBPF2L       butbp     asigL, kfreq2, kbw2             ; FORMANT 2
     aBPF2R       butbp     asigR, kfreq2, kbw2             ; FORMANT 2
     ;                                                       
     aBPF3L       butbp     asigL, kfreq3, kbw3             ; FORMANT 3
     aBPF3R       butbp     asigR, kfreq3, kbw3             ; FORMANT 3
     ;                                                        
     aBPF4L       butbp     asigL, kfreq4, kbw4             ; FORMANT 4
     aBPF4R       butbp     asigR, kfreq4, kbw4             ; FORMANT 4
     ;                                                       
     aBPF5L       butbp     asigL, kfreq5, kbw5             ; FORMANT 5
     aBPF5R       butbp     asigR, kfreq5, kbw5             ; FORMANT 5
    endif   
    
    if gkbalance==1 then
     aBPF1L       balance   aBPF1L, asigL, 0.1
     aBPF1R       balance   aBPF1R, asigR, 0.1
     aBPF2L       balance   aBPF2L, asigL, 0.1
     aBPF2R       balance   aBPF2R, asigR, 0.1
     aBPF3L       balance   aBPF3L, asigL, 0.1
     aBPF3R       balance   aBPF3R, asigR, 0.1
     aBPF4L       balance   aBPF4L, asigL, 0.1
     aBPF4R       balance   aBPF4R, asigR, 0.1
     aBPF5L       balance   aBPF5L, asigL, 0.1
     aBPF5R       balance   aBPF5R, asigR, 0.1
    endif

    ;FORMANTS ARE MIXED AND MULTIPLIED BOTH BY INTENSITY VALUES DERIVED FROM TABLES AND BY THE ON-SCREEN GAIN CONTROLS FOR EACH FORMANT 
    aMixL         sum       aBPF1L * (ampdbfs(kdbamp1)) * gkf1, aBPF2L * (ampdbfs(kdbamp2)) * gkf2, aBPF3L * (ampdbfs(kdbamp3)) * gkf3, aBPF4L * (ampdbfs(kdbamp4)) * gkf4, aBPF5L * (ampdbfs(kdbamp5)) * gkf5
    aMixR         sum       aBPF1R * (ampdbfs(kdbamp1)) * gkf1, aBPF2R * (ampdbfs(kdbamp2)) * gkf2, aBPF3R * (ampdbfs(kdbamp3)) * gkf3, aBPF4R * (ampdbfs(kdbamp4)) * gkf4, aBPF5R * (ampdbfs(kdbamp5)) * gkf5

    aOutMixL      ntrpol    asigL, aMixL*gkgain, gkmix  ;MIX BETWEEN DRY AND WET SIGNALS
    aOutMixR      ntrpol    asigR, aMixR*gkgain, gkmix  ;MIX BETWEEN DRY AND WET SIGNALS

                  outch 1, aOutMixL
                  outch 2, aOutMixR ;SEND AUDIO TO OUTPUTS
endin

instr   99          ; fix cabbage bug
    kon            =         1
                   chnset    kon, "f1"
endin

</CsInstruments>

<CsScore>
i 1 0 [3600 * 24 * 7]
i 2 0 [3600 * 24 * 7]
;i 99 0 0.03            ; fix for cabbage bug
</CsScore>

</CsoundSynthesizer>
