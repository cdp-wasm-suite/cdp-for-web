<CsoundSynthesizer>
<CsOptions>
;-d -n
-dm0 -n -+rtmidi=NULL -M0
</CsOptions>
<CsInstruments>
; Ring Modulator — Cabbage examples (Iain McCurdy): Effects/Spectral/RingModulator.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; RingModulator.csd
; ; Written by Iain McCurdy, 2012.
; 
; ; Ring Modulator
; ; --------------
; ; Modulating waveform is a harmonic waveform based on a sawtooth waveform.
; ;  The number of harmonics included is defined using 'Harms'.
; ;  An offset of harmonics to omit is defined using 'Offset'.
; ;  Therefore Harms=1 and Offset=0 will produce a sine wave.
; 
; ; Input        -    input mode
; 
; ; Freq.        -    frequency of the ring modulator (if input mode is 'Knob')
; ;             If input mode is 'Kybd.' then base frequency is derived from the note played and the 'Freq.' knob is disregarded.
; 
; ; 14 sliders - a list of adjustable slider controls the strength of harmonics in the modulating waveform
; 
; ; Env.        -    amount of amplitude following used to influence the modulator frequency
; ; Att.        -    attack time used in amplitude following
; ; Dec.        -    decay time used in amplitude following
; 
; ; Thresh    -    threshold which, if the rms (amplitude measurement) crosses through, will trigger the generation of a new random modulator frequency.
; ;             If thresh is zero, the random triggering of new modulating frequencies is bypassed
; ; Min.        -    minimum of the range within which a new modulating frequency will be generated (oct format)
; ; Max.        -    maximum of the range within which a new modulating frequency will be generated (oct format)
; 
; ; Width        -    create stereo width by offsetting the phase of the left channel modulator with respect to that of the right
; ; Mix        -    dry/wet mix
; ; Level        -    output level
; Adapted for cdp-web (GUI controls → chn_k parameters; MIDI keyboard → ;@note phrase). The original GUI section is not included.

; sr is set by host
ksmps = 32
nchnls = 2
0dbfs = 1
massign    0,2

;Author: Iain McCurdy (2012)
;http://iainmccurdy.org/csound.html

gisaw    ftgen    0,0,4096,7,1,4096,-1    ; source modulating waveform (unbandlimited sawtooth waveform) before harmonic filtering
giAmps  ftgen  900, 0, 12, -2, 1

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "input", 1, 1, 1, 1, 2   ; 1 Knob · 2 Keybd.
chn_k "freq", 1, 2, 800, 0, 15000   ; Freq.
chn_k "1", 1, 2, 1, 0, 1   ; 1
chn_k "2", 1, 2, 0, 0, 1   ; 2
chn_k "3", 1, 2, 0, 0, 1   ; 3
chn_k "4", 1, 2, 0, 0, 1   ; 4
chn_k "5", 1, 2, 0, 0, 1   ; 5
chn_k "6", 1, 2, 0, 0, 1   ; 6
chn_k "7", 1, 2, 0, 0, 1   ; 7
chn_k "8", 1, 2, 0, 0, 1   ; 8
chn_k "9", 1, 2, 0, 0, 1   ; 9
chn_k "10", 1, 2, 0, 0, 1   ; 10
; @group More
chn_k "11", 1, 2, 0, 0, 1   ; 11
chn_k "12", 1, 2, 0, 0, 1   ; 12
chn_k "13", 1, 2, 0, 0, 1   ; 13
chn_k "14", 1, 2, 0, 0, 1   ; 14
chn_k "shape", 1, 2, 1, 0.125, 64   ; Shape
chn_k "env", 1, 2, 0, 0, 1   ; Env.
chn_k "att", 1, 2, 0.01, 0.001, 2   ; Att.
chn_k "dec", 1, 2, 0.1, 0.001, 2   ; Dec.
chn_k "thresh", 1, 2, 0, 0, 1   ; Thresh
chn_k "min", 1, 2, 5, 0, 13   ; Min.
chn_k "max", 1, 2, 8, 0, 13   ; Max.
chn_k "width", 1, 2, 0, 0, 1   ; Width
chn_k "mix", 1, 2, 1, 0, 1   ; Mix
chn_k "level", 1, 2, 1, 0, 1   ; Level

; Played from a MIDI keyboard in the original. These notes are played
; into it instead — edit them freely: ;@note start dur key velocity
;@note  0.10  0.35  60 96
;@note  0.50  0.35  64 100
;@note  0.90  0.35  67 104
;@note  1.30  0.35  72 110
;@note  1.80  1.40  60 90
;@note  1.80  1.40  67 90
;@note  1.80  1.40  76 90

opcode    RingModulator,a,akkkkkkii
    ain,kmix,kfreq,kshape,kenv,katt,kdec,ifn,iphs    xin            ;READ IN INPUT ARGUMENTS
    iWet    ftgentmp    0,0,1024,-7,0,512,1,512,1        ;RESCALING FUNCTION FOR WET LEVEL CONTROL
    iDry    ftgentmp    0,0,1024,-7,1,512,1,512,0        ;RESCALING FUNCTION FOR DRY LEVEL CONTROL
    kWet    table    kmix, iWet, 1                    ;RESCALE WET LEVEL CONTROL ACCORDING TO FUNCTION TABLE iWet
    kDry    table    kmix, iDry, 1                    ;RESCALE DRY LEVEL CONTROL ACCORDING TO FUNCTION TABLE iDry
    aFollow    follow2        ain, katt, kdec                ;AMPLITUDE FOLLOWING kModFrq + (cpsoct(kFollow*kenv*30))         ;CREATE A LEFT CHANNEL MODULATING FREQUENCY BASE ON THE STATIC VALUE CREATED BY kfreq AND THE AMOUNT OF DYNAMIC ENVELOPE FOLLOWING GOVERNED BY kenv
    kFollow    downsamp    aFollow
    kFollow    logcurve    kFollow/0dbfs,2
    kfreq    =    kfreq + (kFollow*kenv*8000)             ;CREATE A LEFT CHANNEL MODULATING FREQUENCY BASE ON THE STATIC VALUE CREATED BY kfreq AND THE AMOUNT OF DYNAMIC ENVELOPE FOLLOWING GOVERNED BY kenv
    aMod    poscil    1, kfreq, ifn, iphs              ;CREATE RING MODULATING SIGNAL
    aMod    powershape aMod, kshape
    
    aout    sum    ain*kDry, ain*aMod*kWet                ;MIX DRY AND WET SIGNALS
        xout    aout                        ;SEND AUDIO BACK TO CALLER INSTRUMENT
endop

instr    1
 kporttime    linseg    0,0.001,0.1
 gkfreq    chnget    "freq"
 gkfreq    portk    gkfreq,kporttime
 gkmix     chnget    "mix"
 gkwidth    chnget    "width"
 gkenv     chnget    "env"
 gkatt     chnget    "att"
 gkdec     chnget    "dec"
 gkthresh     chnget    "thresh"
 gkmin     chnget    "min"
 gkmax     chnget    "max"
 gklevel     chnget    "level"
 gkshape    chnget    "shape"

 gk1        chnget    "1"
 gk2        chnget    "2"
 gk3        chnget    "3"
 gk4        chnget    "4"
 gk5        chnget    "5"
 gk6        chnget    "6"
 gk7        chnget    "7"
 gk8        chnget    "8"
 gk9        chnget    "9"
 gk10       chnget    "10"
 gk11       chnget    "11"
 gk12       chnget    "12"
 gk13       chnget    "13"
 gk14       chnget    "14"
 

 ga1 inch 1
 ga2 inch 2
 ;ga1,ga2    diskin2    "808loop.wav",1,0,1

 gkinput    chnget    "input"
 gkinput    init    1
 if changed(gkinput)==1&&gkinput==1 then
  event    "i",2,0,-1
 endif
endin

instr    2
 /* MIDI AND GUI INTEROPERABILITY */
 iMIDIflag    =    0            ; IF MIDI ACTIVATED = 1, NON-MIDI = 0
 mididefault    1, iMIDIflag            ; IF NOTE IS MIDI ACTIVATED REPLACE iMIDIflag WITH '1'
 
 if iMIDIflag==1 then                ; IF THIS IS A MIDI ACTIVATED NOTE...
  icps    cpsmidi                    ; READ MIDI PITCH VALUES - THIS VALUE CAN BE MAPPED TO GRAIN DENSITY AND/OR PITCH DEPENDING ON THE SETTING OF THE MIDI MAPPING SWITCHES
  kfreq    =        icps
 else
  kfreq     =    gkfreq
 endif                        ; END OF THIS CONDITIONAL BRANCH

 if gkinput!=1&&iMIDIflag!=1 then
  turnoff
 endif
 
 if gkthresh>0 then
  a1,a2    init    0
  krms    rms    a1+a2
  kRTrig    init    1
  kfreq    trandom    kRTrig,gkmin,gkmax
  kfreq    =    cpsoct(kfreq)
  if changed(kfreq)==1 then
   chnset    kfreq,"freq"
  endif
  kRTrig    trigger    krms,gkthresh,0
 endif
 
 if metro(8)==1 then 
  if changed(gk1, gk2, gk3, gk4, gk5, gk6, gk7, gk8, gk9, gk10, gk11, gk12, gk13, gk14, gkwidth)==1 then
   reinit UPDATE
  endif
  UPDATE:
 endif
 ifn    ftgen    1, 0, 4096, 10, i(gk1), i(gk2), i(gk3), i(gk4), i(gk5), i(gk6), i(gk7), i(gk8), i(gk9), i(gk10), i(gk11), i(gk12), i(gk13), i(gk14)
 a1    RingModulator    ga1,gkmix,kfreq,gkshape,gkenv,gkatt,gkdec,ifn,i(gkwidth)
 a2    RingModulator    ga2,gkmix,kfreq,gkshape,gkenv,gkatt,gkdec,ifn,0
 rireturn
 aEnv    linsegr    0,0.01,1,0.01,0
 a1    =    a1 * gklevel * aEnv
 a2    =    a2 * gklevel * aEnv
     outch 1, a1
     outch 2, a2
endin

</CsInstruments>

<CsScore>
i 1 0 [60*60*24*7]
</CsScore>

</CsoundSynthesizer>
