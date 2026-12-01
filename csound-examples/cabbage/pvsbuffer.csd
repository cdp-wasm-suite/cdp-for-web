<CsoundSynthesizer>
<CsOptions>
-d -n
</CsOptions>
<CsInstruments>
; pvs Buffer — Cabbage examples (Iain McCurdy): Effects/Spectral/pvsBuffer.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; pvsBuffer.csd
; ; Writes audio into a circular FFT buffer.
; ; Read speed can be modified as can the frequencies.
; ; Take Care! Feedback values above 1 are intended to be used only when transposition is not unison.
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

; sr is set by host
ksmps         =     32
nchnls         =     2
0dbfs        =    1    ;MAXIMUM AMPLITUDE

;Author: Iain McCurdy (2012)
;http://iainmccurdy.org/csound.html

/* FFT attribute tables */
giFFTattributes1    ftgen    0, 0, 4, -2,   64,  32,   64, 1
giFFTattributes2    ftgen    0, 0, 4, -2,  128,  64,  128, 1
giFFTattributes3    ftgen    0, 0, 4, -2,  256, 128,  256, 1
giFFTattributes4    ftgen    0, 0, 4, -2,  512, 128,  512, 1
giFFTattributes5    ftgen    0, 0, 4, -2, 1024, 256, 1024, 1
giFFTattributes6    ftgen    0, 0, 4, -2, 2048, 512, 2048, 1
giFFTattributes7    ftgen    0, 0, 4, -2, 4096,1024, 4096, 1
giFFTattributes8    ftgen    0, 0, 4, -2, 8192,2048, 8192, 1

; ---- parameters (were GUI controls): automatable in the node ----
chn_k "speed", 1, 2, 1, 0, 4   ; Speed
chn_k "buflen", 1, 2, 5, 0.1, 20   ; Buf. Size
chn_k "semis", 1, 1, 0, -24, 24   ; Semitones
chn_k "cents", 1, 1, 0, -100, 100   ; Cents
chn_k "FB", 1, 2, 0, 0, 1.5   ; Feedback
chn_k "att_table", 1, 1, 5, 1, 8   ; 1 64 · 2 128 · 3 256 · 4 512 · 5 1024 · 6 2048 · 7 4096 · 8 8192
chn_k "mix", 1, 2, 1, 0, 1   ; Mix
chn_k "lev", 1, 2, 0.5, 0, 1   ; Level

opcode    pvsbuffer_module,akk,akkkkkkiiii
    ain,kspeed,kbuflen,kscale,kfeedback,kmix,klev,iFFTsize,ioverlap,iwinsize,iwintype    xin
    kPhOffset    =    0
    ktrig        changed        kbuflen
    ibuflen    init    1
    kspeed    init    1
    kscale    init    1
    if ktrig==1 then
     reinit    UPDATE
    endif
    UPDATE:
    ibuflen        =    i(kbuflen)
    iphasor        ftgen        0, 0, 65536, 7, 0, 65536, 1            ;WAVE SHAPE FOR A MOVING PHASE POINTER
    aread         osciliktp     kspeed/ibuflen, iphasor, kPhOffset        ;CREATE MOVING POINTER TO READ FROM BUFFER
    kread        downsamp    aread
    kread        =        kread * ibuflen
    aFB        init        0
    f_anal         pvsanal        ain+aFB, iFFTsize, ioverlap, iwinsize, iwintype    ;ANALYSE THE AUDIO SIGNAL THAT WAS CREATED IN INSTRUMENT 1. OUTPUT AN F-SIGNAL.
    ibuffer,ktime      pvsbuffer       f_anal, ibuflen                    ;BUFFER FSIG    
    rireturn
    khandle        init         ibuffer                        ;INITIALISE HANDLE TO BUFFER
    f_buf          pvsbufread      kread , khandle            ;READ BUFFER
    f_scale        pvscale     f_buf, kscale                    ;RESCALE FREQUENCIES
    aresyn         pvsynth      f_scale                                   ;RESYNTHESIZE THE f-SIGNAL AS AN AUDIO SIGNAL    
    aFB        dcblock2    aresyn * kfeedback                ;CREATE FEEDBACK SIGNAL FOR NEXT PASS AND BLOCK DC OFFSET ACCUMULATION
    amix        ntrpol        ain, aresyn, kmix                ;CREATE DRY/WET MIX
            xout        amix*klev,ktime/ibuflen,kread/ibuflen
endop

instr    1
    ainL inch 1
    ainR inch 2
    ;ainL,ainR    diskin    "SynthPad.wav",1,0,1    ;USE FOR TESTING
    kspeed        chnget    "speed"
    kbuflen        chnget    "buflen"
    ksemis        chnget    "semis"
    kcents        chnget    "cents"
    ksemis        init    0
    kcents        init    0
    kscale        =    semitone(ksemis)*cent(kcents)
    kscale        init    1
    kbuflen        init    1
    kspeed        init    1
    kmix        chnget    "mix"
    kfeedback    chnget    "FB"
    klev        chnget    "lev"
    kmix        init    1
    kfeedback    init    0
    klev        init    0.5

    /* SET FFT ATTRIBUTES */
    katt_table    chnget    "att_table"    ; FFT atribute table
    katt_table    init    5
    ktrig        changed    katt_table
    if ktrig==1 then
     reinit update
    endif
    update:
    iFFTsize    table    0, giFFTattributes1 + i(katt_table) - 1
    ioverlap    table    1, giFFTattributes1 + i(katt_table) - 1
    iwinsize    table    2, giFFTattributes1 + i(katt_table) - 1
    iwintype    table    3, giFFTattributes1 + i(katt_table) - 1
    /*-------------------*/
    
    aoutL,kwrite,kread        pvsbuffer_module    ainL,kspeed,kbuflen,kscale,kfeedback,kmix,klev,iFFTsize,ioverlap,iwinsize,iwintype
    aoutR,k1,k1            pvsbuffer_module    ainR,kspeed,kbuflen,kscale,kfeedback,kmix,klev,iFFTsize,ioverlap,iwinsize,iwintype
            outch 1, aoutL
            outch 2, aoutR

    ktrig    metro    kr/(ksmps*2)
    if ktrig==1 then
     Smsg    sprintfk    "size(%d,3)",kwrite*490
     chnset    Smsg,"RecIndic" 
     Smsg    sprintfk    "size(%d,3)",kread*490
     chnset    Smsg,"PlayIndic" 
    endif
endin

</CsInstruments>
<CsScore>
i 1 0.1 [60*60*24*7]
</CsScore>
</CsoundSynthesizer>
