<CsoundSynthesizer>

<CsOptions>
-dm0 -n -+rtmidi=NULL -M0
</CsOptions>

<CsInstruments>
; Vocoder — Cabbage examples (Iain McCurdy): Effects/Filters/Vocoder.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; Vocoder.csd
; ; Written by Iain McCurdy, 2012, 2021
; 
; ; This is an implementation of a traditional analogue style vocoder. Two audio signals, referred to as a modulator and a carrier, are passed into the vocoder effect. The modulator is typically a voice and the carrier is typically a synthesizer. The modulator is analysed by being passed into a multiband filter (a bank of bandpass filters), the amplitude envelope of each band is tracked and a control function for each band generated. The carrier signal is also passed through a matching multiband filter, the set of amplitude envelopes derived from the modulator analysis is applied to the outputs of this second multiband filter.
; ; The uppermost band of the filter bank is always a highpass filter. This is to allow high frequency sibilants in the modulator signal to be accurately represented.
; ; The modulator signal is always the signal received at the left input channel. For best results it is recommended to use a high quality external microphone.
; 
; ; Carrier Source   - Source used as carrier signal. Either an internal synth or an external signal. If external is chosen, audio is taken from the right input channel.
; ; Filter Steepness - Steepness of the filters used for both analysis and carrier processing.
; ; Synth Type       - Type of oscillator used by the internal synthesizer. Choose between sawtooth, square, pulse or noise.
; ; Base             - Frequency of the lowest filter (both analysis and processing) expressed as a MIDI note number.
; ; Number           - Number of filters that constitute the multibank filters used during both the analysis of the modulator and the carrier processing.
; ; Bandwidth        - Bandwidth of the bandpass filters expressed in octaves.
; ; Spacing          - Spacing between the bandpass filters expressed in semitones.
; ; BPF              - Gain of the bank of bandpass filters.
; ; HPF              - Gain of the single highpass filter.
; ; Gate Input       - Activating this switch will apply a noise gate to the modulator signal. This option might be useful if the microphone used in rather noisy, such as would be the case if using the built-in microphone on a laptop, or if working in a noisy environment.
; 
; ; Additionally the user can select sound files for either or both the modulator and carrier in the vocoder.
; ; Pressing play on either of these, once a file has been loaded, will bypass other sources as options for modulator/carrier.
; ; Files will play looped.
; Adapted for cdp-web (GUI controls → chn_k parameters; on/off switch defaults to on; defaults adjusted to sound offline; MIDI keyboard → ;@note phrase). The original GUI section is not included.

;sr is set by the host
ksmps       =        64
nchnls      =        2
0dbfs       =        1     ; MAXIMUM AMPLITUDE
            massign  0,2

gisine   ftgen   0, 0, 4096, 10, 1
gaSyn    init    0

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "Play1", 1, 1, 0, 0, 1   ; PLAY
chn_k "Play2", 1, 1, 0, 0, 1   ; PLAY
chn_k "base", 1, 2, 40, 24, 80   ; Base
chn_k "num", 1, 1, 16, 1, 100   ; Number
chn_k "bw", 1, 2, 0.1, 0.01, 1   ; Bandwidth
chn_k "incr", 1, 2, 5, 1, 12   ; Spacing
; @group Carrier Source
chn_k "CarSource", 1, 1, 1, 1, 2   ; 1 Synth · 2 Right chan
chn_k "steepness", 1, 1, 2, 1, 2   ; 1 12dB/oct · 2 24dB/oct
chn_k "SynType", 1, 1, 1, 1, 4   ; 1 saw · 2 square · 3 pulse · 4 noise
; @group BPF
chn_k "BPGain", 1, 2, 0.6, 0, 1   ; BPGain
chn_k "HPGain", 1, 2, 0.25, 0, 1   ; HPGain
chn_k "gate", 1, 1, 0, 0, 1   ; Gate Input
chn_k "level", 1, 2, 1, 0, 100   ; Level

; Played from a MIDI keyboard in the original. These notes are played
; into it instead — edit them freely: ;@note start dur key velocity
;@note  0.10  0.35  60 96
;@note  0.50  0.35  64 100
;@note  0.90  0.35  67 104
;@note  1.30  0.35  72 110
;@note  1.80  1.40  60 90
;@note  1.80  1.40  67 90
;@note  1.80  1.40  76 90

opcode VocoderChannel, a, aakkkkii                        ; MODE UDO 
 aMod,aCar,ksteepness,kbase,kbw,kincr,icount,inum  xin    ; NAME INPUT VARIABLES
 kcf       =    cpsmidinn(kbase+(icount*kincr))           ; DERIVE FREQUENCY FOR *THIS* BANDPASS FILTER BASED ON BASE FREQUENCY AND FILTER NUMBER (icount)
 icount    =    icount + 1                                ; INCREMENT COUNTER IN PREPARTION FOR NEXT FILTER
 
 aModF     =    0
 if kcf>15000 goto SKIP                                   ; IF FILTER FREQUENCY EXCEEDS A SENSIBLE LIMIT SKIP THE CREATION OF THIS FILTER AND END RECURSION
 
 aModF    butbp      aMod,kcf,kbw*kcf                     ; BANDPASS FILTER MODULATOR
 
 if ksteepness=2 then                                     ; IF 24DB PER OCT MODE IS CHOSEN...
   aModF  butbp      aModF,kcf,kbw*kcf                    ; ...BANDPASS FILTER AGAIN TO SHARPEN CUTOFF SLOPES
 endif                                                    ; END OF THIS CONDITIONAL BRANCH
 aEnv     follow2    aModF, 0.05, 0.05                    ; FOLLOW THE ENVELOPE OF THE FILTERED AUDIO
 
 aCarF    butbp      aCar,kcf,kbw*kcf                     ; BANDPASS FILTER CARRIER
 if ksteepness=2 then                                     ; IF 24 DB PER OCT IS CHOSEN...
   aCarF  butbp      aCarF,kcf,kbw*kcf                    ; ...BANDPASS FILTER AGAIN TO SHARPEN CUTOFF SLOPES
 endif                                                    ; END OF THIS CONDITIONAL BRANCH
 
 amix    init    0                                        ; INITIALISE MIX VARIABLE CONTAINING ALL SUBSEQUENT BANDS
 
 if    icount < inum    then                              ; IF MORE FILTERS STILL NEED TO BE CREATED...
     amix    VocoderChannel    aMod,aCar,ksteepness,kbase,kbw,kincr,icount,inum    ;...CALL UDO AGAIN WITH INCREMENTED COUNTER
 endif                                                    ; END OF THIS CONDITIONAL BRANCH
 SKIP:                                                    ; LABEL
     xout    amix + (aCarF*aEnv)                          ; MIX LOCAL BAND WITH SUBSEQUENT BANDS GENERATED VIA RECURSION
endop                                                     ; END OF UDO





gSfilepath1    init    ""
gSfilepath2    init    ""
gkFileChans1,gkFileChans2    init    0


opcode FileNameFromPath,S,S        ; Extract a file name (as a string) from a full path (also as a string)
 Ssrc    xin                       ; Read in the file path string
 icnt    strlen    Ssrc            ; Get the length of the file path string
 LOOP:                             ; Loop back to here when checking for a backslash
 iasc    strchar Ssrc, icnt        ; Read ascii value of current letter for checking
 if iasc==92 igoto ESCAPE          ; If it is a backslash, escape from loop
 loopgt    icnt,1,0,LOOP          ; Loop back and decrement counter which is also used as an index into the string
 ESCAPE:                           ; Escape point once the backslash has been found
 Sname    strsub Ssrc, icnt+1, -1  ; Create a new string of just the file name
    xout    Sname                  ; Send it back to the caller instrument
endop



instr    1    ;READ IN WIDGETS
 gSfilepath1    chnget    "filename1"        ; read in file path string from filebutton widget
 gSfilepath2    chnget    "filename2"        ; read in file path string from filebutton widget 
 if changed:k(gSfilepath1)==1 then           ; call instrument to update waveform viewer  
  event "i",98,0,0
 elseif changed:k(gSfilepath2)==1 then       ; call instrument to update waveform viewer  
  event "i",99,0,0
 endif

 gkPlay1        chnget    "Play1"
 gkPlay2        chnget    "Play2"
 
 if changed:k(gkPlay2)==1 then
  if gkPlay2==1 && gkFileChans2>0 then
   event "i",3,0,-1
  else
   turnoff2 3,0,0
  endif
 endif

 if changed:k(gkPlay1)==1 then
  if gkPlay1==1 && gkFileChans1>0 then
   event "i", 4, 0, -1
  else
   turnoff2 4, 0, 0
  endif
 endif
 
 kPortTime      linseg    0, 0.001, 0.1
 gkCarSource    chnget    "CarSource"
 gkbase         chnget    "base"
 gkbase         portk     gkbase, kPortTime
 gknum          chnget    "num"
 gkbw           chnget    "bw"     
 gkbw           portk     gkbw, kPortTime
 gkincr         chnget    "incr"
 gkincr         portk     gkincr, kPortTime    
 gkBPGain       chnget    "BPGain"
 gkHPGain       chnget    "HPGain"
 gksteepness    chnget    "steepness"
 gkSynType      chnget    "SynType"
 gkgate         chnget    "gate"
 gklevel        chnget    "level"
endin

instr    2    ;SIMPLE SYNTH
    icps    cpsmidi                  ; READ MIDI NOTE IN CPS FORMAT
    icps    =    icps*0.5            ; TRANSPOSE DOWN AND OCTAVE
    aenv    linsegr    0,0.01,1,0.02,0 ; CREATE A SIMPLE GATE-TYPE ENVELOPE

    if gkSynType==1 then             ; IF SYNTH TYPE CHOSEN FROM BUTTON BANK GUI IS SAWTOOTH...
     a1    vco2    1, icps           ; ...CREATE A SAWTOOTH WAVE TONE
     a1    tone    a1, 12000         ; LOWPASS FILTER THE SOUND
    elseif gkSynType=2 then          ; IF SYNTH TYPE CHOSEN FROM BUTTON BANK GUI IS SQUARE...
     a1    vco2    1, icps, 2, 0.5   ; ...CREATE A SQUARE WAVE TONE
     a1    tone    a1, 12000         ; LOWPASS FILTER THE SOUND
    elseif gkSynType=3 then          ; IF SYNTH TYPE CHOSEN FROM BUTTON BANK GUI IS PULSE...
     a1    vco2    1, icps, 2, 0.1   ; ...CREATE A PULSE WAVE TONE
     a1    tone    a1, 12000         ; LOWPASS FILTER THE SOUND
    else                             ; OTHERWISE...
     a1    pinkish 10                ; ...CREATE SOME PINK NOISE
     a1    butbp   a1, icps, icps    ; BANDPASS FILTER THE SOUND. BANDWIDTH = 1 OCTAVE. NARROW BANDWIDTH IF YOU WANT MORE OF A SENSE OF PITCH IN THE NOISE SIGNAL.
    endif                            ; END OF THIS CONDITIONAL BRANCH
    gaSyn    =    gaSyn + (a1*aenv)  ; APPLY ENVELOPE
endin

instr 3 ; Carrier file
  if i(gkFileChans2)==1 then
   gaCar1 inch 1
   gaCar2 =       gaCar1
  else
   gaCar1 inch 1
   gaCar2 inch 2
  endif
endin

instr 4 ; Modulator file
  if i(gkFileChans1)==1 then
   gaMod1 inch 1
   gaMod2 =       gaMod1
  else
   gaMod1 inch 1
   gaMod2 inch 2
  endif
endin


instr    10 ; vocoder
 
 if gkPlay1==1 then
  aMod1 = gaMod1
  aMod2 = gaMod2
 else
  aMod1   inch 1                                ; READ LIVE AUDIO FROM THE COMPUTER'S LEFT INPUT CHANNEL
  aMod2   =    aMod1
 endif
 
 ;GATE MODULATOR SIGNAL
 if gkgate==1 then                               ; IF 'Gate Modulator' SWITCH IS ON....
  krms    rms      aMod1 + aMod2                 ; SCAN RMS OF MODUALTOR SIGNAL
  kgate   =        (krms < 0.05 ? 0 : 1)         ; IF RMS OF MODULATOR SIGNAL IS BELOW A THRESHOLD, GATE WILL BE CLOSED (ZERO) OTHERWISE IT WILL BE OPEN ('1'). LOWER THE THRESHOLD IF THE GATE IS CUTTING OUT TOO MUCH DESIRED SIGNAL, RAISE IT IF TOO MUCH EXTRANEOUS NOISE IS ENTERING THE OUTPUT SIGNAL.
  kgate   port     kgate, 0.01                   ; DAMP THE OPENING AND CLOSING OF THE GATE SLIGHTLY
  agate   interp   kgate                         ; INTERPOLATE GATE VALUE AND CREATE AN A-RATE VERSION
  aMod1   *=       agate                         ; APPLY THE GATE TO THE MODULATOR SIGNAL
  aMod2   *=       agate                         ; APPLY THE GATE TO THE MODULATOR SIGNAL
 endif
 
 aCar1    =        0
 aCar2    =        0

 if gkPlay2==1 then
  aCar1   =    gaCar1
  aCar2   =    gaCar2
 elseif gkCarSource==1 then                            ;  IF 'SYNTH' IS CHOSEN AS CARRIER SOURCE...
  aCar1   =    gaSyn                             ;  ...ASSIGN SYNTH SIGNAL FROM INSTR 2 AS CARRIER SIGNAL
  aCar2   =    gaSyn                             ;  ...ASSIGN SYNTH SIGNAL FROM INSTR 2 AS CARRIER SIGNAL
 else
  aCar1 inch 2
  aCar2 =    1
 endif

 ktrig    changed    gknum                       ; IF ANY OF THE INPUT VARIABLE ARE CHANGED GENERATE A MOMENTARY '1' VALUE (A BANG IN MAX-MSP LANGUAGE)
 if ktrig==1 then                                ; IF A CHANGED VALUE TRIGGER IS RECEIVED...
   reinit UPDATE                                 ; REINITIALISE THIS INSTRUMENT FROM THE LABEL 'UPDATE'
 endif                                           ; END OF THIS CONDITIONAL BRANCH
 UPDATE:                                         ; LABEL
 inum     init    i(gknum)                       ; CREATE AN INITIALISATION TIME VARIABLE FROM FLTK GUI CONTROL
     
 icount    init    0                             ; INITIALISE THE FILTER COUNTER TO ZERO
     amix1   VocoderChannel    aMod1,aCar1,gksteepness,gkbase,gkbw,gkincr,icount,inum    ;CALL 'VocoderChannel' UDO - (WILL RECURSE WITHIN THE UDO ITSELF FOR THEW REQUIRED NUMBER OF FILTERS
     amix2   VocoderChannel    aMod2,aCar2,gksteepness,gkbase,gkbw,gkincr,icount,inum    ;CALL 'VocoderChannel' UDO - (WILL RECURSE WITHIN THE UDO ITSELF FOR THEW REQUIRED NUMBER OF FILTERS
 rireturn
 
 ;HIGH-PASS CHANNEL
 kHPcf    =        cpsmidinn(gkbase+(inum*gkincr)+1) ; HIGHPASS FILTER CUTOFF (ONE INCREMENT ABOVE THE HIGHEST BANDPASS FILTER)
 kHPcf    limit    kHPcf,2000,18000                ; LIMIT THE HIGHPASS FILTER TO BE WITHIN SENSIBLE LIMITS
 
 aModHP1    buthp    aMod1, kHPcf                  ; HIGHPASS FILTER THE MODULATOR
 aModHP2    buthp    aMod2, kHPcf                  ; HIGHPASS FILTER THE MODULATOR
 aEnv       follow2  aModHP1+aModHP2,0.01,0.01     ; FOLLOW THE HIGHPASS FILTERED MODULATOR'S AMPLITUDE ENVELOPE
 aCarHP1    buthp    aCar1, kHPcf                  ; HIGHPASS FILTER THE CARRIER
 aCarHP2    buthp    aCar2, kHPcf                  ; HIGHPASS FILTER THE CARRIER
 amix1    =    ((amix1*gkBPGain*5)+(aCarHP1*aEnv*gkHPGain*3))    ;MIX THE HIGHPASS FILTERED CARRIER WITH THE BANDPASS FILTERS. APPLY THE MODULATOR'S ENVELOPE.
 amix2    =    ((amix2*gkBPGain*5)+(aCarHP2*aEnv*gkHPGain*3))    ;MIX THE HIGHPASS FILTERED CARRIER WITH THE BANDPASS FILTERS. APPLY THE MODULATOR'S ENVELOPE.

 ;amix1    balance   amix1, aMod1
 ;amix2    balance   amix2, aMod2
 amix1    *=        gklevel
 amix2    *=        gklevel
 
     outch 1, amix1
     outch 2, amix2 ; SEND AUDIO TO THE OUTPUTS
     clear    gaSyn                               ; CLEAR THE INTERNAL SYNTH ACCUMULATING GLOBAL VARIABLE, READ FOR THE NEXT PERF. PASS

endin





instr    98
 Smessage sprintfk "file(%s)", gSfilepath1            ; print sound file image to fileplayer
 chnset Smessage, "filer1"

 /* write file name to GUI */
 Sname FileNameFromPath    gSfilepath1                ; Call UDO to extract file name from the full path
 Smessage sprintfk "text(%s)",Sname                ; create string to update text() identifier for label widget
 chnset Smessage, "stringbox1"                    ; send string to  widget
 gkFileChans1 init  filenchnls:i(gSfilepath1)
endin

instr    99
 Smessage sprintfk "file(%s)", gSfilepath2            ; print sound file image to fileplayer
 chnset Smessage, "filer2"

 /* write file name to GUI */
 Sname FileNameFromPath    gSfilepath2                ; Call UDO to extract file name from the full path
 Smessage sprintfk "text(%s)",Sname                ; create string to update text() identifier for label widget
 chnset Smessage, "stringbox2"                    ; send string to  widget
 gkFileChans2 init  filenchnls:i(gSfilepath2)
endin


instr 2000 ; meter and spectrogram

a1,a2 monitor

; meter
if   metro:k(10)==1 then
reinit REFRESH_METER
endif
REFRESH_METER:
kres init    0
kres limit   kres-0.001,0,1 
kres peak    a1                            
rireturn
chnset kres, "vMeter1"              
if release:k()==1 then
 chnset k(0), "vMeter1"              
endif

endin


</CsInstruments>

<CsScore>
i 1    0 [60*60*24*7]    ;READ IN WIDGETS
i 10   0 [60*60*24*7]    ;VOCODER
i 2000 0 [60*60*24*7]    ;METER
</CsScore>

</CsoundSynthesizer>
