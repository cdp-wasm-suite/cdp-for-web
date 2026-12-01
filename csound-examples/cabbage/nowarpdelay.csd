<CsoundSynthesizer>

<CsOptions>
-d -n
</CsOptions>

<CsInstruments>
; No Warp Delay — Cabbage examples (Iain McCurdy): Effects/Time/NoWarpDelay.csd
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
; ; No-Warp Delay
; ; Iain McCurdy, 2021
; 
; ; This is a dual/stereo delay effect using streaming phase vocoding so that changes in the delay tome will not cause glitches or pitch warping effects.
; ; The number of echoes is controlled by defination of the RT60 value so that rate of decay is independent of delay time
; ;    (unlike when using a feedback ratio control)
; 
; ; Maximum delay time is 5 seconds
; 
; ; In Gain         - gain control on the input signal
; ; Time L / Time R - control the delay times on the left and right channels independently
; ; Link            - links the Time L / Time R controls
; ; Time Scale      - scales the delay time on both channels
; ; Decay Time      - time for delays to decay to -60dB (RT60 time)
; ; Pan L / Pan R   - panning location for two delays
; ; FFT Size        - FFT window size used in the streaming spectral analysis.
; ;                   Smaller values will give better transient resolution, larger values better frequency resolution
; ; Dry/Wet         - Mix between the original input signal and the delayed signal
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

nchnls = 2
0dbfs  = 1

; UDO for the delay, this saves having to repeat a lot of code for both channels

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "InGain", 1, 2, 1, 0, 1   ; In Gain
chn_k "Link", 1, 1, 0, 0, 1   ; LINK
chn_k "DlyTimL", 1, 2, 0.2, 0.01, 5   ; Time L
chn_k "DlyTimR", 1, 2, 0.2, 0.01, 5   ; Time R
chn_k "TimeScale", 1, 2, 1, 0.01, 1   ; Time Scale
chn_k "DecayTime", 1, 2, 10, 0.001, 60   ; Decay Time
chn_k "PanL", 1, 2, 0, 0, 1   ; Pan L
chn_k "PanR", 1, 2, 1, 0, 1   ; Pan R
chn_k "FFTsize", 1, 1, 2, 1, 2   ; 1 FFTsize
chn_k "DryWet", 1, 2, 0.5, 0, 1   ; Dry/Wet

opcode	pvsdelay,a,akkiiiii
	ain,kDlyTim,kFBamt,iMaxDelay,iFFTsize,ioverlap,iwinsize,iwintype	xin
	f_FB		pvsinit 	iFFTsize,ioverlap,iwinsize,iwintype, 0		; INITIALISE FEEDBACK FSIG
	f_Dry  		pvsanal		ain, iFFTsize, ioverlap, iwinsize, iwintype	; ANALYSE THE AUDIO SIGNAL THAT WAS CREATED IN INSTRUMENT 1. OUTPUT AN F-SIGNAL.
	f_Mix		pvsmix		f_Dry, f_FB					                ; MIX AUDIO INPUT WITH FEEDBACK SIGNAL	
	ibuffer,ktime  	pvsbuffer	f_Mix, iMaxDelay+1/ksmps				; BUFFER FSIG
	khandle		init 		ibuffer						                ; INITIALISE HANDLE TO BUFFER
	kread		=		    ktime-kDlyTim					            ; READ POINTER LAGS BEHIND WRITE POINTER BY gkdlt SECONDS
	f_Delay  	pvsbufread  kread , khandle					            ; READ BUFFER
	f_FB		pvsgain 	f_Delay, kFBamt					            ; CREATE FEEDBACK F-SIGNAL FOR NEXT PASS
	aresyn 		pvsynth  	f_Delay						                ; RESYNTHESIZE THE f-SIGNAL AS AN AUDIO SIGNAL	
			    xout		aresyn						                ; SEND AUDIO BACK TO CALLER INSTRUMENT
endop

instr   1

aInL inch 1
aInR inch 2
kInGain    chnget "InGain"
kPortTime linseg 0, 0.001, 0.1
kInGain portk kInGain, kPortTime

aInL *= kInGain
aInR *= kInGain

kDlyTimL chnget "DlyTimL"
kDlyTimR chnget "DlyTimR"
kLink    chnget "Link"

; code for linking delay time controls
if kLink==1 then
 if changed:k(kDlyTimL)==1 then
  chnset kDlyTimL,"DlyTimR"
 elseif changed:k(kDlyTimR)==1 then
  chnset kDlyTimR,"DlyTimL"
 endif
endif

kTimeScale chnget "TimeScale"

kDecayTime   chnget "DecayTime"

; calculate feedback ratio for chosen RT60 value (left channel)
kNumL      =         kDecayTime / (kDlyTimL*kTimeScale)
kStepL     =         -60 / kNumL 
kFeedbackL =         ampdbfs(kStepL)

; calculate feedback ratio for chosen RT60 value (right channel)
kNumR      =         kDecayTime / (kDlyTimR*kTimeScale)
kStepR     =         -60 / kNumR
kFeedbackR =         ampdbfs(kStepR)

kPanL chnget "PanL"
kPanR chnget "PanR"

iMaxDelay=      5

kFFTsize chnget "FFTsize"
kFFTsize init   2

if changed:k(kFFTsize)==1 then
 reinit RESTART
endif
RESTART:

iFFTsize = 2 ^ (i(kFFTsize) + 8)

ioverlap =      iFFTsize/8
iwinsize =      iFFTsize
iwintype =      0

; call UDO
aOutL    pvsdelay aInL,kDlyTimL*kTimeScale,kFeedbackL,iMaxDelay,iFFTsize,ioverlap,iwinsize,iwintype
aOutR    pvsdelay aInR,kDlyTimR*kTimeScale,kFeedbackR,iMaxDelay,iFFTsize,ioverlap,iwinsize,iwintype

rireturn

; dry/wet control
kDryWet  chnget "DryWet"
kDry     limit  (2 - kDryWet*2), 0, 1
kWet     limit  (kDryWet * 2), 0, 1

; send audio mix to outputs
         outch 1, (aInL*kDry) + ((aOutL*(1-kPanL) + aOutR*(1-kPanR))*kWet), 2, (aInR*kDry) + ((aOutL*kPanL + aOutR*kPanR)*kWet)
                 
endin

</CsInstruments>

<CsScore>
i 1 0 [3600*24]
</CsScore>

</CsoundSynthesizer>
