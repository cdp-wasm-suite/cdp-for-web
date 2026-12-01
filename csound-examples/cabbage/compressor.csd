<CsoundSynthesizer>

<CsOptions>
-dm0 -n -+rtmidi=null -M0
</CsOptions>

<CsInstruments>
; Compressor — Cabbage examples (Iain McCurdy): Effects/Dynamics/Compressor.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; Compressor.csd
; ; Written by Iain McCurdy, 2016, 2021
; 
; ; Encapsulation of the compressor opcode
; 
; ; A compressor is a dynamics processor that essentially applies waveshaping to an audio signal.
; ; In the case of a typical compressor, increasingly high dynamics will be increasingly attenuated thereby reducing the dynamic range of a signal.
; ; This can be useful in forcing a dynamically expressive signal to sit better within a mix of signals or for processing a final mix so that it functions better when listened to in an environment with background noise.
; 
; ; When reference is made to a soft knee, this is the part of the dynamic mapping function that separates the lower response region and the upper response region.
; ; Below the 'knee' the dynamic tranformation is 1:1, i.e. no change.
; 
; ; Threshold -   Lowest decibel level that will be allowed through. Can be used to remove low level noise from a signal. A setting of zero will defeat this feature.
; ; Low Knee  -   Decibel point at which the 'soft knee'
; ; High Knee -   Decibel point at which the 'soft knee' terminates
; ; Attack    -   Attack time of the compressor
; ; Release   -   Release time of the compressor
; ; Ratio     -   Compression ratio of the upper compressor response region
; ; Lookahead -   Essentially this is a delay that will be applied to the signal that will be compressed (the track signal will always be un-delayed).
; ;           This can be useful for making sure that the compressor responds appropriately to fast attacks (at the expense of some added latency by the delay).
; ;           This is an initialisation time parameter so making changes to it will interrupt the realtime audio stream
; ; Gain      -   A make-up gain control. Use this to compensate for loss of power caused by certain compressor settings.
; ; Autogain  -   automatic compensation of gain loss caused by increasing ratio and reducing the knee breakpoints
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

;sr is set by host
ksmps    =     32
nchnls   =     2
0dbfs    =     1

; Author: Iain McCurdy (2016,21)

giTabSize = 4096
gidBRange = 90
giTF  ftgen  1, 0, giTabSize, 2, 0 ; used for creating the table
giTF2 ftgen  2, 0, giTabSize, 2, 0 ; used for display

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "InGain", 1, 1, 0, -36, 36   ; In Gain
chn_k "thresh", 1, 1, -90, -90, 0   ; Threshold
chn_k "att", 1, 2, 0.01, 0, 1   ; Attack
chn_k "rel", 1, 2, 0.05, 0, 1   ; Release
chn_k "ratio", 1, 2, 5, 1, 300   ; Ratio
chn_k "look", 1, 2, 0.01, 0, 1   ; Lookahead
chn_k "gain", 1, 1, 0, -36, 36   ; Out Gain
chn_k "LowKnee", 1, 2, -36, -90, 0   ; min
chn_k "HighKnee", 1, 2, -24, -90, 0   ; max
chn_k "Autogain", 1, 1, 0, 0, 1   ; Autogain

instr 1
 kInGain       chnget      "InGain"                        ; read in widgets
 kthresh       chnget      "thresh"
 kLowKnee      chnget      "LowKnee"
 kHighKnee     chnget      "HighKnee"
               chnset      kLowKnee, "LowKneeD"
               chnset      kHighKnee, "HighKneeD"
 katt          chnget      "att"
 krel          chnget      "rel"
 kratio        chnget      "ratio"
 kgain         chnget      "gain"
 klook         chnget      "look"                          ; look-ahead time (this will have to be cast as an i-time variable)
 klook         init        0.01                            
 aL inch 1
 aR inch 2 ; read in live audio
 ;aL diskin2 "/Users/imccurdy/Documents/iainmccurdy.org/CsoundRealtimeExamples/SourceMaterials/Benjamin.wav",1,0,1
 ;aR=aL
 aL *= ampdbfs(kInGain)
 aR *= ampdbfs(kInGain)
 
 if changed:k(kthresh,kLowKnee,kHighKnee,kratio)==1 then
  reinit REBUILD_TABLE
 endif
 REBUILD_TABLE:
 iThrBP = gidBRange + i(kthresh)  
 iBP    = gidBRange + i(kHighKnee) + ((i(kLowKnee) - i(kHighKnee)) * 0.5)
 iv1    = 0
 id1    = (iThrBP/gidBRange)
 iv2    = iThrBP/gidBRange
 id2    = iBP/gidBRange - iv2
 iv3    = iBP/gidBRange
 id3    = (1 - id2 - id1) * i(kratio)
 iv4    = 1
 giTF  ftgen      1, 0, giTabSize, -7, iv1, id1*giTabSize, 0,0, iv2, id2*giTabSize, iv3, id3*giTabSize, iv4
       tableicopy 2, 1
       chnset "tableNumber(2)", "table1"
 rireturn
          
 if changed(klook)==1 then                                 ; if slider is moved...
               reinit      REINIT                          ; ... reinit
 endif
 REINIT:
 aC_L          compress2   aL, aL, kthresh, kLowKnee, kHighKnee, kratio, katt, krel, i(klook) ; compress both channels
 aC_R          compress2   aR, aR, kthresh, kLowKnee, kHighKnee, kratio, katt, krel, i(klook)
 aC_L          *=          ampdb(kgain)                    ; apply make up gain
 aC_R          *=          ampdb(kgain)
 rireturn
 
 kAutogain     chnget      "Autogain"
  kBP          =     kHighKnee - ((kHighKnee - kLowKnee) * 0.5)
  kFinal       =     kBP + abs(kBP)/kratio
  kMakeUpGain  =     ampdbfs(-kFinal)
 if kAutogain==1 then
 else
  kMakeUpGain  =           1
 endif
 aC_L          *=          kMakeUpGain
 aC_R          *=          kMakeUpGain
               outch 1, aC_L
               outch 2, aC_R
       
 ; meter
 if   metro:k(10)==1 then
 reinit REFRESH_METER
 endif
 REFRESH_METER:
 kres1,kres2 init    0
 kres1 limit   kres1-0.001,0,1 
 kres1 peak    aL
 kres2 limit   kres2-0.001,0,1 
 kres2 peak    aC_L
 rireturn
 kres1  lagud  kres1, 0.001, 0.01
 kres2  lagud  kres2, 0.001, 0.01
 chnset kres1, "vMeter1"              
 chnset kres2, "vMeter2"              

endin

</CsInstruments>

<CsScore>
i 1 0 [3600*24*7]   ; play instr 1 for 1 week
</CsScore>

</CsoundSynthesizer>
