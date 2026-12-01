<CsoundSynthesizer>
<CsOptions>
-n -dm0
</CsOptions>
<CsInstruments>
; En Garde — Cabbage examples (Iain McCurdy): ProceduralAudio/EnGarde.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; ; En Garde! (Drawing a sword: precedural audio)
; ; Iain McCurdy, 2017
; 
; ; Drawing Sword (groupbox)
; ; ------------------------
; ; Density		-	roughness of the texture of the sword
; ; Draw duration	-	time taken to draw the sword from the scabbard
; ; Freq.1 [start]/Freq.1 [end]
; ; Freq.2 [start]/Freq.2 [end]
; ;  				-	start and end frequencies for the plate modelling for the drawing of the sword sound
; ; Feedback		-	basically the inverse of the damping of the sword while it is begin drawn
; ; Draw Gain		-	amplitude gain of the sword being drawn part of the sound
; 
; ; Drawing Sword (groupbox)
; ; ------------------------
; ; Freq. Base		-	lowest partial frequency
; ; Freq. Range		-	possible extent of frequencies (frequencies are generated randomly)
; ; Resonance			-	ring time for when the sword is free of the scabbard
; ; Seed				-	defines the particular set of random values that will be generated. A seed value of zero will produce a different sword sound each time it is drawn.
; ; N.Partials		-	number of partials of the resonance of the sword
; ; Ring Offset		-	amount of random deviation from resonance value defined by 'Resonance' for each partial
; ; Ring Gain			-	amplitude gain for the ringing resonance part of the sound
; Adapted for cdp-web (GUI controls → chn_k parameters; on/off switch defaults to on). The original GUI section is not included.

; Initialize the global variables. 
;sr is set by the host
ksmps = 32
nchnls = 2
0dbfs = 1

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "PlaySound", 1, 1, 1, 0, 1   ; Draw Sword
; @group Drawing Sword
chn_k "TexturalDensity", 1, 1, 1000, 100, 10000   ; Density
chn_k "DrawDuration", 1, 2, 0.7, 0.01, 2   ; Duration
chn_k "Freq1a", 1, 1, 300, 100, 3000   ; Freq. 1 [Start]
chn_k "Freq1b", 1, 1, 811, 100, 3000   ; Freq. 1 [End]
chn_k "Freq2a", 1, 1, 717, 100, 3000   ; Freq. 2 [Start]
chn_k "Freq2b", 1, 1, 933, 100, 3000   ; Freq. 2 [End]
chn_k "Feedback", 1, 2, 0.17, 0, 0.249   ; Feedback
chn_k "DrawGain", 1, 2, 1, 0, 2   ; Draw Gain
chn_k "Seed", 1, 1, 879, 0, 1000   ; Seed
chn_k "RingFreqBase", 1, 1, 1400, 500, 6000   ; Freq. Base
chn_k "RingFreqRange", 1, 1, 5880, 500, 12000   ; Freq. Range
chn_k "Resonance", 1, 1, 800, 1, 8000   ; Resonance
chn_k "ResOffset", 1, 2, 2, 0, 4   ; Res. Offset
chn_k "NPartials", 1, 1, 20, 1, 50   ; N.Partials
chn_k "RingGain", 1, 2, 1, 0, 2   ; Ring Gain

instr		1	; read button an trigger a note event accordingly
 gkPlaySound	chnget	"PlaySound"
 if trigger:k(gkPlaySound,0.5,0)==1 then
  event	"i",2,0,-1
 endif
endin

; UDO for a single resonance partial
opcode PARTIAL,a,aaiiiip
 aInSig,aQ,iResFreqBase,iResFreqRange,iResOffset,iNPartials,iCount	xin
 aPartial			mode		aInSig, limit:i (exprand(iResFreqRange) + iResFreqBase, 20, sr/$M_PI), aQ * (2 ^ random(-iResOffset,iResOffset))
 aMix	=	0
 if iCount<=iNPartials then
 	aMix	PARTIAL	aInSig,aQ,iResFreqBase,iResFreqRange,iResOffset,iNPartials,iCount+1
 endif
 	xout	aPartial + aMix
endop


instr		2	; 'drawing a sword' sound effect
 
 ; drawing of the sword part of the sound
 iDrawDur		chnget		"DrawDuration"
 iRoughness		chnget		"TexturalDensity"
 kEnv			expseg		0.1, 0.3 * (iDrawDur/0.7), 1, iDrawDur-0.4, 1, 0.1 * (iDrawDur/0.7), 0.1,1,0.1
 aDraw			dust2		0.1*(kEnv-0.1),	 iRoughness
 aDraw			reson		aDraw, 8000,3000,1
 iFB			chnget		"Feedback"
 aFreq1			expseg		chnget:i("Freq1a"),(0.3*(iDrawDur/0.7)) + (iDrawDur-0.4),chnget:i("Freq1b"),1,chnget:i("Freq1b")
 aFreq2			expseg		chnget:i("Freq2a"),(0.3*(iDrawDur/0.7)) + (iDrawDur-0.4),chnget:i("Freq2b"),1,chnget:i("Freq2b")
 aDraw			wguide2		aDraw,aFreq1,aFreq2,10000,10000,iFB,iFB
 aDraw			wguide2		aDraw,aFreq1,aFreq2,10000,10000,iFB,iFB
 aDraw			dcblock2	aDraw
 ;				outs		aDraw * chnget:i("DrawGain"), aDraw * chnget:i("DrawGain")
 
 ; ringing
				seed		chnget:i("Seed")
 aQ				linseg		1, (0.3*(iDrawDur/0.7)) + (iDrawDur-0.4), 1, 0.05, chnget:i("Resonance")
 iResFreqBase	=			chnget:i("RingFreqBase")
 iResFreqRange	=			chnget:i("RingFreqRange") / 5
 iNPartials		=			10
 aRing	 		PARTIAL		aDraw, aQ, iResFreqBase, iResFreqRange, chnget:i("ResOffset"), chnget:i("NPartials")
 aRing			*=			chnget:i("RingGain")
				outs		aRing, aRing
				
 ; wait until resonance has died away before turning off instrument
 if rms:k(aRing)<0dbfs*0.00001 && timeinsts() > 1 then
  turnoff
 endif
endin

</CsInstruments>
<CsScore>
i 1 0 z
</CsScore>
</CsoundSynthesizer>
