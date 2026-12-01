<CsoundSynthesizer>
<CsOptions>
-d -n
</CsOptions>
<CsInstruments>
; Compress Sidechain — Cabbage examples (Iain McCurdy): Miscellaneous/CompressSidechain.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; ; apeCsound: no changes
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

;sr is set by the host
nchnls = 2 ;main outputs
nchnls_i = 4 ;main inputs(chan 1, chan 2), sideChain(chan 3, chan4)
ksmps = 32
0dbfs = 1

;based on Iain McCurdy's Compress effect...

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "att", 1, 2, 0.01, 0, 1   ; Attack
chn_k "rel", 1, 2, 0.05, 0, 1   ; Release
chn_k "ratio", 1, 2, 300, 1, 300   ; Ratio
chn_k "look", 1, 2, 0.01, 0, 1   ; Lookahead
chn_k "gain", 1, 2, 0, -36, 36   ; Gain
chn_k "LowKnee", 1, 2, 48, 0, 120   ; min
chn_k "HighKnee", 1, 2, 60, 0, 120   ; max

instr 1
    print nchnls 
	print nchnls_i
    a1 inch 1               ;main in left
    a2 inch 2               ;main in right or sideChain input if logic is running in dual mono
    a3, a4 init 0           ;declare variables for sideChain inputs

    if nchnls_i == 3 then
        a3 inch 3           ;sideChain left
    endif
    if nchnls_i == 4 then
        a4 inch 4           ;sideChain right	
    endif

						; read in live audio
    kthresh = -1000000000				; read in widgets
    kLowKnee	chnget		"LowKnee"
    kHighKnee	chnget		"HighKnee"
    katt		chnget		"att"
    krel		chnget		"rel"
    kratio 	chnget		"ratio"
    kgain	 	chnget		"gain"
    klook 	= 0.00  						; look-ahead time (this will have to be cast as an i-time variable)
    klook		init		0.00							
    if changed(klook)==1 then								; if slider is moved...
    reinit REINIT										; ... reinit
    endif
    REINIT:

    if nchnls_i == 2 then
        aC_L 	compress a1, a2, kthresh, kLowKnee, kHighKnee, kratio, katt, krel, i(klook)	; compress both channels
        aC_R 	compress a1, a2, kthresh, kLowKnee, kHighKnee, kratio, katt, krel, i(klook)
    elseif nchnls_i == 4 then
        aC_L 	compress a1, a3, kthresh, kLowKnee, kHighKnee, kratio, katt, krel, i(klook)	; compress both channels
        aC_R 	compress a2, a3, kthresh, kLowKnee, kHighKnee, kratio, katt, krel, i(klook)
    endif
    
    aC_L	*=	ampdb(kgain)								; apply make up gain
    aC_R	*=	ampdb(kgain)

	if nchnls == 1 then
        outch 1, aC_L
	else
		outch 1, aC_L, 2, aC_R
	endif

    endin

</CsInstruments>
<CsScore>
i 1 0 [3600*24*7]									; play instr 1 for 1 week
</CsScore>
</CsoundSynthesizer>
