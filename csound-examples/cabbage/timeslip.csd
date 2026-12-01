<CsoundSynthesizer>

<CsOptions>   
-dm0 -n
</CsOptions>

<CsInstruments>
; Time Slip — Cabbage examples (Iain McCurdy): Effects/Time/TimeSlip.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; TimeSlip.csd
; ; Written by Iain McCurdy, 2015
; 
; ; Implements realtime time stretching by buffering the realtime audio stream and then triggering event grains reading from the buffer.
; 
; ; Time Stretch    -    amount of time stretching.
; ;            e.g.
; ;             1 = no time stretching
; ;             2 = half speed
; ;             4 = quarter speed etc...
; ;             As soon as 'Time Stretch' returns to '1' a quick crossfade is made back to the live audio stream.
; ; Freeze    -    Activating this button if time stretching is already in progress will freeze time stretching completely (time stretch = infinity)
; ;              Sliding Time Stretch all the way to the right will also trigger the freeze button.
; ;             Density and grain size will be unaffected.
; 
; ; Overlaps    -    Number of grains allowed to overlaps simultaneously. Normally set to 2.
; ; Density    -    Initial density when time stretching begins.
; ;            Density also depends upon time stretching factor
; ;            Density reduces as stretch increases while grain duration increases, therefore overlaps remains constant.
; ; Rand.When    -    Adds a random factor to when grains will start. This can be used to reduce or prevent artefacts produced through strict periodic production of grains.
; ; Rand.Where    -    Adds a random factor to from where in the buffer grains will be read. This can be used to reduce or prevent artefacts produced through strict periodic production of grains.
; ; Wet        -    Level control of the wet (time stretching) sound.
; ;             This should be adjusted to set a good balance between the dry sound (time stretch=1) and when the time stretching begins (time stretch>1)
; ;             Higher densities will result in higher amplitudes when stretching.
; Adapted for cdp-web (GUI controls → chn_k parameters; defaults adjusted to sound offline). The original GUI section is not included.

; sr is set by host
ksmps         =     32    ; NUMBER OF AUDIO SAMPLES IN EACH CONTROL CYCLE
nchnls         =     2    ; NUMBER OF CHANNELS (1=MONO)
0dbfs        =    1    ; MAXIMUM AMPLITUDE
            
giBuffL    ftgen    1,0,(2^24)+1,2,0
giBuffR    ftgen    2,0,(2^24)+1,2,0
gihanning    ftgen    0,  0, 131073,  20,   2, 1                    ; HANNING WINDOW

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "stretch", 1, 2, 4, 1, 20   ; stretch
chn_k "realtime", 1, 1, 0, 0, 1   ; Realtime
chn_k "freeze", 1, 1, 0, 0, 1   ; Freeze
chn_k "GrainScale", 1, 1, 1, 0, 1   ; Grain Scale
chn_k "overlaps", 1, 1, 4, 1, 50   ; Overlaps
chn_k "dens", 1, 1, 8, 1, 50   ; Density
chn_k "RndWhen", 1, 2, 0.05, 0, 1   ; Rand.When
chn_k "RndWhere", 1, 2, 0.05, 0, 1   ; Rand.Where
chn_k "wet", 1, 2, 0.5, 0, 1   ; Wet
chn_k "level", 1, 2, 1, 0, 1   ; Level

instr    1
 kporttime    linseg    0,0.01,0.1
 gkstretch    chnget    "stretch"
 gkstretchP    portk    gkstretch,kporttime
 gkoverlaps    chnget    "overlaps"
 gkdens        chnget    "dens"
 gkRndWhen    chnget    "RndWhen"
 gkRndWhere    chnget    "RndWhere"
 gkwet        chnget    "wet"
 gklevel    chnget    "level"
 gkfreeze    chnget    "freeze"
 gkrealtime    chnget    "realtime"
 gkGrainScale    chnget    "GrainScale"
 gkfreeze    chnget    "freeze"
 
; if trigger:k(gkfreeze,0.5,1)==1 then
;   chnset 20, "stretch"
; elseif trigger:k(gkrealtime,0.5,1)==1 then
;  chnset 1, "stretch"
; endif
     
 gaInL inch 1
 gaInR inch 2 ; READ REALTIME AUDIO INPUT
 
 gaWPhasor    phasor    sr/ftlen(giBuffL)        ; WRITE PHASOR
 kWPhasor    downsamp    gaWPhasor            ; K RATE VERSION OF WRITE PHASOR
         tablew    gaInL,gaWPhasor,giBuffL,1    ; WRITE STEREO AUDIO TO TABLES
         tablew    gaInR,gaWPhasor,giBuffR,1    ;
  
 if    gkstretch==1&&active:k(2)==0 then        ; IF TIME STRETCH SLIDER IS AT '1' AND 'REALTIME' MODE IS NOT YET ACTIVE, ACTIVATE IT
  event    "i",2,0,-1
  kOn    =    1                                ; TURN ON REALTIME BUTTON
     chnset    kOn,"realtime"
 elseif    gkstretch>1&&active:k(3)==0 then    ; IF TIME STRETCH SLIDER IS INCREASED BEYOND '1' AND 'TIME STRETCH' MODE IS NOT YET ACTIVE, ACTIVATE IT
  kOff    =    0
     chnset    kOff,"realtime"                    ; TURN OFF REALTIME BUTTON
  event    "i",3,0,-1,kWPhasor                    ; TURN ON TIME STRETCH INSTRUMENT AND SEND IT CURRENT WRITE PHASOR POSITION
 endif
 
endin

instr    2    ; NORMAL PLAYBACK
 if gkstretch>1 then                        ; IF TIME STRETCH SLIDER IS INCREASED BEYOND '1' (LEFT-MOST) TURN OFF THIS NOTE
  turnoff
 endif
 aenv    linsegr    0,0.1,1,4/i(gkdens),0                ; RELEASE ENVELOPE
     outch 1, gaInL*aenv*gklevel
     outch 2, gaInR*aenv*gklevel
endin

instr    3    ; SLOWED PLAYBACK (TRIGGER SOUND GRAINS)
 gkRPhasor    phasor    (sr*(1-gkfreeze))/(ftlen(1)*gkstretchP),p4    ; READ START POINT PHASOR
 
 if gkstretch==1 then                ; IS TIME STRETCH SLIDER IS RETURNED TO '1' (LEFT-MOST), DEACTIVATE FREEZE BUTTON
  kOff    =    0
      chnset    kOff,"freeze"
  turnoff
 endif
 
 if gkstretch==20&&gkfreeze==0 then        ; TURN ON FREEZE BUTTON IF TIME STRETCH SLIDER IS MOVED ALL THE WAY TO THE RIGHT 
  kOn    =    1
      chnset    kOn,"freeze"
 elseif trigger:k(gkstretch,19.999,1)==1 then
      chnset    kOff,"freeze"    
 endif

 if trigger:k(gkrealtime,0.5,0)==1&&gkstretch>1 then    ; IF REALTIME BUTTON IS ACTIVATED RETURN TIME STRETCH SLIDER TO '1' (LEFT-MOST)
  kReset    =    1
          chnset    kReset,"stretch"
 endif

 ksize         =    gkGrainScale==1 ? (2*gkstretchP)/gkdens          : 1/gkdens
 kdens        =    gkGrainScale==1 ? (gkdens*gkoverlaps)/gkstretchP : (gkdens*gkoverlaps)/4
 
 ktrig    metro    kdens                        ; METRONOME TO TRIGGER GRAINS
 schedkwhen    ktrig,0,0,4,random:k(0,gkRndWhen),ksize     ; TRIGGER GRAINS
endin

instr    4    ; SOUND GRAINS
 aenv    poscil    1,1/p3,gihanning
 aPtr    line    0,p3,p3*sr
 aPtr    +=    (i(gkRPhasor)*ftlen(giBuffL)) + (random:i(-i(gkRndWhere),0) * sr)
 aSigL    tablei    aPtr,giBuffL
 aSigR    tablei    aPtr,giBuffR

 if gkstretch==1 then            ; RELEASE ENVELOPE - USED IF GRAINS ARE INTERRUPTED BY THE TIME STRETCH SLIDER IS RETURNED TO '1'/REALTIME EITHER BY DRAGGING THE SLIDER OR BY ACTIVATING THE REALTIME BUTTON
  arel    linsegr    1,0.2,0
  aSigL    *=    arel
  aSigR    *=    arel
      turnoff
 endif

     outch 1, aSigL*aenv*gklevel*gkwet
     outch 2, aSigR*aenv*gklevel*gkwet
endin

</CsInstruments>

<CsScore>
i 1 0 [3600*24*7]
</CsScore>

</CsoundSynthesizer>
