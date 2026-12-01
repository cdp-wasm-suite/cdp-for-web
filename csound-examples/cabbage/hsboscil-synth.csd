<CsoundSynthesizer>

<CsOptions>
-dm0 -n -+rtmidi=NULL -M0
</CsOptions>

<CsInstruments>
; hsboscil synth — Cabbage examples (Iain McCurdy): Instruments/Synths/hsboscil_synth.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; hsboscil_synth.csd
; ;
; ; Synthesizer is divided into seven panels.
; ;
; ; Amplitude
; ; ---------
; ; Amp    -    amplitude control
; ; Att.    -    amplitude envelope attack time
; ; Dec.    -    amplitude envelope decay time
; ; Sus.    -    amplitude envelope sustain level
; ; Rel.    -    amplitude envelope release time
; ; Mod.Shape-    shape used for amplitude modulation (tremolo). Choose from sine shaped, random splines, random sample and hold (randomh) or square wave.
; ; Rate    -    rate of amplitude LFO (tremolo)
; ; Depth    -    depth of amplitude LFO
; ; Delay    -    delay time before amplitude LFO begins
; ; Rise    -    time over which amplitude LFO depth rises from zero to its prescribed value
; ;
; ; Brightness - brightness is really just a description of where the emphasis is in the stack of octave spaced tones that hsboscil produces
; ; ----------
; ; Brite    -    manual brightness control
; ; Vel.    -    amount of velocity to brightness control
; ; Att.    -    brightness envelope attack time
; ; Att.Lev    -    brightness envelope attack level
; ; Dec.    -    brightness envelope decay time
; ; Sus.    -    brightness envelope sustain level
; ; Rel.    -    brightness envelope release time
; ; Rel.Lev    -    brightness envelope release level
; ; Oct.Cnt.-    Number of octave spaced partials in a tone
; ; Mod.Shape-    shape used for brightness modulation. Choose from sine shaped, random splines, random sample and hold (randomh) or square wave.
; ; Rate    -    rate of brightness LFO
; ; Depth    -    depth of brightness LFO
; ; Delay    -    delay time before brightness LFO begins
; ; Rise    -    time over which brightness LFO depth rises from zero to its prescribed value
; ;
; ; Noise - interpolated gaussian modulation is applied to the pitch (tone) parameter which, at high rates/frequencies results in the addition of a noise component in the tone
; ; -----
; ; Rate    -    rate/frequency of noise modulation
; ; Depth    -    depth of noise modulation
; ;
; ; Reverb - the screverb opcode is used
; ; ------
; ; Mix    -    amount of reverb that is mixed into the output. When mix is zero the effect is bypassed.
; ; Size    -    size of the virtual space created by the reverb effect
; ;
; ; Pitch Modulation - modulation of the tone (pitch) parameter. This will be at a much slower rate than that applied using the 'noise' function
; ; ----------------
; ; Mod.Shape-    shape used for pitch modulation. Choose from sine shaped, random splines, random sample and hold (randomh) or square wave.
; ; Rate    -    rate of pitch modulation LFO
; ; Depth    -    depth of pitch modulation LFO
; ; Delay    -    delay time before pitch modulation LFO begins
; ; Rise    -    time over which pitch modulation LFO depth rises from zero to its prescribed value
; ;
; ; Freq.Shift - a frequency shifting effect
; ; ----------
; ; Freq.    -    frequency by which the signal will be shifted
; ;
; ; Chorus - a stereo chorus effect. Two chorus voices are created which the panning of which is modulated randomly. Delay time/pitch modulations are random rather than cyclical.
; ; ------
; ; Mix    -    Amount of chorussed signal that is mixed into the output
; ; Depth    -    Depth of modualtion used in the chorus effect
; ; Rate    -    Rate of modulation used in the chorus effect
; Adapted for cdp-web (GUI controls → chn_k parameters; MIDI keyboard → ;@note phrase). The original GUI section is not included.

; sr set by host
ksmps         =     32    ;NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE. HIGHER ksmps can result in quantisation noise in kbrite modulations.
nchnls         =     2    ;NUMBER OF CHANNELS (2=STEREO)
0dbfs        =    1
seed    0
massign    0,2

;Author: Iain McCurdy (2012)

gisine    ftgen    0, 0, 131072, 10, 1            ;A SINE WAVE
gioctfn    ftgen    0, 0, 1024, -19, 1, 0.5, 270, 0.5    ;A HANNING-TYPE WINDOW
gasendL,gasendR    init    0

; ---- parameters (were GUI controls): automatable in the node ----
; @group Mod.Shape
chn_k "amp", 1, 2, 0.3, 0, 1   ; Amp.
chn_k "AAtt", 1, 2, 0.3, 0, 8   ; Att.
chn_k "ADec", 1, 2, 0.01, 0, 8   ; Dec.
chn_k "ASus", 1, 2, 0.5, 0, 1   ; Sus.
chn_k "ARel", 1, 2, 0.3, 0.01, 8   ; Rel.
chn_k "amplfo", 1, 1, 2, 1, 4   ; 1 sine · 2 splines · 3 S+H · 4 square
chn_k "ARte", 1, 2, 4, 0, 16   ; Rate
chn_k "ADep", 1, 2, 1, 0, 1   ; Depth
chn_k "ADel", 1, 2, 0, 0, 2   ; Delay
chn_k "ARis", 1, 2, 0.1, 0, 2   ; Rise
chn_k "brite", 1, 2, -2, -6, 6   ; Brite
chn_k "BVelDep", 1, 2, 3, 0, 6   ; Vel.
chn_k "octcnt", 1, 1, 3, 2, 20   ; Oct.Cnt.
chn_k "BAtt", 1, 2, 0.1, 0, 8   ; Att.
chn_k "BAttLev", 1, 2, 1, -6, 6   ; Att.Lev.
chn_k "BDec", 1, 2, 0.1, 0, 8   ; Dec.
chn_k "BSus", 1, 2, 0, -6, 6   ; Sus.
chn_k "BRel", 1, 2, 0.01, 0, 8   ; Rel.
chn_k "BRelLev", 1, 2, 0, -4, 4   ; Rel.Lev.
chn_k "britelfo", 1, 1, 2, 1, 4   ; 1 sine · 2 splines · 3 S+H · 4 square
chn_k "BRte", 1, 2, 4, 0, 30   ; Rate
chn_k "BDep", 1, 2, 2, 0, 6   ; Depth
chn_k "BDel", 1, 2, 0.5, 0, 2   ; Delay
chn_k "BRis", 1, 2, 1.5, 0, 4   ; Rise
chn_k "pitchlfo", 1, 1, 1, 1, 4   ; 1 sine · 2 splines · 3 S+H · 4 square
chn_k "PRte", 1, 2, 0, 0, 16   ; Rate
chn_k "PDep", 1, 2, 0, 0, 1   ; Depth
chn_k "PDel", 1, 2, 0, 0, 2   ; Delay
chn_k "PRis", 1, 2, 0.1, 0, 2   ; Rise
chn_k "TRate", 1, 2, 0, -3, 3   ; Risset
; @group Noise
chn_k "NRte", 1, 2, 1000, 16, 10000   ; Rate
chn_k "NDep", 1, 2, 0.05, 0, 1   ; Depth
; @group Reverb
chn_k "RvbMix", 1, 2, 0.3, 0, 1   ; Mix
chn_k "RvbSize", 1, 2, 0.82, 0, 1   ; Size
; @group Freq.Shift
chn_k "FShift", 1, 2, -1000, -1000, 1000   ; Freq.
; @group Chorus
chn_k "ChoMix", 1, 2, 1, 0, 1   ; Mix
chn_k "ChoDep", 1, 2, 0.01, 0, 0.1   ; Depth
chn_k "ChoRte", 1, 2, 4, 0, 20   ; Rate

; Played from a MIDI keyboard in the original. These notes are played
; into it instead — edit them freely: ;@note start dur key velocity
;@note  0.10  0.35  60 96
;@note  0.50  0.35  64 100
;@note  0.90  0.35  67 104
;@note  1.30  0.35  72 110
;@note  1.80  1.40  60 90
;@note  1.80  1.40  67 90
;@note  1.80  1.40  76 90

opcode    FreqShifter,a,aki
    ain,kfshift,ifn    xin                    ;READ IN INPUT ARGUMENTS
    areal, aimag hilbert ain                ;HILBERT OPCODE OUTPUTS TWO PHASE SHIFTED SIGNALS, EACH 90 OUT OF PHASE WITH EACH OTHER
    asin     oscili       1,    kfshift,     ifn,          0
    acos     oscili       1,    kfshift,     ifn,          0.25    
    ;RING MODULATE EACH SIGNAL USING THE QUADRATURE OSCILLATORS AS MODULATORS
    amod1    =        areal * acos
    amod2    =        aimag * asin    
    ;UPSHIFTING OUTPUT
    aFS    = (amod1 - amod2)
        xout    aFS                ;SEND AUDIO BACK TO CALLER INSTRUMENT
endop

instr    1    ;read in widgets
    gkamplfo    chnget    "amplfo"
    gkbritelfo    chnget    "britelfo"
    gkChoMix    chnget    "ChoMix"
    gkChoDep    chnget    "ChoDep"
    gkChoRte    chnget    "ChoRte"
    gkRvbMix    chnget    "RvbMix"
    gkRvbSize    chnget    "RvbSize"
    gkFShift    chnget    "FShift"
    gkNRte        chnget    "NRte"
    gkNDep        chnget    "NDep"
    gkpitchlfo    chnget    "pitchlfo"
    gkPDel        chnget    "PDel"
    gkPRis        chnget    "PRis"
    gkPRte        chnget    "PRte"
    gkPDep        chnget    "PDep"    
endin

instr    2    ;hsboscil instrument. MIDI notes are directed here.
    kporttime    linseg    0,0.001,0.01                ;PORTAMENTO TIME VALUE RISES QUICKLY FROM ZERO TO A HELD VALUE 
    kamp        chnget    "amp"                    ;READ WIDGETS...
    iAAtt        chnget    "AAtt"                    ;
    iADec        chnget    "ADec"                    ;
    iASus        chnget    "ASus"                    ;
    iARel        chnget    "ARel"                    ;
    aenv        linsegr    0.001,iAAtt+0.001,1,iADec+0.001,iASus,iARel+0.001,0.001    ;AMPLITUDE ENVELOPE
    iADel        chnget    "ADel"                    ;
    iARis        chnget    "ARis"                    ;
    kADep        chnget    "ADep"                    ;
    kARte        chnget    "ARte"                    ;
    kbrite        chnget    "brite"                    ;
    kbrite        portk    kbrite,kporttime
    koctcnt        chnget    "octcnt"                ;
    iBVelDep    chnget    "BVelDep"                ;

    iBAtt        chnget    "BAtt"                    ;
    iBAttLev    chnget    "BAttLev"                ;
    iBDec        chnget    "BDec"                    ;
    iBSus        chnget    "BSus"                    ;
    iBRel        chnget    "BRel"                    ;
    iBRelLev    chnget    "BRelLev"                ;
    kBEnv        linsegr    0,iBAtt+0.001,iBAttLev,iBDec+0.001,iBSus,iBRel+0.001,iBRelLev    ;'BRIGHTNESS' ENVELOPE
    iBDel        chnget    "BDel"                    ;
    iBRis        chnget    "BRis"                    ;
    kBDep        chnget    "BDep"                    ;
    kBRte        chnget    "BRte"                    ;

    kTRate        chnget    "TRate"                    ;

    ibasfreq    cpsmidi                        ;READ MIDI NOTE PITCH

    ktrig        changed        koctcnt                ;IF 'NUMBER OF OCTAVES' AS DEFINED BY WIDGET CHANGES GENERATE A TRIGGER
    if ktrig==1 then                         ;IF 'NUMBER OF OCTAVES' CHANGE TRIGGER HAS BEEN GENERATED...
     reinit UPDATE                            ;BEGIN A REINITIALISATION PASS FROM LABEL 'UPDATE'
    endif                                ;END OF CONDITIONAL
    UPDATE:                                ;LABEL 'UPDATE'. REINITIALISATION PASS BEGINS FROM HERE

    ;AMPLITUDE LFO
    kdepth        linseg        0,iADel+0.001,0,iARis+0.001,1    ;DEPTH OF MODULATION ENVELOPE
    if gkamplfo==1 then
     kALFO        lfo        (kdepth*kADep)/2,kARte,0    ;LFO (sine)
    elseif gkamplfo==2 then
     kALFO        jspline        (kdepth*kADep)/2,kARte,kARte    
    elseif gkamplfo==3 then
     kALFO        randomh        -(kdepth*kADep)/2,(kdepth*kADep)/2,kARte
     kALFO        port        kALFO,0.001            ;smooth out the clicks
    else
     kALFO        lfo        (kdepth*kADep)/2,kARte,2    ;LFO (bi-square)
     kALFO        port        kALFO,0.001            ;smooth out the clicks
    endif

    kALFO        =        (kALFO+0.5) + (1 - kADep)    ;OFFSET AND RESCALE LFO FUNCTION

    ;VELOCITY TO AMPLITUDE
    iVelAmp        veloc        0.2,1                ;READ IN MIDI NOTE VELOCITY AS A VALUE WITHIN THE RANGE 0.2 TO 1

    ;BRIGHTNESS LFO
    kdepth        linseg        0,iBDel+0.001,0,iBRis+0.001,1    ;DEPTH OF MODULATION ENVELOPE
    if gkbritelfo==1 then
     kBLFO        lfo        kdepth*kBDep,kBRte,0        ;LFO (sine)
    elseif gkbritelfo==2 then
     kBLFO        jspline        kdepth*kBDep,kBRte,kBRte
    elseif gkbritelfo==3 then
     kBLFO        randomh        -kdepth*kBDep,kdepth*kBDep,kBRte
     kBLFO        port        kBLFO,0.004            ;smooth out the clicks
    else
     kBLFO        lfo        kdepth*kBDep,kBRte,2        ;LFO (bi-square)
     kBLFO        port        kBLFO,0.004            ;smooth out the clicks
    endif

    ;VELOCITY TO BRIGHTNESS
    iBVel        ampmidi        iBVelDep            ;MIDI NOTE VELOCITY USED TO DERIVE A VALUE THAT WILL INFLUENCE 'BRIGHTNESS'
    
    ;NOISE
    knoise    gaussi    1, gkNDep, gkNRte

    ;RISSET
    kRisset    lfo    1,kTRate,4                    ;'RISSET GLISSANDO' FUNCTION

    ;PITCH MODULATION
    kPDepth        linseg        0,i(gkPDel)+0.001,0,i(gkPRis)+0.001,1    ;DEPTH OF MODULATION ENVELOPE
    if gkpitchlfo==1 then
     kPLFO        lfo        gkPDep*kPDepth,gkPRte,0        ;LFO
    elseif gkpitchlfo==2 then
     kPLFO        jspline        gkPDep*kPDepth,gkPRte,gkPRte
    elseif gkpitchlfo==3 then
     kPLFO        randomh        -gkPDep*kPDepth,gkPDep*kPDepth,gkPRte
     kPLFO        port        kPLFO,0.002            ;smooth out the clicks
    else
     kPLFO        lfo        gkPDep*kPDepth,gkPRte,2        ;LFO (bi-square)
     kPLFO        port        kPLFO,0.002            ;smooth out the clicks
    endif
        
    aL         hsboscil    kamp*kALFO*iVelAmp, kPLFO+kRisset+knoise, kbrite+kBEnv+kBLFO+iBVel, ibasfreq, gisine, gioctfn, i(koctcnt), rnd(1)    ;CREATE AN hsboscil TONE FOR THE LEFT CHANNEL. RANDOM INITIAL PHASE CREATE STEREO EFFECT.
    aR         hsboscil    kamp*kALFO*iVelAmp, kPLFO+kRisset+knoise, kbrite+kBEnv+kBLFO+iBVel, ibasfreq, gisine, gioctfn, i(koctcnt), rnd(1)    ;CREATE AN hsboscil TONE FOR THE RIGHT CHANNEL. RANDOM INITIAL PHASE CREATE STEREO EFFECT.
    aL        =        aL*aenv                ;APPLY AMPLITUDE ENVELOPE TO AUDIO OUTPUT OF hsboscil
    aR        =        aR*aenv                ;APPLY AMPLITUDE ENVELOPE TO AUDIO OUTPUT OF hsboscil
    rireturn
    
    /*FREQUENCY SHIFTER*/
    if gkFShift==0 kgoto SKIP_FSHIFT            ;IF F.SHIFT VALUE = 0, BYPASS THE EFFECT
     kFShift    portk    gkFShift,kporttime
     aL    FreqShifter    aL,kFShift,gisine
     aR    FreqShifter    aR,kFShift,gisine    
    SKIP_FSHIFT:

            outch 1, aL
            outch 2, aR ;SEND AUDIO TO OUTPUTS
    gasendL    =    gasendL+aL
    gasendR    =    gasendR+aR
endin
        
instr    3    ;Chorus effect
    if gkChoMix==0 goto SKIP_CHORUS
    kporttime    linseg    0,0.001,1
    kporttime    =    kporttime/gkChoRte
    kdlt1    randomi    ksmps/sr,gkChoDep,gkChoRte,1
    kdlt1    portk    kdlt1,kporttime
    adlt1    interp    kdlt1
    acho1    vdelay    gasendL,adlt1*1000,1*1000
    
    kdlt2    randomi    ksmps/sr,gkChoDep,gkChoRte,1
    kdlt2    portk    kdlt2,kporttime
    adlt2    interp    kdlt2
    acho2    vdelay    gasendR,adlt2*1000,1*1000
    
    kpan1    randomi    0,1,gkChoRte,1
    kpan2    randomi    0,1,gkChoRte,1
    a1L,a1R    pan2    acho1,kpan1
    a2L,a2R    pan2    acho2,kpan2
    achoL    =    a1L+a2L
    achoR    =    a1R+a2R
        outch 1, achoL*gkChoMix
        outch 2, achoR*gkChoMix
    

    gasendL    =    (gasendL+achoL)*gkRvbMix
    gasendR    =    (gasendR+achoR)*gkRvbMix
    SKIP_CHORUS:
    gasendL    =    gasendL*gkRvbMix
    gasendR    =    gasendR*gkRvbMix
endin

instr    4    ;reverb
    if gkRvbMix==0 goto SKIP_REVERB
    aL,aR    reverbsc    gasendL,gasendR,gkRvbSize,12000
        outch 1, aL
        outch 2, aR
    SKIP_REVERB:
        clear    gasendL,gasendR
endin

</CsInstruments>

<CsScore>
i 1 0 [3600*24*7]
i 3 0 [3600*24*7]
i 4 0 [3600*24*7]
</CsScore>

</CsoundSynthesizer>
