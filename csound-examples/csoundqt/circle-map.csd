<CsoundSynthesizer>
<CsOptions>
</CsOptions>
<CsInstruments>
; Circle Map — CsoundQt examples: Miscellaneous/Circle_Map.csd
; Author: Michael Gogins. Licence: GPL-3.0 or LGPL-2.1 (CsoundQt examples), used here under LGPL-2.1-or-later.
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

; C I R C L E   M A P   D E M O N S T R A T I O N
; Copyright 2012 by Michael Gogins.
; This software is licesed under the terms of the Library GNU Public License verson 3.
;
; With patience, quite an amazing zoo of sounds can be coaxed from this instrument.
; There are fiddly places where the spinners not the sliders must be used. 
; There are gaps in the coupling parameter space where nothing happens. Be patient!
; 
; This is tricky to get to work because it must run at ksmps=1, but the user interface will 
; then tend to interrupt the audio stream. Try rendering in a separate thread and 
; with a large hardware buffer size.
; 
; Also, note that that font is Courier New 8 point with "tab size" 28.

sr      = 44100
ksmps   = 1
nchnls  = 2
0dbfs   = 10


;cdp-web: chn_k "kin_coupling", 1   ; (declared with a range below)
;cdp-web: chn_k "kin_filter_frequency", 1   ; (declared with a range below)
;cdp-web: chn_k "kin_filter_q", 1   ; (declared with a range below)
;cdp-web: chn_k "kin_frequency", 1   ; (declared with a range below)
;cdp-web: chn_k "kin_master_level", 1   ; (declared with a range below)
;cdp-web: chn_k "kin_reverb_feedback", 1   ; (declared with a range below)
;cdp-web: chn_k "kin_reverb_wet", 1   ; (declared with a range below)
chn_k "kout_amplitude", 2
chn_k "kout_frequency", 2
chn_k "kphase_increment", 2


                                alwayson        "CircleMap"
                        
                                ;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
                                ; Circle map (See Essl, daFX 2006)
                                ;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; ---- parameters (were GUI controls): automatable in the node ----
chn_k "kin_frequency", 1, 2, 16084.656, 0, 20000   ; Circlemap coupling
chn_k "kin_coupling", 1, 2, 0.9556, 0, 10   ; Circlemap frequency
chn_k "kin_filter_frequency", 1, 2, 6904.7619, 0, 15000   ; Moog filter Q
chn_k "kin_filter_q", 1, 2, 0.84656085, 0, 1.25   ; Moog filter frequency
chn_k "kin_reverb_feedback", 1, 2, 0.81481481, 0, 1   ; Reverberation wet/dry
chn_k "kin_reverb_wet", 1, 2, 0.78306878, 0, 1   ; Reverberation feedback
chn_k "kin_master_level", 1, 2, 1.8518519, 0, 10   ; Reverberation wet/dry

                                instr           CircleMap
isine                           ftgenonce		0, 0, 65536, 10, 1
itwopi                          init			6.283185307179586476925286766559
								print			itwopi
aphase0                         init            0
kin_frequency		            chnget         "kin_frequency"
kin_coupling		            chnget         "kin_coupling"
kphase_increment                =               kin_frequency / sr
aphase                          =               (aphase0 + kphase_increment - (kin_coupling / itwopi) * sin(itwopi * aphase0)) % 1.0
aphase0                         =               aphase
asignal							table			aphase, isine, 1
                                ; Resonant filter.
kin_filter_frequency            chnget         "kin_filter_frequency"
kin_filter_q                    chnget         "kin_filter_q"
asignal                         moogladder      asignal, kin_filter_frequency, kin_filter_q, 1.00
                                ; Reverberation.
kin_reverb_feedback		        chnget         "kin_reverb_feedback"
aleftsignal, arightsignal       reverbsc        asignal, asignal, kin_reverb_feedback, 14000 
kin_reverb_wet		            chnget         "kin_reverb_wet"
kreverb_dry                     =               (1.0 - kin_reverb_wet)
aleftwet                        =               kin_reverb_wet * aleftsignal
arightwet                       =               kin_reverb_wet * arightsignal
aleftdry                        =               kreverb_dry * asignal
arightdry                       =               kreverb_dry * asignal
                                ; Anti-clicking.
anticlick                       linsegr         0.0, 0.1, 1.0, 1000, 1.0, 0.1, 0.0
kin_master_level				chnget         "kin_master_level"
aoutleft                        =               (aleftwet  + aleftdry)  * anticlick * kin_master_level
aoutright                       =               (arightwet + arightdry) * anticlick * kin_master_level
kright			                downsamp		aoutleft
kleft			                downsamp		aoutright
                                ; Display actual frequency and amplitude.
kout_frequency, kout_amplitude  ptrack  aoutleft, 1024
                                outch 1, aoutleft
                                outch 2, aoutright
                                dispfft 		aoutleft, 0.25, 1024
                                chnset  kout_frequency, "kout_frequency"
                                chnset  kout_amplitude, "kout_amplitude"
                                chnset  kphase_increment, "kphase_increment"
                                endin


</CsInstruments>
<CsScore>
f 0 36000
</CsScore>
</CsoundSynthesizer>
