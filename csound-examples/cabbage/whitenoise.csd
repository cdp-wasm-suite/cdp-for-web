<CsoundSynthesizer>

<CsOptions>
-dm0 -n -+rtmidi=NULL -M0
</CsOptions>

<CsInstruments>
; White Noise — Cabbage examples (Iain McCurdy): Instruments/Noise/WhiteNoise.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; WhiteNoise
; 
; ; Iain McCurdy
; 
; ; Demonstration of the 'noise' opcode
; Adapted for cdp-web (GUI controls → chn_k parameters; on/off switch defaults to on). The original GUI section is not included.

; sr set by host
ksmps         =     64
nchnls         =     2
0dbfs        =    1    ;MAXIMUM AMPLITUDE
massign    0,0

giFFT        ftgen    11,0,256,10,1

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "onoff", 1, 1, 1, 0, 1   ; On/Off
chn_k "Clip", 1, 1, 0, 0, 1   ; Clip
chn_k "amp", 1, 2, 0.1, 0, 1   ; Amplitude
chn_k "beta", 1, 2, 0, -0.999, 0.999   ; Beta

instr    1
    kporttime    linseg    0,0.001,0.05
    konoff    chnget    "onoff"        ;read in on/off switch widget value
    if konoff==0 goto SKIP        ;if on/off switch is off jump to skip label
    kamp    chnget    "amp"        ;read in widgets...
    kamp    portk    kamp,kporttime
    kbeta    chnget    "beta"        ;
    asigL     noise     kamp, kbeta    ;GENERATE WHITE NOISE
    asigR     noise     kamp, kbeta    ;GENERATE WHITE NOISE
        outch 1, asigL
        outch 2, asigR ;SEND AUDIO SIGNAL TO OUTPUT
    fsig    pvsanal    asigL*3, 256,64,256,1
    kflag   pvsftw    fsig, 11
     if kflag==1 then
      chnset    "tableNumber(11)", "FFT"
     endif
    if trigger:k( chnget:k("Clip"), 0.5, 1) == 1 then
     kPeak = 0
    endif

    kPeak peak asigL
    if trigger:k(kPeak,1,0)==1 then
     chnset k(1), "Clip"
    endif
    SKIP:                ;A label. Skip to here is on/off switch is off 
endin


</CsInstruments>

<CsScore>
i 1 0 [60*60*24*7]    ;instrument that reads in widget data
</CsScore>

</CsoundSynthesizer>
