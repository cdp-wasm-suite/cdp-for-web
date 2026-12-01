<CsoundSynthesizer>

<CsOptions>
-dm0 -n -+rtmidi=NULL -M0
</CsOptions>

<CsInstruments>
; Dust — Cabbage examples (Iain McCurdy): Instruments/Noise/Dust.csd
; Author: Iain McCurdy. Licence: CC BY-NC-SA 4.0 — https://creativecommons.org/licenses/by-nc-sa/4.0/.
; Original notice:
; Attribution-NonCommercial-ShareAlike 4.0 International
; Attribution - You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
; NonCommercial - You may not use the material for commercial purposes.
; ShareAlike - If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.
; https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode */
; 
; ; Dust.csd
; ; Written by Iain McCurdy, 2013.
; 
; ; A simple encapsulation of the 'dust' and 'dust2' opcodes.
; ; Added features are stereo panning (spread) of the dust, a random tonal variation (lowpass filter with jumping cutoff frequency) and constant low and highpass filters.
; Adapted for cdp-web (GUI controls → chn_k parameters; on/off switch defaults to on). The original GUI section is not included.

; sr set by host
ksmps    = 64
nchnls   = 2
0dbfs    = 1    ;MAXIMUM AMPLITUDE
massign  0, 0

i_ ftgen 11,0,1024,10,1
iCnt = 0
while iCnt<ftlen(11) do
tablew 0,iCnt,11
iCnt += 1
od
; ---- parameters (were GUI controls): automatable in the node ----
chn_k "onoff", 1, 1, 1, 0, 1   ; On/Off
chn_k "opcode", 1, 1, 2, 1, 2   ; 1 dust · 2 dust2
chn_k "amp", 1, 2, 0.5, 0, 100   ; Amplitude
chn_k "freq", 1, 2, 500, 0.1, 20000   ; Freq.
chn_k "spread", 1, 2, 1, 0, 1   ; Spread
chn_k "ToneVar", 1, 2, 0, 0, 1   ; Tone Var.
chn_k "LPF", 1, 2, 20000, 20, 20000   ; Lowpass
chn_k "HPF", 1, 2, 20, 20, 20000   ; Highpass
chn_k "Scan", 1, 2, 16, 0.25, 32   ; Scan
chn_k "Refresh", 1, 2, 16, 1, 64   ; Refresh

instr    1
konoff      chnget   "onoff"        ;read in on/off switch widget value
if konoff==0 goto SKIP        ;if on/off switch is off jump to 'SKIP' label
kamp        chnget   "amp"
kopcode      chnget  "opcode"
kfreq       chnget   "freq"
kspread     chnget   "spread"
if kopcode==2 then
asig        dust2    kamp, kfreq    ;GENERATE 'dust2' IMPULSES
else
asig        dust     kamp, kfreq    ;GENERATE 'dust' IMPULSES
endif

; tone variation
kToneVar    chnget   "ToneVar"
if(kToneVar>0) then
  kcfoct    random   14-(kToneVar*10),14
 asig       tonex    asig,cpsoct(kcfoct),1
endif

kpan        random   0.5-(kspread*0.5), 0.5+(kspread*0.5)
asigL,asigR pan2     asig,kpan

kporttime   linseg   0,0.001,0.05

; Lowpass Filter
kLPF        chnget   "LPF"
if kLPF<20000 then
 kLPF       portk    kLPF,kporttime
 asigL      clfilt   asigL,kLPF,0,2
 asigR      clfilt   asigR,kLPF,0,2
endif

; Highpass Filter
kHPF        chnget   "HPF"
if kHPF>20 then
 kHPF       limit    kHPF,20,kLPF
 kHPF       portk    kHPF,kporttime
 asigL      clfilt   asigL,kHPF,1,2
 asigR      clfilt   asigR,kHPF,1,2
endif

            outs     asigL,asigR    ; SEND AUDIO SIGNAL TO OUTPUT
aPtr    phasor   chnget:k("Scan")
tablew  asigL, aPtr, 11, 1
if metro:k(chnget:k("Refresh"))==1 then
chnset "tableNumber(11)", "table1"
endif

SKIP:                             ; A label. Skip to here is on/off switch is off 
endin

</CsInstruments>

<CsScore>
i 1 0 [60*60*24*7]
</CsScore>

</CsoundSynthesizer>
