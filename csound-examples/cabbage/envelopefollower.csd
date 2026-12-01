<CsoundSynthesizer>
<CsOptions>
-d -n
</CsOptions>
<CsInstruments>
; Envelope Follower — Cabbage examples (Iain McCurdy): Effects/Filters/EnvelopeFollower.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; ; apeCsound: no changes
; 
; /* Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; EnvelopeFollower.csd
; ; Written by Iain McCurdy, 2012.
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

; sr is set by host
ksmps  =  64
nchnls =  2
0dbfs  =  1

; Author: Iain McCurdy (2012)

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "sens", 1, 2, 0.65, 0, 1   ; Sensitivity
chn_k "att", 1, 2, 0.01, 0.001, 0.5   ; Att.
chn_k "rel", 1, 2, 0.2, 0.001, 0.5   ; Dec.
chn_k "freq", 1, 2, 1000, 10, 10000   ; Frequency
chn_k "type", 1, 1, 1, 1, 4   ; 1 lpf18 · 2 moogladder · 3 butlp · 4 tone
chn_k "res", 1, 2, 0.75, 0, 1   ; Resonance
chn_k "dist", 1, 2, 0, 0, 1   ; Distortion
chn_k "level", 1, 2, 1, 0, 1   ; Level

opcode  EnvelopeFollower,a,akkkkkkk
    ain, ksens, katt, krel, kfreq, ktype, kres, kdist  xin            ; READ IN INPUT ARGUMENTS
    setksmps    4
    ;                    ATTCK.REL.  -  ADJUST THE RESPONSE OF THE ENVELOPE FOLLOWER HERE
    aFollow     follow2           ain, katt, krel                     ; AMPLITUDE FOLLOWING AUDIO SIGNAL
    kFollow     downsamp          aFollow                             ; DOWNSAMPLE TO K-RATE
    kFollow     expcurve          kFollow/0dbfs, 0.5                  ; ADJUSTMENT OF THE RESPONSE OF DYNAMICS TO FILTER FREQUENCY MODULATION
    kFrq        =                 kfreq + (kFollow * ksens * 10000)   ; CREATE A LEFT CHANNEL MODULATING FREQUENCY BASE ON THE STATIC VALUE CREATED BY kfreq AND THE AMOUNT OF DYNAMIC ENVELOPE FOLLOWING GOVERNED BY ksens
    kFrq        limit             kFrq, 20,sr/2                       ; LIMIT FREQUENCY RANGE TO PREVENT OUT OF RANGE FREQUENCIES  
    if ktype==1 then
     aout       lpf18             ain, kFrq, kres, kdist              ; REDEFINE AUDIO SIGNAL AS FILTERED VERSION OF ITSELF
    elseif ktype==2 then
     aout       moogladder        ain, kFrq, kres                     ; REDEFINE AUDIO SIGNAL AS FILTERED VERSION OF ITSELF
    elseif ktype==3 then
     aFrq   interp  kFrq
     aout       butlp             ain, aFrq                           ; REDEFINE AUDIO SIGNAL AS FILTERED VERSION OF ITSELF
    elseif ktype==4 then
     aout       tone              ain, kFrq                           ; REDEFINE AUDIO SIGNAL AS FILTERED VERSION OF ITSELF
    endif
                xout              aout                                ; SEND AUDIO BACK TO CALLER INSTRUMENT
endop

opcode  SwitchPort, k, kii
    kin,iupport,idnport xin
    kold        init              0
    kporttime   =                 (kin < kold ? idnport : iupport)
    kout        portk             kin, kporttime
    kold        =                 kout
                xout              kout
endop

instr 1
ksens           chnget            "sens"
katt            chnget            "att"
krel            chnget            "rel"
kfreq           chnget            "freq"
ktype           chnget            "type"
ktype           init              1
kres            chnget            "res"
kdist           chnget            "dist"
klevel          chnget            "level"
a1 inch 1
a2 inch 2


if changed:k(ktype)==1 then
 if ktype==1 then
                chnset            "visible(1)", "distID"
                chnset            "visible(1)", "resID"
 elseif ktype==2 then
                chnset            "visible(0)", "distID"
                chnset            "visible(1)", "resID"
 else
                chnset            "visible(0)", "distID"
                chnset            "visible(0)", "resID"
 endif
endif

/*level meter*/
amix            sum               a1, a2
krms            rms               amix * 0.5
krms            pow               krms, 0.75
krms            SwitchPort        krms, 0.01, 0.05
                chnset            krms, "Meter"

a1              EnvelopeFollower  a1, ksens, katt, krel, kfreq, ktype, kres * 0.95, kdist * 100
a2              EnvelopeFollower  a2, ksens, katt, krel, kfreq, ktype, kres * 0.95, kdist * 100
a1              =                 a1 * klevel * (1 - ((kdist * 0.3) ^ 0.02))                     ; scale amplitude according to distortion level (to compensate for gain increases it applies)
a2              =                 a2 * klevel * (1 - ((kdist * 0.3) ^ 0.02))
                outch 1, a1, 2, a2
endin

</CsInstruments>

<CsScore>
i 1 0 [60 * 60 * 24 * 7]
</CsScore>

</CsoundSynthesizer>
