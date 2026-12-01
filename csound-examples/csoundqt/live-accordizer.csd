<CsoundSynthesizer>
<CsOptions>
-odac
</CsOptions>
<CsInstruments>
; Live Accordizer — CsoundQt examples: Live Collection/Live_Accordizer.csd
; Author: joachim heintz. Licence: GPL-3.0 or LGPL-2.1 (CsoundQt examples), used here under LGPL-2.1-or-later.
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

/*

	LIVE ACCORDIZER
	
*/

;example for CsoundQt
;written by joachim heintz
;may 2011
;please send bug reports and suggestions
;to jh at joachimheintz.de

sr = 44100
ksmps = 32
nchnls = 2
0dbfs = 1

gifftsiz  =         1024 ;fft size
giovlap   =         gifftsiz / 4 ;overlap
giwinsiz  =         gifftsiz * 2 ;window size
giwintyp  =         1 ;von hann window

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "dbrange", 1, 2, 50, 0, 200   ; dB-Range
chn_k "showdb", 1, 1, 1, 0, 1   ; Show LED's as: 0 raw amps · 1 dB
chn_k "inchnl", 1, 1, 1, 0, 4   ; Input Channel
chn_k "centup", 1, 1, 50, 0, 200   ; Distance between adjacent tones (Cent)
chn_k "threshup", 1, 1, -20, -50, 0   ; threshup
chn_k "centlow", 1, 1, 450, 0, 1800   ; Distance between adjacent tones (Cent)
chn_k "threshlow", 1, 1, -40, -50, 0   ; threshlow
chn_k "rmstim", 1, 2, 0.001, 0.001, 1   ; Accord Structure at high Threshold
chn_k "ingaindb", 1, 2, 0.27692308, -12, 12   ; Input Gain
chn_k "outgaindb", 1, 2, -0.69677419, -12, 12   ; Output Gain

  opcode	ShowLED_a, 0, Sakkk
;shows an audiosignal in an outvalue channel, in dB or raw amplitudes
;Soutchan: string as name of the outvalue channel
;asig: audio signal to be shown
;kdispfreq: refresh frequency of the display (Hz)
;kdb: 1 = show as db, 0 = show as raw amplitudes (both in the range 0-1)
;kdbrange: if idb=1: which dB range is shown
Soutchan, asig, ktrig, kdb, kdbrange	xin
kdispval	max_k	asig, ktrig, 1
	if kdb != 0 then
kdb 		= 		dbfsamp(kdispval)
kval 		= 		(kdbrange + kdb) / kdbrange
	else
kval		=		kdispval
	endif
	if ktrig == 1 then
		chnset kval, Soutchan
	endif
  endop

  opcode ShowOver_a, 0, Sakk
;shows if asig has been larger than 1 and stays khold seconds
;Soutchan: string as name of the outvalue channel
;kdispfreq: refresh frequency of the display (Hz)
Soutchan, asig, ktrig, khold	xin
kon		init		0
ktim		times
kstart		init		0
kend		init		0
khold		=		(khold < .01 ? .01 : khold); avoiding too short hold times
kmax		max_k		asig, ktrig, 1
	if kon == 0 && kmax > 1 && ktrig == 1 then
kstart		=		ktim
kend		=		kstart + khold
		chnset kmax, Soutchan
kon		=		1
	endif
	if kon == 1 && ktim > kend && ktrig == 1 then
		chnset 0, Soutchan
kon		=		0
	endif
  endop

  opcode Y_x4p_k, k, kkkkk
;calculates y from two given points in x dimension, two in y dimension, and an x input, at i-rate
kx, kx1, kx2, ky1, ky2 xin
kmm       =         (ky2-ky1) / (kx2-kx1)
knn       =         ky1 - kmm*kx1
ky        =         kmm*kx + knn
          xout      ky
  endop


instr 1; master instrument
;;get live input 
kinchnl	chnget	"inchnl"
aLiveInPre	inch		kinchnl
kingaindb	chnget	"ingaindb"
kLiveInGain	=		ampdb(kingaindb)
aLiveInPost	=		aLiveInPre * kLiveInGain

;;show live input
gkTrigDisp	metro		10
gkshowdb	chnget	"showdb"
gkdbrange	chnget	"dbrange"
		ShowLED_a	"LiveInPre", aLiveInPre, gkTrigDisp, gkshowdb, gkdbrange
		ShowOver_a	"LiveInPreOver", aLiveInPre, gkTrigDisp, 2
		ShowLED_a	"LiveInPost", aLiveInPost, gkTrigDisp, gkshowdb, gkdbrange
		ShowOver_a	"LiveInPostOver", aLiveInPost, gkTrigDisp, 2

;;get values for transpositions
krmstim	chnget	"rmstim" ;time in seconds for making rms measurements
kthreshup	chnget	"threshup" ;db threshold for upper values
kcentup	chnget	"centup" ;cent distance between single transpositions for upper threshold
kthreshlow	chnget	"threshlow" ;db threshold for lower values
kcentlow	chnget	"centlow" ;cent distance between single transpositions for lower threshold

;;analyze rms and show it
ktrig 		metro		1
krms		rms		aLiveInPost, 1
kdb		=		dbamp(krms)
kmeanamp	max_k		aLiveInPost, ktrig, 1
		chnset kdb, "rms"

;;calculate transposition values from current rms
kcent		Y_x4p_k	kdb, kthreshlow, kthreshup, kcentlow, kcentup
if kcentup < kcentlow then ;change names if kcentlow is larger than kcentup
kcentupcp	=		kcentup
kcentup	=		kcentlow
kcentlow	=		kcentupcp
endif
kcent		=		(kcent < kcentlow ? kcentlow : (kcent > kcentup ? kcentup : kcent))

;;perform fft and create 6 transposition values
fbas		pvsanal	aLiveInPost, gifftsiz, giovlap, giwinsiz, giwintyp
ftrans1	pvscale	fbas, cent(kcent)
ftrans2	pvscale	fbas, cent(2*kcent)
ftrans3	pvscale	fbas, cent(3*kcent)
ftrans4	pvscale	fbas, cent(-kcent)
ftrans5	pvscale	fbas, cent(-2*kcent)
ftrans6	pvscale	fbas, cent(-3*kcent)

;;resynthesize and mix
atrans1	pvsynth	ftrans1
atrans2	pvsynth	ftrans2
atrans3	pvsynth	ftrans3
atrans4	pvsynth	ftrans4
atrans5	pvsynth	ftrans5
atrans6	pvsynth	ftrans6
amix		=		atrans1 + atrans2 + atrans3 + atrans4 + atrans5 + atrans6

;;output
koutgaindb	chnget	"outgaindb"
aout		=		amix* ampdb(koutgaindb)
		outch		1, aout, 2, aout

;;show output
		ShowLED_a	"out", aout, gkTrigDisp, gkshowdb, gkdbrange
		ShowOver_a	"outover", aout, gkTrigDisp, 2

endin


</CsInstruments>
<CsScore>
i 1 0 36000
e
</CsScore>
</CsoundSynthesizer>
