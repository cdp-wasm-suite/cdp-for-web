<CsoundSynthesizer>

<CsOptions>
-dm0 -n -+rtmidi=NULL -M0
</CsOptions>

<CsInstruments>
; Gaussian Dust — Cabbage examples (Iain McCurdy): Instruments/Noise/GaussianDust.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; GaussianDust.csd
; ; Iain McCurdy [2013]
; 
; ; A simple encapsulation of the 'gausstrig' opcode.
; ; Added features are stereo panning (spread) of the dust, a random tonal variation (lowpass filter with jumping cutoff frequency) and constant low and highpass filters.
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

; sr set by host
ksmps         =     64
nchnls         =     2
0dbfs        =    1

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "onoff", 1, 1, 1, 0, 1   ; On/Off
chn_k "mode", 1, 1, 2, 1, 2   ; 1 Held · 2 Reinit
chn_k "freq", 1, 2, 10, 0.1, 10000   ; Freq./Deviation X
chn_k "dev", 1, 2, 0, 0, 10   ; Freq./Deviation Y
chn_k "LPF_pad", 1, 2, 1, 0, 1   ; LPF./HPF. X
chn_k "HPF_pad", 1, 2, 0, 0, 1   ; LPF./HPF. Y
chn_k "amp", 1, 2, 0.5, 0, 1   ; Amplitude
chn_k "spread", 1, 2, 1, 0, 1   ; Spread
chn_k "ToneVar", 1, 2, 0, 0, 1   ; Tone Var.
chn_k "LPF", 1, 2, 14, 4, 14   ; Lowpass
chn_k "HPF", 1, 2, 4, 4, 14   ; Highpass

instr    1
    konoff    chnget    "onoff"        ;read in on/off switch widget value
    if konoff==0 goto SKIP        ;if on/off switch is off jump to skip label
    kamp    chnget    "amp"
    kfreq    chnget    "freq"
    kdev    chnget    "dev"
    kporttime    linseg    0,0.01,0.1
    kdev    portk    kdev,kporttime
    kmode    chnget    "mode"
    kmode    =    kmode - 1
    kspread    chnget    "spread"
    ktrig    changed        kmode        ;IF gkmode COUNTER IS CHANGED GENERATE A MOMENTARY '1' IMPULSE
    if ktrig==1 then            ;THEREFORE IF gkmode HAS BEEN CHANGED...
     reinit    UPDATE                ;BEGIN A REINITIALISATION PASS AT LABEL 'UPDATE'
    endif                    ;END OF CONDITIONAL BRANCH
    UPDATE:                    ;LABEL 'UPDATE'. REINITIALISATION BEGINS FROM HERE.
    asig    gausstrig    kamp, kfreq, kdev, i(kmode), 1    ;GENERATE GAUSSIAN TRIGGERS
    kpan    random    0.5-(kspread*0.5), 0.5+(kspread*0.5)
    asigL,asigR    pan2    asig,kpan
    rireturn                ;RETURN FROM REINITIALISATION PASS


    ; tone variation
    kToneVar    chnget    "ToneVar"
    if(kToneVar>0) then
      kcfoct    random        14-(kToneVar*10),14
     asig    tonex        asig,cpsoct(kcfoct),1
    endif

    kpan    random    0.5-(kspread*0.5), 0.5+(kspread*0.5)
    asigL,asigR    pan2    asig,kpan

    kporttime    linseg    0,0.001,0.05



    kLPF     chnget    "LPF"
    kLPF_pad chnget    "LPF_pad"
    kHPF     chnget    "HPF"
    kHPF_pad chnget    "HPF_pad"

    if changed:k(kLPF_pad)==1 then
     chnset scale:k(kLPF_pad,14,4), "LPF"
    elseif changed:k(kHPF_pad)==1 then
     chnset scale:k(kHPF_pad,14,4), "HPF"
    endif

    ; Lowpass Filter
    if kLPF<14 then
     kLPF    portk    kLPF,kporttime
     asigL    clfilt    asigL,cpsoct(kLPF),0,2
     asigR    clfilt    asigR,cpsoct(kLPF),0,2
    endif
    
    ; Highpass Filter
    if kHPF>4 then
     kHPF    limit    kHPF,4,kLPF
     kHPF    portk    kHPF,kporttime
     asigL    clfilt    asigL,cpsoct(kHPF),1,2
     asigR    clfilt    asigR,cpsoct(kHPF),1,2
    endif

        outch 1, asigL
        outch 2, asigR ;SEND AUDIO SIGNAL TO OUTPUT
    SKIP:                    ;A label. Skip to here is on/off switch is off 
endin


</CsInstruments>

<CsScore>
i 1 0 [60*60*24*7]    ;instrument plays for a week
</CsScore>

</CsoundSynthesizer>
