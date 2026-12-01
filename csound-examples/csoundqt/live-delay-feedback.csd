<CsoundSynthesizer>
<CsOptions>
-odac
</CsOptions>
<CsInstruments>
; Live Delay Feedback — CsoundQt examples: Live Collection/Live_Delay_Feedback.csd
; Author: joachim heintz. Licence: GPL-3.0 or LGPL-2.1 (CsoundQt examples), used here under LGPL-2.1-or-later.
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

/* 

LIVE DEALY AND FEEDBACK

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


; ---- parameters (were GUI controls): automatable in the node ----
chn_k "dbrange", 1, 2, 0, 0, 1   ; dB-Range
chn_k "showdb", 1, 1, 1, 0, 1   ; Show LED's as: 0 raw amps · 1 dB
chn_k "deltim", 1, 2, 0.38518519, 0, 10   ; deltim
chn_k "fbamnt", 1, 2, 0.96825397, 0, 1   ; fbamnt
chn_k "inchnl", 1, 1, 1, 0, 4   ; Input Channel
chn_k "mix", 1, 2, 1, 0, 1   ; Live Input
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


instr 1; master instrument
;;set maximum delay
imaxdel	=		10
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

;;delay and feedback amount
kdeltim	chnget	"deltim" ;delay time in seconds
kfbamnt	chnget	"fbamnt" ;feedback amount 0-1
adeltim	=		kdeltim
adel		init		0
adelin		=		aLiveInPost + adel * kfbamnt
adel		vdelay3	adelin, adeltim*1000, imaxdel*1000

;;mix and output
kmix		chnget	"mix"
koutgaindb	chnget	"outgaindb"
kgain		=		ampdb(koutgaindb)
amix		=		adel * kmix + aLiveInPost * (1-kmix)
aout		=		amix * kgain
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
