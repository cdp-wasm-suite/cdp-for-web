<CsoundSynthesizer>
<CsOptions>
-d -n
</CsOptions>
<CsInstruments>
; pvs Freeze — Cabbage examples (Iain McCurdy): Effects/Spectral/pvsFreeze.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; pvsFreeze.csd
; ; Freeze either amplitude stream or frequency stream (or both) of a streaming FFT analysis
; ; Changing FFT size can modify the sound quality of the frozen sound
; 
; ; 'Auto' can be used to automatically trigger a new freeze frame (both amplitude and frequency) if the amplitude of the sound crosses a threshold
; ; 'Delay' specifies the time delay at which the sound will actually be frozen after the threshold triggering. This can be employed to capture the sustain portion of a sound (and not the attack).
; ; 'Threshold' specifies the threshold level at which triggering will occur. In a noisy environment, raise 'Threshold'
; Adapted for cdp-web (GUI controls → chn_k parameters). The original GUI section is not included.

; sr set by host
ksmps         =     64
nchnls         =     2
0dbfs        =    1    ;MAXIMUM AMPLITUDE

;Author: Iain McCurdy (2013)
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
chn_k "freezb", 1, 1, 0, 0, 1   ; Freeze Both
chn_k "lock", 1, 1, 0, 0, 1   ; Lock Phases
chn_k "freeza", 1, 1, 0, 0, 1   ; Freeze Amplitudes
chn_k "auto", 1, 1, 0, 0, 1   ; Auto
chn_k "delay", 1, 2, 0.1, 0.0001, 0.5   ; Delay
chn_k "thresh", 1, 2, 0.1, 0.001, 0.5   ; Threshold
chn_k "att_table", 1, 1, 5, 1, 8   ; 1 64 · 2 128 · 3 256 · 4 512 · 5 1024 · 6 2048 · 7 4096 · 8 8192
chn_k "mix", 1, 2, 1, 0, 1   ; Mix
chn_k "lev", 1, 2, 0.5, 0, 1   ; Level

opcode    pvsfreeze_module,a,akkkkiiiik
    ain,kfreeza,kfreezf,kmix,klev,iFFTsize,ioverlap,iwinsize,iwintype,klock    xin

    f_anal      pvsanal    ain, iFFTsize, ioverlap, iwinsize, iwintype        ;ANALYSE AUDIO INPUT SIGNAL AND OUTPUT AN FSIG
    f_freeze    pvsfreeze f_anal, kfreeza, kfreezf
    f_lock         pvslock f_freeze, klock
    aout        pvsynth f_lock
    amix        ntrpol        ain, aout, kmix                    ;CREATE DRY/WET MIX
            xout        amix*klev    
endop

instr    1
    kmix        chnget    "mix"            ; read in widgets
    klev        chnget    "lev"
    kfreeza        chnget    "freeza"
    kfreezf        chnget    "freeza"
    kfreezb        chnget    "freezb"
    klock        chnget    "lock"
    
    ; triggering of 'Freeze All' mode
    kon        =    1
    koff        =    0
    ktrigon        trigger    kfreezb,0.5,0
    ktrigoff    trigger    kfreezb,0.5,1
    if(ktrigon==1) then
     chnset        kon,"freeza"
     chnset        kon,"freezf"
    elseif(ktrigoff==1) then
     chnset        koff,"freeza"
     chnset        koff,"freezf"
    endif

    ; audio input
    ainL inch 1
    ainR inch 2

    ; auto freeze triggering
    kauto    chnget    "auto"                ; read in widgets
    kthresh    chnget    "thresh"
    kdelay    chnget    "delay"
    if kauto==1 then                ; if 'Auto' is on
     krms    rms    ainL+ainR            ; scan RMS of audio signal
     ktrig    trigger    krms,kthresh,0            ; if signal crosses threshold upwards                                                                                                                                                                                                                                                                                                                    
     ktrigdel    vdel_k    ktrig,kdelay,0.5    ; delayed version of the trigger
     if ktrig==1 then                ; if initial threshold crossing occurs...
      chnset        koff,"freeza"        ; turn freezing off
      chnset        koff,"freezf"
     endif
     if ktrigdel==1 then                ; if delayed trigger is received...
      chnset        kon,"freeza"        ; turn freezing on
      chnset        kon,"freezf"
     endif
    endif

    kofftrig    trigger    kauto,0.5,1        ; when 'Auto' is turned off generate a trigger
    if kofftrig==1 then                ; if 'Auto' is turned off...
     chnset        koff,"freeza"            ; turn freezing off
     chnset        koff,"freezf"
    endif    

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
    
    aoutL        pvsfreeze_module    ainL,kfreeza,kfreezf,kmix,klev,iFFTsize,ioverlap,iwinsize,iwintype, klock
    aoutR        pvsfreeze_module    ainR,kfreeza,kfreezf,kmix,klev,iFFTsize,ioverlap,iwinsize,iwintype, klock
                outch 1, aoutR
                outch 2, aoutR
endin

</CsInstruments>

<CsScore>
i 1 0 [60*60*24*7]
</CsScore>

</CsoundSynthesizer>
