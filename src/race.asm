; ============================================================
;  COCO RACER  -  milestone 1: road, horizon, mountains, car, steering
;  Target: CoCo 1/2, 32K, PMODE 3 (128x192x4), CSS=1 palette
;  Colours: 0=white(buff) 1=cyan 2=magenta 3=orange
; ============================================================
        setdp   $20

; engine-sound tick (see TickNoise): one DAC sample, D is clobbered
TICK    macro
        ldd     <sph
        addd    <sfq
        std     <sph
        lsra
        anda    #$7C
        tst     <rmask
        beq     *+5
        jsr     TickNoise
        sta     $FF20
        ifdef   TICKCNT
        inc     <tkc+1
        bne     *+4
        inc     <tkc
        endc
        endm


PAGEA   equ     $5000
PAGEB   equ     $6800

; ---- direct page variables ($2000-$20FF) ----
bufDraw equ     $2000   ; word  back buffer address
bufShow equ     $2002   ; word
line    equ     $2004   ; word  track line index (0..TRKN-1)
frac    equ     $2006   ; byte  fraction of line (line+1,line+2 = lo8:frac)
speed   equ     $2007   ; word  8.8 lines/frame
heading equ     $2009   ; word  8.8 px, wraps at 256px
roadDir equ     $200B   ; word
playerX equ     $200D   ; word  8.8 px (hi byte = px from road centre)
keys    equ     $200F   ; byte  b0 L, b1 R, b2 accel, b3 brake
alpha   equ     $2010   ; word
kvp     equ     $2012   ; word  vanishing point x
xacc    equ     $2014   ; word
dx      equ     $2016   ; word
cx      equ     $2018   ; word
hw16    equ     $201A   ; word
xl      equ     $201C   ; word
xr      equ     $201E   ; word
rw16    equ     $2020   ; word
sx0     equ     $2022   ; byte
sx1     equ     $2023   ; byte
spat    equ     $2024   ; byte
m0      equ     $2025
m1      equ     $2026
nm      equ     $2027
b0      equ     $2028
b1      equ     $2029
tmp     equ     $202A
band    equ     $202B
apx     equ     $202C   ; abs(playerX hi)
pxneg   equ     $202D
pGrass  equ     $202E
pRumb   equ     $202F
cnt     equ     $2030
savS    equ     $2031   ; word
rowcnt  equ     $2033
laps    equ     $2034
oldline equ     $2035   ; word
pRoad   equ     $2037
ob      equ     $2038
cw16    equ     $2039   ; word
steerf  equ     $203B   ; car frame 0/1/2
frames  equ     $203C   ; word frame counter
dashf   equ     $203E
srcrow  equ     $2042   ; word
curc    equ     $2044   ; word  curve value reused by undrawn rows
cxb     equ     $2058
dith    equ     $205E
ovr     equ     $205A   ; word frames that overran FRAMEVS (test info)
mpA     equ     $205C   ; mountain pan last drawn into page A / page B
mpB     equ     $205D
trkn    equ     $2060   ; word  lines in the chosen track
rowst   equ     $2062   ; word
cnt3    equ     $2064
ctl     equ     $2065   ; 0 keyboard, 1 joystick
lapsel  equ     $2066   ; index into LAPV
trksel  equ     $2067   ; 0..2
msel    equ     $2068   ; menu row
prevk   equ     $2069
lapstot equ     $206A
jt      equ     $206B
jm      equ     $206C
dirv    equ     $206D
gfxon   equ     $206E
tmin    equ     $206F
tsc     equ     $2070
tfrm    equ     $2071
ttot    equ     $2072   ; word  race time in vsyncs
rating  equ     $2074
TRKRAM  equ     $0600   ; chosen track's curve bytes (up to 1024)
MOUNT   equ     $0A00   ; 4 pre-shifted mountain strips, 1280 bytes each
hd0     equ     $2048
hd1     equ     $2049
hd2     equ     $204A
sph     equ     $204C   ; word  engine phase
sfq     equ     $204E   ; word  engine phase step (pitch)
ni      equ     $2050   ; byte  noise index
rmask   equ     $2051   ; byte  gravel noise mask (0 = on road)
gear    equ     $2052
tmpn    equ     $2053
tkc     equ     $2054   ; word  tick counter (test builds)
vsc     equ     $2056   ; vsyncs counted since the last page flip
fin     equ     $2046   ; byte  row lies on the start/finish line
done    equ     $2078   ; byte  last lap finished: coasting to a stop
NCARS   equ     4
NOBS    equ     6
NOBJ    equ     NCARS+NOBS
tcar    equ     $1E00   ; NOBJ x 8: +0 pos(w) +2 frac +3 spd(w) +5 lat(px, signed) +6 kind: 0,1 car  2 rock  3 oil
tdst    equ     $1E60   ; NOBJ words: distance ahead in lines (0 = not visible)
skid    equ     $20C0   ; byte  tyres have let go
tmpg    equ     $20C1
tload   equ     $20C2   ; word  cornering load
turnv   equ     $20C4   ; word  heading change per frame of steering
GRIP    equ     2600     ; cornering load the tyres can hold
hcur    equ     $20C6   ; curve under the car
hla     equ     $20C7   ; curve ahead
hb      equ     $20C8   ; word
hf      equ     $20CA   ; word
hd      equ     $20CC   ; look-ahead distance
mdr     equ     $20CD   ; menu needs redrawing
sq      equ     $20CE   ; word  scenery: line / 10
sj      equ     $20D0
sd0     equ     $20D1
sm      equ     $20D2
tlat    equ     $20D3   ; object being projected: lateral position
tkind   equ     $20D4   ;   and kind (0,1 car 2 rock 3 oil 4 post 5 sign)
jturn   equ     $20D6   ; word  joystick turn rate
prevj   equ     $20D8   ; stick directions held on the last menu frame
jarm    equ     $20D9   ; menu: frames the stick has been centred (ignored until ARMT)
jcand   equ     $20DA   ; menu: latest stick direction
jheld   equ     $20DB   ; menu: and how long it has stayed the same
tbase   equ     $20BC   ; word  sprite table of the object being drawn
tslip   equ     $20BE   ; oil slick: frames of no steering
tsdir   equ     $20BF   ; slide direction (signed px per frame)
thit    equ     $20A8   ; crash cooldown (frames)
tk      equ     $20A9
tn      equ     $20AA
tbi     equ     $20AB
ti      equ     $20AC
tbw     equ     $20AD
trows   equ     $20AE
tbyte   equ     $20AF
tbest   equ     $20B0   ; word
trec    equ     $20B2   ; word
tdsc    equ     $20B4   ; word
tcxw    equ     $20B6   ; word
tcw2    equ     $20B8   ; word
tcr     equ     $20BA   ; crash effect timer (sound + burst sprite)
tside   equ     $20BB   ; 0 = burst on the left of the car, 1 = right
vcnt    equ     $2040   ; word vsync counter (NOVS test builds)

TURN    equ     560     ; heading change per frame while steering (8.8 px)
ARMT    equ     30      ; menu: stick must rest centred this many frames before it counts
HOLDT   equ     4       ; menu: and hold a new direction this many frames
JDEAD   equ     4       ; joystick steering: ignored this close to centre (0..63, centre 32)
JFULL   equ     24      ; this far past the dead zone gives the full turn rate
ACC     equ     9
TOPSPD  equ     800     ; shows as 160 on the speedometer
STRAIGHT equ    TURN*2  ; how fast it straightens with no steering key held
FRAMEVS equ     6       ; every frame lasts exactly this many 60Hz vsyncs
BRK     equ     40

        org     $2100
start   orcc    #$50
        lds     #$1FFF
        lda     #$20
        tfr     a,dp
        clr     <ctl
        lda     #1
        sta     <lapsel
        clr     <trksel
        ifdef   TTRK
        lda     #TTRK
        sta     <trksel
        endc
        ldx     #reset          ; take over the RESET button: BASIC's reset code jumps
        stx     >$0072          ; to the address in $72 when $71 holds $55 and the
        lda     #$55            ; target starts with a NOP
        sta     >$0071
; ---- entered here again on every RESET (menu choices are kept) ----
reset   nop
        orcc    #$50
        lds     #$1FFF
        lda     #$20
        tfr     a,dp
        ifndef  NOFAST
        sta     $FFD7           ; SAM R0=1: address-dependent fast mode (try-out)
        endc
        jsr     InitSound
        jsr     InitMount
        ifndef  TEST
        ifndef  AUTOSTART
        jsr     ColorCheck
        endc
        endc
restart orcc    #$50
        lds     #$1FFF
        ifndef  TEST
        ifndef  AUTOSTART
        jsr     Menu
        endc
        endc
        jsr     StartRace

mainlp  clr     <vsc
        ldx     <frames
        leax    1,x
        stx     <frames
        lda     $FF02           ; clear vsync flag
        jsr     ReadKeys
        tst     <ctl
        beq     nojoy
        jsr     ReadJoy
nojoy   lda     <keys           ; BREAK returns to the menu
        bita    #$20
        lbne    goMenu
        tst     <done           ; race over: hands off, the car coasts
        beq     nodn
        clr     <keys
        tst     <tslip
        beq     nosl
        lda     <keys
        anda    #$FC
        sta     <keys
nosl
nodn    jsr     Update
        jsr     UpdateTraffic
        tst     <done
        bne     coast
        lda     <laps           ; last lap completed -> start coasting
        cmpa    <lapstot
        bne     nofin
        inc     <done
        bra     nofin
coast   ldd     <speed          ; lose speed/8 + 2 per frame
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        addd    #2
        std     <cw16
        ldd     <speed
        subd    <cw16
        bmi     stopd
        std     <speed
        cmpd    #12
        bhs     nofin
stopd   ldd     #0
        std     <speed
        lda     #$80            ; silence, then let the stopped car sit for 2 seconds
        sta     $FF20
        ldb     #120
stw     pshs    b
        jsr     Wait1VS
        puls    b
        decb
        bne     stw
        jsr     Finish
        jmp     restart
nofin   jsr     UpdateSound
        jsr     DrawMount
        jsr     DrawRoad
        ifndef  NOTRAF
        jsr     DrawScenery
        jsr     DrawTraffic
        endc
        jsr     DrawCar
        jsr     DrawCrash
        jsr     DrawHint
        jsr     DrawHud
        ifndef  NOVS
        jsr     WaitVS
        endc
        tst     <gfxon          ; first frame: switch from the menu to graphics
        bne     fl1
        jsr     SetGfxMode
        inc     <gfxon
fl1     ldx     <bufDraw        ; show what we just drew
        jsr     SetPage
        ldx     <bufDraw        ; swap buffers
        ldy     <bufShow
        stx     <bufShow
        sty     <bufDraw
        lda     <laps           ; race clock runs from the first crossing of the line
        cmpa    #$FF
        beq     nt9
        tst     <done
        bne     nt9
        ldb     <vsc
        clra
        addd    <ttot
        std     <ttot
        ldb     <vsc
        addb    <tfrm
nt1     cmpb    #60
        blo     nt2
        subb    #60
        inc     <tsc
        lda     <tsc
        cmpa    #60
        blo     nt1
        clr     <tsc
        inc     <tmin
        bra     nt1
nt2     stb     <tfrm
nt9
        lbra    mainlp

; ------------------------------------------------------------
; menus and the finish screen: mute the whole sound path and keep the 1-bit line low
SoundOff
        lda     #$80
        sta     $FF20
        lda     $FF23
        anda    #$F7
        sta     $FF23
        lda     $FF22
        anda    #$FD
        sta     $FF22
        rts

SoundOn lda     $FF23
        ora     #$08
        sta     $FF23
        rts

InitSound
        lda     $FF23           ; select the data direction register of PIA1 B
        anda    #$FB
        sta     $FF23
        lda     $FF22
        ora     #$02            ; PB1 (1-bit audio) = output
        sta     $FF22
        lda     $FF23
        ora     #$0C            ; back to the data register + enable the DAC sound path
        sta     $FF23
        lda     $FF22
        anda    #$FD            ; hold the 1-bit audio line low
        sta     $FF22
        lda     $FF01           ; mux select 00 = DAC
        anda    #$F7
        sta     $FF01
        lda     $FF03
        anda    #$F7
        sta     $FF03
        rts

SetGfxMode
        lda     $FF22
        anda    #$05            ; PB1 (1-bit audio) stays low
        ora     #$F8            ; A/G=1, GM=111 (PMODE 4, 256x192x1), CSS=1 -> artifact colours
        sta     $FF22
        sta     $FFC0           ; SAM V0=0
        sta     $FFC3           ; V1=1
        sta     $FFC5           ; V2=1
        rts

SetText lda     $FF22
        anda    #$05            ; alphanumeric mode
        sta     $FF22
        sta     $FFC0           ; SAM V=000
        sta     $FFC2
        sta     $FFC4
        ldx     #$0400
        jsr     SetPage
        rts

goMenu  lda     #$80            ; silence
        sta     $FF20
        jmp     restart

; X = page address (multiple of 512)
SetPage tfr     x,d
        tfr     a,b
        lsrb                    ; B = addr>>9
        ldx     #$FFC6
        lda     #7
sp1     lsrb
        bcs     sp2
        sta     ,x
        bra     sp3
sp2     sta     1,x
sp3     leax    2,x
        deca
        bne     sp1
        rts

WaitVS  lda     $FF03           ; count vsyncs that already passed while we were drawing
        bpl     wv0
        lda     $FF02
        inc     <vsc
wv0     lda     <vsc
        cmpa    #FRAMEVS-1
        blo     WaitVS
        lda     $FF02           ; the flip must sit right on a FRESH vsync edge: a flag that was
wv1     lda     $FF03           ; set earlier (e.g. while drawing the car) is stale and the beam
        bpl     wv1             ; may already be halfway down the screen
        lda     $FF02
        inc     <vsc
        lda     <vsc
        cmpa    #FRAMEVS
        bls     wv2
        ldx     <ovr
        leax    1,x
        stx     <ovr
wv2     rts

; ------------------------------------------------------------
InitGame
        ldd     #0
        std     <ovr
        clr     <done
        clr     <skid
        std     <frames
        std     <tkc
        std     <vcnt
        lda     #$FF
        sta     <mpA
        sta     <mpB
        ldx     #PAGEB
        stx     <bufDraw
        ldx     #PAGEA
        stx     <bufShow
        ldd     #0
        std     <line
        std     <speed
        std     <heading
        std     <roadDir
        std     <playerX
        std     <oldline
        clr     <frac
        lda     #$FF            ; first crossing of the line makes this 0
        sta     <laps
        clr     <tmin
        clr     <tsc
        clr     <tfrm
        ldd     #0
        std     <ttot
        ldd     <trkn           ; start just behind the line
        subd    #8
        std     <line
        std     <oldline
        lda     #3
        sta     <steerf
        ifdef   TEST
        ldd     #TLINE
        std     <line
        std     <oldline
        ldd     #THEAD
        std     <heading
        ldd     #TPX
        std     <playerX
        ldd     #TSPEED
        std     <speed
        endc
        rts

; ------------------------------------------------------------
; keyboard -> <keys  (b0 L, b1 R, b2 accel, b3 brake)
ReadKeys
        clr     <keys
        lda     #$FE            ; col0: ENTER = start
        sta     $FF02
        lda     $FF00
        bita    #$40
        bne     rk00
        lda     <keys
        ora     #$10
        sta     <keys
rk00    lda     #$7F            ; col7: SPACE = start
        sta     $FF02
        lda     $FF00
        bita    #8
        bne     rk01
        lda     <keys
        ora     #$10
        sta     <keys
rk01
        lda     #$FD            ; col1: I
        sta     $FF02
        lda     $FF00
        bita    #2
        bne     rk1
        lda     <keys
        ora     #4
        sta     <keys
rk1     lda     #$FB            ; col2: J / BREAK
        sta     $FF02
        lda     $FF00
        tfr     a,b
        bita    #2
        bne     rk1a
        lda     <keys
        ora     #1
        sta     <keys
rk1a    bitb    #$40
        bne     rk2
        lda     <keys
        ora     #$20
        sta     <keys
rk2     lda     #$F7            ; col3: K / UP
        sta     $FF02
        lda     $FF00
        tfr     a,b
        bita    #2
        bne     rk3
        lda     <keys
        ora     #8
        sta     <keys
rk3     bitb    #8
        bne     rk4
        lda     <keys
        ora     #4
        sta     <keys
rk4     lda     #$EF            ; col4: L / DOWN
        sta     $FF02
        lda     $FF00
        tfr     a,b
        bita    #2
        bne     rk5
        lda     <keys
        ora     #2
        sta     <keys
rk5     bitb    #8
        bne     rk6
        lda     <keys
        ora     #8
        sta     <keys
rk6     lda     #$DF            ; col5: LEFT
        sta     $FF02
        lda     $FF00
        bita    #8
        bne     rk7
        lda     <keys
        ora     #1
        sta     <keys
rk7     lda     #$BF            ; col6: RIGHT
        sta     $FF02
        lda     $FF00
        bita    #8
        bne     rk8
        lda     <keys
        ora     #2
        sta     <keys
rk8     lda     #$FF
        sta     $FF02
        rts

; ------------------------------------------------------------
; right joystick -> move bits in <keys.  Comparator (bit 7 of $FF00) is
; assumed high when the stick voltage is above the DAC level.
ReadJoy lda     <keys
        anda    #$F0
        sta     <keys
        lda     $FF01           ; X axis: select 00
        anda    #$F7
        sta     $FF01
        lda     $FF03
        anda    #$F7
        sta     $FF03
        jsr     JoyAxis
        ldb     <keys
        suba    #32             ; distance from centre; left or right
        bmi     rjl
        cmpa    #JDEAD
        bls     rj2
        orb     #2
        bra     rjm
rjl     nega
        cmpa    #JDEAD
        bls     rj2
        orb     #1
rjm     stb     <keys
        suba    #JDEAD          ; turn rate grows from the edge of the dead zone
        cmpa    #JFULL
        bhs     rjf
        ldb     #TURN/JFULL
        mul
        bra     rjs
rjf     ldd     #TURN
rjs     std     <jturn
rj2
        lda     $FF01           ; Y axis: CA2 = 1
        ora     #8
        sta     $FF01
        jsr     JoyAxis
        ldb     <keys
        cmpa    #22
        bhs     rj3
        orb     #4              ; stick up = accelerate
rj3     cmpa    #42
        bls     rj4
        orb     #8              ; stick down = brake
rj4     lda     $FF00           ; right fire button (active low) = accelerate
        bita    #1
        bne     rj5
        orb     #4
rj5     stb     <keys
        lda     $FF01
        anda    #$F7            ; back to the DAC for sound
        sta     $FF01
        rts

; successive approximation with the 6-bit DAC -> A = 0..63
JoyAxis clr     <jt
        lda     #$20
ja1     sta     <jm
        ora     <jt
        asla
        asla
        sta     $FF20
        ldb     #8
ja2     decb
        bne     ja2
        ldb     $FF00
        bpl     ja3
        lda     <jm
        ora     <jt
        sta     <jt
ja3     lda     <jm
        lsra
        bne     ja1
        lda     <jt
        rts

; ------------------------------------------------------------
; signed A * unsigned B -> D (signed)
SMul    tsta
        bpl     sm1
        nega
        mul
        coma
        comb
        addd    #1
        rts
sm1     mul
        rts

Update
        ; ---- steering (only while rolling) ----
        ; ---- grip: load = |curve| * speed/32 (+ steering), hysteresis on the limit ----
        ldd     <speed
        cmpd    #24
        lblo    gr0
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        lda     <keys
        anda    #3
        beq     gr0             ; hands off the wheel: grip comes back at once
        tfr     b,a             ; speed/32
        mul                     ; (speed/32)^2
        lsra
        rorb
        lsra
        rorb
        stb     <tmpg           ; /4  (0..156)
        ldx     <line
        ldb     TRKRAM,x
        bpl     gr1
        negb
gr1     addb    #20             ; load = (|curve| + 20) * speed^2: gentler bends slide too
        lda     <tmpg
        mul
        std     <tload
gr2     ldd     <tload
        tst     <skid
        bne     gr3
        cmpd    #GRIP
        bra     gr4
gr3     cmpd    #GRIP-450
gr4     bls     gr0
        lda     #1
        sta     <skid
        bra     gr5
gr0     clr     <skid
gr5     ldd     #TURN           ; keyboard: always the full rate
        tst     <ctl
        beq     gr5a
        ldd     <jturn          ; joystick: by how far the stick is pushed
gr5a    tst     <skid           ; a skidding car steers at half rate
        beq     gr6
        lsra
        rorb
gr6     std     <turnv
        ldx     <heading
        ldd     <speed
        cmpd    #24
        blo     up2
        lda     <keys
        bita    #1
        beq     up1
        tfr     x,d
        subd    <turnv
        tfr     d,x
up1     lda     <keys
        bita    #2
        beq     up2
        tfr     x,d
        addd    <turnv
        tfr     d,x
up2     stx     <heading
        ; ---- speed ----
        ldx     <speed
        lda     <keys
        bita    #4
        beq     up5
        leax    ACC,x
up5     bita    #8
        beq     up6
        leax    -BRK,x
up6     tfr     x,d
        aslb
        rola                    ; A = speed>>7
        tfr     a,b
        clra
        addd    #1
        std     <cw16           ; drag
        tfr     x,d
        subd    <cw16
        bpl     up7
        ldd     #0
up7     cmpd    #TOPSPD
        bls     up7a
        ldd     #TOPSPD
up7a    std     <speed
        tst     <skid           ; sliding scrubs off speed
        beq     up7b
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        addd    #1
        std     <cw16
        ldd     <speed
        subd    <cw16
        std     <speed
up7b
        lda     <playerX        ; |playerX| and sign
        sta     <pxneg
        bpl     up8
        nega
up8     sta     <apx
        clr     <rmask
        cmpa    #HWB
        blo     up9             ; on road
        ldd     <speed          ; off road, but only noisy while rolling
        cmpd    #24
        blo     up9
        lda     #$3C            ; gravel noise
        sta     <rmask
        ldd     <speed          ; off-road: lose speed/16 per frame
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        std     <cw16
        ldd     <speed
        subd    <cw16
        std     <speed
up9     tst     <skid           ; tyre squeal
        beq     up9a
        lda     <rmask
        ora     #$2C
        sta     <rmask
up9a    ; ---- alpha = heading - roadDir ----
        ldd     <heading
        subd    <roadDir
        std     <alpha
        lda     <keys           ; hands off the wheel: the car straightens out
        anda    #3
        bne     st9
        lda     <tslip          ; but not while sliding on oil
        bne     st9
        ldd     <speed          ; or standing still
        cmpd    #24
        blo     st9
        ldx     <line
        ldb     TRKRAM,x
        beq     st1
        eorb    <alpha          ; in a bend, leave a car that is running wide: steer it back
        bmi     st9
st1     ldd     <alpha
        beq     st9
        bmi     st2
        subd    #STRAIGHT
        bpl     st3
        ldd     #0
        bra     st3
st2     addd    #STRAIGHT
        bmi     st3
        ldd     #0
st3     std     <alpha
        addd    <roadDir
        std     <heading
st9     lda     <alpha          ; limit how far the car can face off the road
        cmpa    #44
        ble     ac1
        ldd     #44*256
        bra     ac3
ac1     cmpa    #-44
        bge     ac4
        ldd     #-44*256
ac3     std     <alpha
        addd    <roadDir
        std     <heading
ac4     ; ---- car sprite frame from slip angle: 0..6, 3 = straight ----
        lda     <alpha
        sta     <tmp
        bpl     k1
        nega
k1      ldb     #0
        cmpa    #2
        blo     k2
        incb
        cmpa    #7
        blo     k2
        incb
        cmpa    #18
        blo     k2
        incb
k2      tst     <tmp
        bpl     k3
        negb
k3      tstb                    ; show a turn at once when a steering key is held
        bne     k5
        ldx     <speed
        cmpx    #24
        blo     k5
        lda     <keys
        bita    #1
        beq     k4
        ldb     #-1
        bra     k5
k4      bita    #2
        beq     k5
        ldb     #1
k5      addb    #3
        tst     <skid           ; skidding: the car shakes between two frames
        beq     k6
        lda     <frames+1
        bita    #1
        beq     k5a
        incb
        bra     k5b
k5a     decb
k5b     tstb
        bge     k5c
        clrb
k5c     cmpb    #6
        ble     k6
        ldb     #6
k6      stb     <steerf
        ldd     <speed          ; no sideways motion unless rolling
        cmpd    #24
        lblo    lt4
        ; ---- lateral motion: playerX += alpha_hi * (speed>>2) >> 1 ----
        ldd     <speed
        lsra
        rorb
        lsra
        rorb
        stb     <tmp            ; B = speed>>2
        lda     <alpha
        cmpa    #60
        ble     lt1
        lda     #60
lt1     cmpa    #-60
        bge     lt2
        lda     #-60
lt2     ldb     <tmp
        jsr     SMul
        addd    <playerX
        std     <playerX
        ; ---- centrifugal: playerX -= curve * (speed>>2) >> 2 ----
        ldx     <line
        lda     TRKRAM,x
        ldb     <tmp
        jsr     SMul
        asra
        rorb
        tst     <skid           ; skidding: the car is flung outwards twice as hard
        bne     cf1
        asra
        rorb
cf1     std     <cw16
        ldd     <playerX
        subd    <cw16
        std     <playerX
        lda     <playerX        ; clamp to +-100px
        cmpa    #HWB+14
        ble     lt3
        ldd     #(HWB+14)*256
        std     <playerX
lt3     lda     <playerX
        cmpa    #-(HWB+14)
        bge     lt4
        ldd     #-(HWB+14)*256
        std     <playerX
lt4     ; ---- advance position ----
        ldd     <line
        std     <oldline
        ldd     <speed
        addb    <frac
        stb     <frac
        adca    #0              ; A = whole lines this frame
        tfr     a,b
        clra
        addd    <line
        std     <line
ad1     ldx     <oldline
        cmpx    <line
        beq     ad9
        leax    1,x
        cmpx    <trkn
        blo     ad2
        ldx     #0              ; passed the start/finish line
        ldd     <heading        ; keep heading relative to the road
        subd    <roadDir
        std     <heading
        clr     <roadDir
        clr     <roadDir+1
        inc     <laps
        ldd     <line
        subd    <trkn
        std     <line
ad2     stx     <oldline
        ldb     TRKRAM,x
        sex
        aslb
        rola
        aslb
        rola
        aslb
        rola
        aslb
        rola
        aslb
        rola
        std     <cw16
        addd    <roadDir
        std     <roadDir
        ldd     <speed          ; the car follows the whole bend when slow; as speed rises
        lsra                    ; (speed^2) it runs wide, up to half the bend at top speed,
        rorb                    ; and the rest has to come from the steering
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        tfr     b,a
        mul                     ; (speed/32)^2 = 0..625
        std     <tload
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        std     <tcw2
        ldd     <tload
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        addd    <tcw2           ; ~ t * 3/16 = 0..117
        stb     <tmpg
        ldd     <cw16           ; road's turn this line / 8
        asra
        rorb
        asra
        rorb
        asra
        rorb
        tfr     b,a
        ldb     <tmpg
        jsr     SMul
        asra
        rorb
        asra
        rorb
        asra
        rorb
        asra
        rorb
        asra
        rorb
        std     <tcw2           ; part of the bend the car does not follow
        ldd     <cw16
        subd    <tcw2
        addd    <heading
        std     <heading
        lbra    ad1
ad9     rts

; ------------------------------------------------------------
StartRace
        jsr     SoundOn
        jsr     LoadTrack
        jsr     InitGame
        jsr     InitTraffic
        ldx     #LAPV
        ldb     <lapsel
        lda     b,x
        sta     <lapstot
        ifdef   TLAPS
        lda     #TLAPS
        sta     <lapstot
        lda     #TLAPD
        sta     <laps
        endc
        jsr     DrawSky         ; sky is static: paint it once on both pages
        ldx     <bufDraw
        ldy     <bufShow
        stx     <bufShow
        sty     <bufDraw
        jsr     DrawSky
        ldx     <bufDraw
        ldy     <bufShow
        stx     <bufShow
        sty     <bufDraw
        clr     <gfxon
        rts

LoadTrack
        lda     <trksel
        ldb     #4
        mul
        ldx     #TRKTAB
        abx
        ldy     ,x              ; Y = curve data
        ldd     2,x
        std     <trkn
        ldu     #TRKRAM
ltc     ldb     ,y+             ; run length (0 = end)
        beq     lte
        lda     ,y+             ; curve
ltc2    sta     ,u+
        decb
        bne     ltc2
        bra     ltc
lte     rts

; build the 4 pre-shifted mountain strips (1 colour pixel per step) from MBASE
InitMount
        ldx     #MBASE
        ldu     #MOUNT
        lda     #20             ; 20 rows of 32 bytes, each stored twice side by side
        sta     <ob
im0     ldy     #16
im1     ldd     ,x++
        std     32,u
        std     ,u++
        leay    -1,y
        bne     im1
        leau    32,u
        dec     <ob
        bne     im0
        ldx     #MOUNT
        ldu     #MOUNT+1280
        lda     #3
        sta     <cnt
im2     lda     #20
        sta     <ob
im3     stx     <rowst
        lda     #63
        sta     <cnt3
im4     lda     ,x
        ldb     1,x
        aslb
        rola
        aslb
        rola
        sta     ,u+
        leax    1,x
        dec     <cnt3
        bne     im4
        lda     ,x              ; last byte wraps round to the first
        ldx     <rowst
        ldb     ,x
        aslb
        rola
        aslb
        rola
        sta     ,u+
        leax    64,x
        dec     <ob
        bne     im3
        dec     <cnt
        bne     im2
        rts

; ------------------------------------------------------------
; keys + joystick fire -> start bit
ReadStart
        jsr     ReadKeys
        lda     $FF00
        anda    #3
        cmpa    #3
        beq     rs1
        lda     <keys
        ora     #$10
        sta     <keys
rs1     rts

; Finish screen: time and rating, then wait for a key
Finish  jsr     SoundOff
        ldx     #$0400
        ldd     #$6060
fi1     std     ,x++
        cmpx    #$0600
        bne     fi1
        jsr     DrawTitle
        ldx     #SFIN
        ldu     #$0400+9*32+9
        jsr     Print
        ldx     #STIME
        ldu     #$0400+11*32+10
        jsr     Print
        ldu     #$0400+11*32+15
        lda     <tmin
        adda    #$70
        sta     ,u+
        lda     #$7A            ; ':'
        sta     ,u+
        lda     <tsc
        clrb
fi2     cmpa    #10
        blo     fi3
        suba    #10
        incb
        bra     fi2
fi3     pshs    a
        tfr     b,a
        adda    #$70
        sta     ,u+
        puls    a
        adda    #$70
        sta     ,u+
        lda     #$6E            ; '.'
        sta     ,u+
        lda     <tfrm
        clrb
fi4     cmpa    #6
        blo     fi5
        suba    #6
        incb
        bra     fi4
fi5     tfr     b,a
        adda    #$70
        sta     ,u+
        ldx     #SRAT
        ldu     #$0400+13*32+9
        jsr     Print
        lda     <trksel         ; thresholds for this track and lap count
        ldb     #3
        mul
        addb    <lapsel
        lda     #6
        mul
        ldx     #RATING
        abx
        clr     <rating
        ldd     <ttot
        cmpd    ,x
        bls     fi6
        inc     <rating
        cmpd    2,x
        bls     fi6
        inc     <rating
        cmpd    4,x
        bls     fi6
        inc     <rating
fi6     lda     <rating
        ldb     #12
        mul
        ldx     #RNAMES
        abx
        ldu     #$0400+13*32+16
        jsr     Print
        ldx     #SPRESS
        ldu     #$0400+15*32+6
        jsr     Print
        jsr     SetText
        lda     #120            ; two seconds before keys count
        sta     <cnt
fi7     jsr     Wait1VS
        dec     <cnt
        bne     fi7
fi8     jsr     Wait1VS         ; wait for release, then a fresh press
        jsr     ReadStart
        lda     <keys
        bita    #$10
        bne     fi8
fi9     jsr     Wait1VS
        jsr     ReadStart
        lda     <keys
        bita    #$10
        beq     fi9
        rts

SFIN    fcc     "RACE FINISHED"
        fcb     0
STIME   fcc     "TIME"
        fcb     0
SRAT    fcc     "RATING"
        fcb     0
SPRESS  fcc     "PRESS ENTER OR FIRE"
        fcb     0
RNAMES  fcc     " GOLD"
        fcb     0,0,0,0,0,0,0
        fcc     "SILVER"
        fcb     0,0,0,0,0,0
        fcc     "BRONZE"
        fcb     0,0,0,0,0,0
        fcc     "YOU LOST"
        fcb     0

; ------------------------------------------------------------
; The artifact colours can come up swapped, and RESET can change that. Show a screen
; that should be blue and wait for ENTER; RESET comes back here through <reset>.
ColorCheck
        jsr     SoundOff
        ldx     #PAGEA
        ldd     #P_BLU*257
cc1     std     ,x++
        cmpx    #PAGEA+6144
        bne     cc1
        ldx     #CMSG0
        ldu     #PAGEA+84*32+6  ; centred: one byte per letter
        bsr     CalText
        ldx     #CMSG1
        ldu     #PAGEA+100*32+5
        bsr     CalText
        ldx     #PAGEA
        jsr     SetPage
        jsr     SetGfxMode
cc2     jsr     Wait1VS         ; wait for release, then a fresh press
        bsr     EnterDown
        beq     cc2
cc3     jsr     Wait1VS
        bsr     EnterDown
        bne     cc3
        rts

; Z set while ENTER is held
EnterDown
        lda     #$FE
        sta     $FF02
        lda     $FF00
        bita    #$40
        rts

; X = glyph numbers ending in $FF, U = screen address
CalText lda     ,x+
        bmi     ct9
        pshs    x
        jsr     DrawDigit       ; leaves U 5 rows down
        leau    -159,u          ; back up, one byte right
        puls    x
        bra     CalText
ct9     rts

; ------------------------------------------------------------
; Menu (text screen)
Wait1VS lda     $FF02
w1v     lda     $FF03
        bpl     w1v
        lda     $FF02
        rts

; X = zero-terminated ASCII, U = screen address
Print   lda     ,x+
        beq     pr9
        cmpa    #$40
        bhs     pr1
        adda    #$40
pr1     sta     ,u+
        bra     Print
pr9     rts

Menu    jsr     SoundOff
        jsr     DrawTitle       ; the banner is drawn once, only the lower half is redrawn
        ldx     #$0500
        ldd     #$6060
mcl     std     ,x++
        cmpx    #$0600
        bne     mcl
        jsr     SetText
        clr     <msel
        lda     #$FF
        sta     <prevk          ; ignore keys already held
        clr     <prevj
        clr     <jarm           ; the stick has to prove itself again
        clr     <jcand
        clr     <jheld
        clr     <mdr
        jsr     DrawMenu
        lda     #30             ; half a second before the menu takes input,
        sta     <cnt
mn0     jsr     Wait1VS
        dec     <cnt
        bne     mn0
mn1     jsr     Wait1VS         ; then ENTER/SPACE/FIRE must be let go
        jsr     ReadStart
        lda     <keys
        bita    #$10
        bne     mn1
mloop   tst     <mdr            ; redraw only when something changed (no tearing)
        beq     mw
        clr     <mdr
        jsr     DrawMenu
mw        jsr     Wait1VS
        jsr     ReadKeys
        lda     <keys           ; ENTER or SPACE starts a keyboard race
        bita    #$10
        beq     mk0
        clr     <ctl
        rts
mk0     lda     $FF00           ; a joystick button starts a joystick race
        anda    #3
        cmpa    #3
        beq     mk1
        lda     #1
        sta     <ctl
        rts
mk1     ldb     <prevk
        comb
        andb    <keys           ; B = keys newly pressed
        lda     <keys
        sta     <prevk
        pshs    b
        jsr     MenuStick       ; A = direction the stick is held
        ldb     <prevj
        sta     <prevj
        comb
        pshs    b
        anda    ,s+             ; A = newly pushed
        ora     ,s+
        tfr     a,b
        tfr     b,a
        anda    #$0F
        beq     mk1b
        lda     #1
        sta     <mdr
mk1b    bitb    #$0C            ; up or down: swap between laps and track
        beq     mk3
        lda     <msel
        eora    #1
        sta     <msel
mk3     bitb    #1              ; left
        beq     mk4
        clr     <dirv
        pshs    b
        jsr     MenuChg
        puls    b
mk4     bitb    #2              ; right
        lbeq    mloop
        lda     #1
        sta     <dirv
        jsr     MenuChg
        lbra    mloop
; right stick as menu directions -> A (same bits as <keys); needs a firm push.
; The CoCo cannot tell whether a stick is plugged in and an empty port reads
; anything, so: nothing counts until it has rested centred, then only steady values.
MenuStick
        lda     $FF01           ; X axis
        anda    #$F7
        sta     $FF01
        lda     $FF03
        anda    #$F7
        sta     $FF03
        jsr     JoyAxis
        clrb
        cmpa    #16
        bhs     ms1
        ldb     #1
ms1     cmpa    #48
        bls     ms2
        ldb     #2
ms2     pshs    b
        lda     $FF01           ; Y axis
        ora     #8
        sta     $FF01
        jsr     JoyAxis
        puls    b
        cmpa    #16
        bhs     ms3
        ldb     #4
ms3     cmpa    #48
        bls     ms4
        ldb     #8
ms4     lda     $FF01
        anda    #$F7
        sta     $FF01
        tfr     b,a
        ldb     <jarm
        cmpb    #ARMT
        bhs     mf1
        inc     <jarm
        tsta                    ; still centred?
        beq     mf0
        clr     <jarm
mf0     clra
        rts
mf1     cmpa    <jcand
        beq     mf2
        sta     <jcand
        clr     <jheld
mf2     ldb     <jheld
        cmpb    #HOLDT-1
        bhs     mf3
        inc     <jheld
        lda     <prevj          ; not steady yet: no change
mf3     rts

MenuChg lda     <msel
        bne     mc2
        lda     <lapsel
        bsr     Cyc3
        sta     <lapsel
        rts
mc2     lda     <trksel
        bsr     Cyc3
        sta     <trksel
        rts
Cyc3    tst     <dirv
        beq     cy1
        inca
        cmpa    #3
        blo     cy9
        clra
        rts
cy1     tsta
        bne     cy2
        lda     #3
cy2     deca
cy9     rts

; 8-row banner from assets/title.bin on the top of the text screen
DrawTitle
        ldx     #TITLE
        ldy     #$0400
        clrb
dtt1    lda     ,x+
        sta     ,y+
        decb
        bne     dtt1
        rts

DrawMenu
        ldx     #$0500
        ldd     #$6060
dmc     std     ,x++
        cmpx    #$0600
        bne     dmc
        ldx     #SLAPS
        ldu     #$0400+8*32+10
        jsr     Print
        ldx     #LAPCH
        ldb     <lapsel
        lda     b,x
        adda    #$40
        sta     $0400+8*32+17
        ldx     #STRK
        ldu     #$0400+9*32+9
        jsr     Print
        lda     <trksel
        ldb     #9
        mul
        ldx     #TNAMES
        abx
        ldu     #$0400+9*32+17
        jsr     Print
        lda     <msel
        ldb     #32
        mul
        addd    #$0400+8*32+6
        tfr     d,x
        lda     #$7E            ; '>'
        sta     ,x
        ldx     #SH1
        ldu     #$0400+11*32+0
        jsr     Print
        ldx     #SH2
        ldu     #$0400+12*32+0
        jsr     Print
        ldx     #SH3
        ldu     #$0400+13*32+2
        jsr     Print
        ldx     #SH4
        ldu     #$0400+15*32+4
        jsr     Print
        ldx     #$0400+15*32+4  ; last line in inverse characters
        ldb     #22
dmi     lda     ,x
        anda    #$3F
        sta     ,x+
        decb
        bne     dmi
        rts

STITLE  fcc     "COCO RACER"
        fcb     0
SLAPS   fcc     "LAPS"
        fcb     0
STRK    fcc     "TRACK"
        fcb     0
SH1     fcc     "KEYBOARD: ARROWS OR IJKL"
        fcb     0
SH2     fcc     "JOYSTICK: STEER, ACCEL & BRAKE"
        fcb     0
SH3     fcc     "BUTTON: ACCEL"
        fcb     0
SH4     fcc     "ENTER OR FIRE TO BEGIN"
        fcb     0
LAPCH   fcc     "135"
LAPV    fcb     1,3,5
TNAMES  fcc     "SPEEDWAY"
        fcb     0
        fcc     "HAIRPINS"
        fcb     0
        fcc     "SWEEPERS"
        fcb     0

; ------------------------------------------------------------
DrawSky sts     <savS
        lda     #76
        sta     <cnt
        lds     <bufDraw
        leas    2432,s
        ldd     #P_BLU*257
        ldx     #P_BLU*257
        ldy     #P_BLU*257
        ldu     #P_BLU*257
ds1     pshs    d,x,y,u
        pshs    d,x,y,u
        pshs    d,x,y,u
        pshs    d,x,y,u
        dec     <cnt
        bne     ds1
        lds     <savS
; ---- clouds: static, painted with the sky ----
        ldy     #CLOUDTB
        lda     #NCLOUD
        sta     <cnt
skc1     ldu     <bufDraw
        ldd     ,y++            ; screen offset
        leau    d,u
        ldd     ,y++            ; A = bytes wide, B = rows
        std     <cw16
        ldx     ,y++
skc2     lda     <cw16
        pshs    u
skc3     ldb     ,x+
        stb     ,u+
        deca
        bne     skc3
        puls    u
        leau    32,u
        dec     <cw16+1
        bne     skc2
        dec     <cnt
        bne     skc1
        rts

DrawMount
        lda     <heading
        anda    #127
        ldx     #mpA            ; each page remembers which pan it already shows
        ldb     <bufDraw
        cmpb    #PAGEA/256
        beq     dm0
        leax    1,x
dm0     cmpa    ,x
        ifdef   NOMCACHE
        bra     dm00
        endc
        bne     dm00
        lda     #20             ; unchanged: keep the sound ticking evenly instead
        sta     <cnt
dmt     TICK
        dec     <cnt
        bne     dmt
        rts
dm00    sta     ,x
        tfr     a,b
        andb    #3
        lsra
        lsra
        sta     <ob
        lda     #5
        mul                     ; D = s*5
        tfr     b,a
        clrb
        addd    #MOUNT
        tfr     d,x
        ldb     <ob
        abx
        ldu     <bufDraw
        leau    2432,u
        lda     #20
        sta     <cnt
dm1     TICK
        ldd     ,x++
        std     ,u++
        ldd     ,x++
        std     ,u++
        ldd     ,x++
        std     ,u++
        ldd     ,x++
        std     ,u++
        ldd     ,x++
        std     ,u++
        ldd     ,x++
        std     ,u++
        ldd     ,x++
        std     ,u++
        ldd     ,x++
        std     ,u++
        ldd     ,x++
        std     ,u++
        ldd     ,x++
        std     ,u++
        ldd     ,x++
        std     ,u++
        ldd     ,x++
        std     ,u++
        ldd     ,x++
        std     ,u++
        ldd     ,x++
        std     ,u++
        ldd     ,x++
        std     ,u++
        ldd     ,x++
        std     ,u++
        leax    32,x
        dec     <cnt
        bne     dm1
        rts

; ------------------------------------------------------------
; ------------------------------------------------------------
; Traffic cars
TSPD    fdb     380,440,500,560
TLAT    fcb     -30,30,0,-30

InitTraffic
        clr     <thit
        clr     <tcr
        clr     <tslip
        ldd     <trkn
        lsra
        rorb
        lsra
        rorb
        std     <tcxw           ; spacing = track length / 4
        ldx     #tcar
        clr     <tn
        ldd     #70
it1     std     ,x
        clr     2,x
        pshs    d
        ldb     <tn
        aslb
        ldy     #TSPD
        ldy     b,y
        sty     3,x
        ldb     <tn
        ldy     #TLAT
        lda     b,y
        sta     5,x
        andb    #1
        stb     6,x
        puls    d
        addd    <tcxw
        leax    8,x
        inc     <tn
        pshs    d
        lda     <tn
        cmpa    #NCARS
        puls    d
        blo     it1
        ldd     <trkn           ; obstacles: spread about trkn/6 apart
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        std     <tcw2
        ldd     <trkn
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        addd    <tcw2
        std     <tcw2
        ldd     <trkn
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        addd    <tcw2
        std     <tcxw
        clr     <tn
        ldd     #30
io1     std     ,x
        clr     2,x
        clr     3,x
        clr     4,x
        pshs    d
        ldb     <tn
        ldy     #TOBL
        lda     b,y
        sta     5,x
        ldy     #TOBT
        lda     b,y
        sta     6,x
        puls    d
        addd    <tcxw
        leax    8,x
        inc     <tn
        pshs    d
        lda     <tn
        cmpa    #NOBS
        puls    d
        blo     io1
        rts

TOBL    fcb     -34,12,34,-10,-28,20
TOBT    fcb     2,3,2,2,3,2

UpdateTraffic
        tst     <thit
        beq     ut0
        dec     <thit
ut0     ldx     #tcar
        clr     <tn
ut1     ldd     3,x             ; advance
        addb    2,x
        stb     2,x
        adca    #0
        tfr     a,b
        clra
        addd    ,x
        cmpd    <trkn
        blo     ut2
        subd    <trkn
ut2     std     ,x
        subd    <line           ; distance ahead of the player
        bpl     ut3
        addd    <trkn
ut3     pshs    d
        ldb     <tn
        aslb
        ldy     #tdst
        leay    b,y
        puls    d
        std     ,y
        tst     <thit           ; crash?
        bne     ut5
        cmpd    #1              ; only when the car overlaps ours on screen (rows 1-2 ahead)
        blo     ut5
        cmpd    #2
        bhi     ut5
        lda     5,x
        suba    <playerX
        bpl     ut4a
        nega
ut4a    ldb     6,x
        cmpb    #2
        bhs     ut4o
        cmpa    #24
        bhs     ut5
        bra     ut4h
ut4o    tst     <speed          ; static obstacles only matter when we are rolling
        bne     ut4p
        ldb     <speed+1
        cmpb    #24
        blo     ut5
ut4p    ldb     6,x
        cmpb    #2
        beq     ut4r
        cmpa    #18             ; oil slick: no steering for a moment, slide sideways
        bhs     ut5
        tst     <tslip
        bne     ut5
        lda     #12
        sta     <tslip
        lda     #2
        ldb     <playerX
        cmpb    5,x
        bge     ut4s
        nega
ut4s    sta     <tsdir
        bra     ut5
ut4r    cmpa    #14             ; rock
        bhs     ut5
ut4h        ldd     <speed          ; hit: lose a quarter of the speed and get shoved sideways
        lsra
        rorb
        lsra
        rorb
        std     <cw16
        ldd     <speed
        subd    <cw16
        std     <speed
        lda     <playerX
        cmpa    5,x
        blt     ut4b
        adda    #6
        clr     <tside
        bra     ut4c
ut4b    suba    #6
        ldb     #1
        stb     <tside
ut4c    sta     <playerX
        lda     #6
        sta     <thit
        jsr     Crash
ut5     leax    8,x
        inc     <tn
        lda     <tn
        cmpa    #NOBJ
        lblo    ut1
        tst     <tslip          ; sliding on oil
        beq     ut8
        dec     <tslip
        lda     <playerX
        adda    <tsdir
        sta     <playerX
        lda     #$5C            ; loud skid noise
        sta     <rmask
ut8     lda     <tcr            ; crash effect: noise burst for the first frames
        beq     ut9
        dec     <tcr
        cmpa    #2
        bls     ut9
        lda     #$7C
        sta     <rmask
ut9     rts

; start the crash sound + burst sprite (also for track obstacles later)
Crash   lda     #7
        sta     <tcr
        rts

; burst sprite over the front of the player's car
DrawCrash
        ifdef   CRASHTEST
        lda     #7
        sta     <tcr
        endc
        lda     <tcr
        beq     dcx
        anda    #1
        ldb     #96
        mul
        addd    #CRASH
        tfr     d,y
        ldu     <bufDraw
        leau    4800,u          ; row 150
        ldb     <tside
        aslb
        addb    #13
        leau    b,u
        lda     #12
        sta     <tk
dcr     ldb     #4
dcb     lda     ,u
        anda    ,y+
        ora     ,y+
        sta     ,u+
        decb
        bne     dcb
        leau    28,u
        dec     <tk
        bne     dcr
dcx     rts

; draw visible cars, farthest first, after the road and before the player's car
DrawTraffic
        clr     <tn
dt0     ldd     #0
        std     <tbest
        ldx     #tdst
        clr     <tk
dt1     ldd     ,x
        cmpd    #2
        blo     dt2
        cmpd    #128
        bhi     dt2
        cmpd    <tbest
        bls     dt2
        std     <tbest
        lda     <tk
        sta     <tbi
dt2     leax    2,x
        inc     <tk
        lda     <tk
        cmpa    #NOBJ
        blo     dt1
        ldd     <tbest
        lbeq    dtend
        ldb     <tbi            ; this car is done after this pass
        aslb
        ldx     #tdst
        abx
        clr     ,x
        clr     1,x
        lda     <tbi            ; project and draw it
        ldb     #8
        mul
        addd    #tcar
        tfr     d,u
        lda     5,u
        sta     <tlat
        lda     6,u
        sta     <tkind
        jsr     ProjDraw
dtnx    inc     <tn
        lda     <tn
        cmpa    #NOBJ
        lblo    dt0
dtend   rts

; Roadside scenery: a post every 20 lines on alternating sides, now and then a sign.
DrawScenery
        ldd     <line
        ldx     #0
dsc1    cmpd    #10
        blo     dsc2
        subd    #10
        leax    1,x
        bra     dsc1
dsc2    stx     <sq             ; q = line / 10, B = line mod 10
        negb
        addb    #10
        stb     <sd0            ; distance of the next 10-line mark
        lda     #5
        sta     <sj
dsj     lda     <sj
        ldb     #10
        mul
        addb    <sd0            ; d = d0 + 10 j
        cmpb    #3
        blo     dsn
        clra
        std     <tbest
        ldd     <sq
        addb    <sj
        adca    #0
        addd    #1
        stb     <sm             ; mark number
        lda     #4              ; post
        ldb     <sm
        andb    #7
        beq     dsg
        cmpb    #5
        bne     dsp
dsg     lda     #5              ; sign
dsp     sta     <tkind
        lda     #82             ; signs stand further out: they are wider
        ldb     <tkind
        cmpb    #5
        bne     dsq
        lda     #96
dsq     ldb     <sm
        bitb    #1
        bne     dsr
        nega
dsr     sta     <tlat
        jsr     ProjDraw
dsn     dec     <sj
        bpl     dsj
        rts

; Draw one object: tbest = distance in lines, tlat = lateral px, tkind = kind
ProjDraw
        ldx     #DTAB
        ldd     <tbest
        leax    d,x
        ldb     ,x              ; B = road record index (0 = nearest)
        stb     <ti
        lda     #12
        mul
        addd    #ROADREC
        tfr     d,x
        stx     <trec
        lda     <tkind          ; which sprite set (compare right before each branch: LDY sets flags too)
        ldy     #TLVL
        cmpa    #2
        blo     tb1
        ldy     #TLVR
        cmpa    #2
        beq     tb1
        ldy     #TLVO
        cmpa    #3
        beq     tb1
        ldy     #TLVP
        cmpa    #4
        beq     tb1
        ldy     #TLVS
tb1     sty     <tbase
        ldb     ,x              ; road half width picks the sprite size
        clra
        cmpb    #36
        bhs     dl
        inca
        cmpb    #26
        bhs     dl
        inca
        cmpb    #17
        bhs     dl
        inca
        cmpb    #9
        bhs     dl
        inca
        cmpb    #3
        lblo    pdx
dl      ldb     #6
        mul
        addd    <tbase
        std     <tdsc
        tfr     d,y
        lda     ,y
        sta     <tbw
        lda     1,y
        sta     <trows
wb1     lda     5,x             ; centre x comes from the nearest drawn road row below
        bita    #1
        bne     wb2
        leax    -12,x
        bra     wb1
wb2     ldd     10,x
        std     <tcxw
        ldx     <trec
        lda     <tlat
        ldb     1,x             ; hw/HWB as 0..255
        jsr     SMul
        tfr     a,b
        sex
        addd    <tcxw
        std     <tcxw
        ldb     <tbw
        aslb
        clra
        std     <tcw2
        ldd     <tcxw
        subd    <tcw2
        asra
        rorb
        asra
        rorb
        tsta
        lbne    pdx
        stb     <tbyte
        lda     #32
        suba    <tbw
        cmpa    <tbyte
        lblo    pdx
        lda     #192
        suba    <ti
        suba    <trows
        ldb     #32
        mul
        addd    <bufDraw
        tfr     d,x
        ldb     <tbyte
        leax    b,x
        ldy     <tdsc
        lda     <tkind
        beq     dv0
        ldu     4,y
        bra     dv1
dv0     ldu     2,y
dv1     lda     <trows
        sta     <tk
dtr     ldb     <tbw
dtb     lda     ,x
        anda    ,u+
        ora     ,u+
        sta     ,x+
        decb
        bne     dtb
        ldb     #32
        subb    <tbw
        leax    b,x
        dec     <tk
        bne     dtr
pdx     rts

DrawCar ldb     <steerf
        lda     #240
        mul
        addd    #CAR
        tfr     d,x
        ldu     <bufDraw
        leau    5069,u          ; row 158, byte 13
        ldb     #20
dc1     lda     ,u
        anda    ,x+
        ora     ,x+
        sta     ,u+
        lda     ,u
        anda    ,x+
        ora     ,x+
        sta     ,u+
        lda     ,u
        anda    ,x+
        ora     ,x+
        sta     ,u+
        lda     ,u
        anda    ,x+
        ora     ,x+
        sta     ,u+
        lda     ,u
        anda    ,x+
        ora     ,x+
        sta     ,u+
        lda     ,u
        anda    ,x+
        ora     ,x+
        sta     ,u+
        leau    26,u
        decb
        bne     dc1
        rts

; ------------------------------------------------------------
; Engine sound: called from inside the drawing loops (D must be free).
; Saw wave from the 6-bit DAC; gravel noise added when off road.
; adds gravel noise to A (preserves X)
TickNoise
        ldb     <ni
        incb
        stb     <ni
        pshs    x
        ldx     #$8800          ; BASIC ROM bytes make a handy noise table
        abx
        ldb     ,x
        andb    <rmask
        puls    x
        stb     <tmpn
        adda    <tmpn
        rts

; pitch from speed: 5 gears of 161 speed units each
UpdateSound
        clr     <gear
        ldd     <speed
us1     cmpd    #161
        blo     us2
        subd    #161
        inc     <gear
        bra     us1
us2     tfr     d,x             ; X = r
        aslb
        rola
        aslb
        rola
        aslb
        rola                    ; D = 8r
        leax    d,x             ; X = 9r
        ldb     <gear
        lda     #170
        mul
        aslb
        rola                    ; gear*340
        leax    d,x
        leax    515,x
        stx     <sfq
        rts

; ------------------------------------------------------------
; speedometer: kph = speed*51/256 (~speed/5), top speed ~180
; Which bend to warn about:  1) a different bend within ~1.6 s ahead (also while still in
; the previous one), else 2) the bend we are in, but only up to its middle.  B = curve or 0.
HintVal ldx     <line
        ldb     TRKRAM,x
        stb     <hcur
        ldd     <speed
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        lsra
        rorb
        cmpb    #8
        bhs     hv0
        ldb     #8
hv0     stb     <hd
        clra
        addd    <line
        cmpd    <trkn
        blo     hv1
        subd    <trkn
hv1     tfr     d,x
        ldb     TRKRAM,x
        stb     <hla
        beq     hv2
        cmpb    <hcur
        bne     hv9
        lda     <hcur           ; same value ahead: another bend only if ours ends in between
        beq     hv2
        ldd     <line
        std     <hf
        lda     <hd
        sta     <tk
hs1     ldd     <hf
        addd    #1
        cmpd    <trkn
        blo     hs2
        ldd     #0
hs2     std     <hf
        tfr     d,x
        lda     TRKRAM,x
        cmpa    <hcur
        bne     hs3
        dec     <tk
        bne     hs1
        bra     hv2
hs3     ldb     <hla            ; our bend ends inside the window and another follows
        rts
hv2     lda     <hcur
        beq     hvn
        ldd     <line           ; walk outwards: which end of this bend is nearer?
        std     <hb
        std     <hf
hv3     ldd     <hb
        subd    #1
        bpl     hv4
        addd    <trkn
hv4     std     <hb
        tfr     d,x
        lda     TRKRAM,x
        cmpa    <hcur
        bne     hvs             ; start found first: first half, keep warning
        ldd     <hf
        addd    #1
        cmpd    <trkn
        blo     hv5
        ldd     #0
hv5     std     <hf
        tfr     d,x
        lda     TRKRAM,x
        cmpa    <hcur
        bne     hvn             ; end found first: second half, no warning
        bra     hv3
hvs     ldb     <hcur
hv9     rts
hvn     clrb
        rts

; Curve warning: chevrons in the sky pointing the way of the bend HINTD lines ahead
DrawHint
        ldu     <bufDraw        ; wipe the area first
        leau    14*32+13,u
        ldb     #8
        lda     #P_BLU
dhw     sta     ,u
        sta     1,u
        sta     2,u
        sta     3,u
        sta     4,u
        sta     5,u
        leau    32,u
        decb
        bne     dhw
        jsr     HintVal         ; B = bend to warn about (0 = none)
        tstb
        lbeq    dhx
dh1
        clr     <tmpg          ; 0 = right bend
        tstb
        bpl     dh2
        negb
        inc     <tmpg
dh2     lda     #1              ; number of chevrons
        cmpb    #6
        blo     dhx
        cmpb    #12
        blo     dh3
        inca
        cmpb    #17
        blo     dh3
        inca
dh3     sta     <tbi            ; N
        ldb     <tmpg          ; sprite: (red*2 + left) * 16
        cmpa    #3
        blo     dh4
        orb     #2
dh4     aslb
        aslb
        aslb
        aslb
        clra
        addd    #CHEV
        std     <tdsc
        ldu     <bufDraw
        leau    14*32,u
        ldb     #16
        subb    <tbi
        leau    b,u
        lda     <tbi
        sta     <tk
dh5     ldy     <tdsc
        pshs    u
        ldb     #8
dh6     lda     ,y+
        sta     ,u
        lda     ,y+
        sta     1,u
        leau    32,u
        decb
        bne     dh6
        puls    u
        leau    2,u
        dec     <tk
        bne     dh5
dhx     rts

DrawHud ldb     <speed
        lda     #51
        mul
        std     <cw16
        ldb     <speed+1
        lda     #51
        mul                     ; A = (lo*51)>>8
        adda    <cw16+1         ; A = kph
        clrb
hh1     cmpa    #100
        blo     hh2
        suba    #100
        incb
        bra     hh1
hh2     stb     <hd2
        clrb
hh3     cmpa    #10
        blo     hh4
        suba    #10
        incb
        bra     hh3
hh4     stb     <hd1
        sta     <hd0
        ldu     <bufDraw
        leau    194,u           ; row 6, byte 2
        lda     <hd2
        bne     hh5
        lda     #10             ; blank leading zeros
        ldb     <hd1
        bne     hh5
        bra     hh5
hh5     bsr     DrawDigit
        leau    -159,u
        lda     <hd2
        bne     hh6
        lda     <hd1
        bne     hh6
        lda     #10
        bra     hh7
hh6     lda     <hd1
hh7     bsr     DrawDigit
        leau    -159,u
        lda     <hd0
        bsr     DrawDigit
        ldu     <bufDraw        ; lap  n/N
        leau    192+11,u
        lda     <laps
        inca
        bne     hl1
        lda     #1
hl1     cmpa    <lapstot
        bls     hl2
        lda     <lapstot
hl2     bsr     DrawDigit
        leau    -159,u
        lda     #12
        bsr     DrawDigit
        leau    -159,u
        lda     <lapstot
        bsr     DrawDigit
        ldu     <bufDraw        ; clock  M:SS
        leau    192+24,u
        lda     <tmin
        cmpa    #9
        bls     hl3
        lda     #9
hl3     bsr     DrawDigit
        leau    -159,u
        lda     #11
        bsr     DrawDigit
        leau    -159,u
        lda     <tsc
        clrb
hl4     cmpa    #10
        blo     hl5
        suba    #10
        incb
        bra     hl4
hl5     pshs    a
        tfr     b,a
        bsr     DrawDigit
        leau    -159,u
        puls    a
        bsr     DrawDigit
        rts

; A = glyph 0..10 (10 = blank), U = top byte address; leaves U 160 bytes further on
DrawDigit
        ldb     #5
        mul
        addd    #FONT
        tfr     d,x
        ldb     #5
dd1     lda     ,x+
        sta     ,u
        leau    32,u
        decb
        bne     dd1
        rts

; ------------------------------------------------------------
; Clamp D (signed) to 0..128 -> B
Clamp   tsta
        bmi     cl0
        bne     cl128
        cmpb    #128
        bls     clr
cl128   ldb     #128
        rts
cl0     clrb
clr     rts

; Merge: A=mask, X=addr, pattern <spat. Preserves X, trashes A,B.
Merge   sta     <tmp
        coma
        anda    ,x
        ldb     <spat
        andb    <tmp
        stb     <tmp
        ora     <tmp
        sta     ,x
        rts

; Span: fill pixels [sx0,sx1) of the row at U with <spat
Span
        ifdef   NOSPAN
        rts
        endc
        lda     <sx0
        cmpa    <sx1
        bhs     spret
        ldx     #LMASK
        ldb     <sx0
        andb    #3
        lda     b,x
        sta     <m0
        ldx     #RMASK
        ldb     <sx1
        andb    #3
        lda     b,x
        sta     <m1
        ldb     <sx0
        lsrb
        lsrb
        stb     <b0
        ldb     <sx1
        lsrb
        lsrb
        stb     <b1
        ldb     <b0
        leax    b,u
        cmpb    <b1
        bne     spm
        lda     <m0
        anda    <m1
        jmp     Merge
spm     lda     <m0
        jsr     Merge
        leax    1,x
        ldb     <b1
        subb    <b0
        decb
        beq     spr
        stb     <cnt
        lda     <spat
        tfr     a,b
        lsr     <cnt
        bcc     spf1
        sta     ,x+
spf1    tst     <cnt
        beq     spr
spf2    std     ,x++
        dec     <cnt
        bne     spf2
spr     lda     <m1
        beq     spret
        jmp     Merge
spret   rts

SpanX   pshs    x
        jsr     Span
        puls    x
        rts

LMASK   fcb     $FF,$3F,$0F,$03
RMASK   fcb     $00,$C0,$F0,$FC

; ------------------------------------------------------------
DrawRoad
        ifdef   NOROAD
        rts
        endc
        lda     <alpha          ; vanishing point = 64 - alpha_hi (clamped)
        cmpa    #60
        ble     dr1
        lda     #60
dr1     cmpa    #-60
        bge     dr2
        lda     #-60
dr2     sta     <tmp
        ldb     #64
        subb    <tmp
        clra
        std     <kvp
        lda     <playerX
        sta     <pxneg
        bpl     dr3
        nega
dr3     sta     <apx
        ldu     <bufDraw
        leau    6112,u          ; row 191
        ldx     #ROADREC
        ldd     #0
        std     <xacc
        std     <dx
        lda     #96
        sta     <rowcnt
        clr     <dith           ; same dither phase on every frame (no shimmer)

drrow
        ifdef   NOVS
        lda     $FF03
        bpl     dvs
        lda     $FF02
        ldy     <vcnt
        leay    1,y
        sty     <vcnt
dvs     endc
        ifndef  NOVS
        lda     $FF03           ; count vsyncs that pass while we draw
        bpl     *+7
        lda     $FF02
        inc     <vsc
        endc
        TICK
        ; ---- curve (looked up on drawn rows, reused on the others) ----
        lda     5,x
        bita    #1
        beq     dr4a
        ldb     2,x
        clra
        addd    <line
        cmpd    <trkn
        blo     dr4
        subd    <trkn
dr4     tfr     d,y
        clr     <fin            ; start/finish line = track lines 0 and 1
        cmpy    #2
        bhs     dr4c
        inc     <fin
dr4c    ldb     TRKRAM,y
        sex
        std     <curc
        bra     dr4b
dr4a    ldd     <curc
dr4b    addd    <dx
        std     <dx
        asra
        rorb
        asra
        rorb
        asra
        rorb
        addd    <xacc
        std     <xacc
        lda     5,x             ; undrawn rows repeat the last drawn row
        bita    #1
        bne     drev
        ldy     <srcrow
        ldd     0,y
        std     0,u
        ldd     2,y
        std     2,u
        ldd     4,y
        std     4,u
        ldd     6,y
        std     6,u
        ldd     8,y
        std     8,u
        ldd     10,y
        std     10,u
        ldd     12,y
        std     12,u
        ldd     14,y
        std     14,u
        ldd     16,y
        std     16,u
        ldd     18,y
        std     18,u
        ldd     20,y
        std     20,u
        ldd     22,y
        std     22,u
        ldd     24,y
        std     24,u
        ldd     26,y
        std     26,u
        ldd     28,y
        std     28,u
        ldd     30,y
        std     30,u
        lbra    dr9
drev    stu     <srcrow
        ldb     <xacc
        sex
        addd    <kvp
        std     <cx
        ; ---- player lateral shift ----
        lda     <apx
        ldb     1,x
        mul
        sta     <tmp
        tst     <pxneg
        bmi     dr5
        ldd     <cx
        subb    <tmp
        sbca    #0
        bra     dr6
dr5     ldd     <cx
        addb    <tmp
        adca    #0
dr6     std     <cx
        std     10,x            ; remember it for the traffic cars
        ; ---- stripe band ----
        ldd     <line+1
        addd    6,x
        anda    #6              ; stripes: 4 lines on / 4 off; dashes: first 2 lines of the 8
        sta     <dashf
        anda    #4
        sta     <band
        lda     5,x
        bita    #2              ; far rows: no stripes (they would alias)
        beq     dr6b
        clr     <band
        lda     #1
        sta     <dashf
dr6b    tst     <band
        bne     dr7
        lda     #P_BLUB         ; band 0: blue/black dithered grass, white rumble
        ldb     #P_WHT
        bra     dr7a
dr7     lda     #P_WHTB         ; band 1: black/white dithered grass, red rumble
        ldb     #P_RED
dr7a    com     <dith           ; alternate the dither phase on every drawn row
        beq     dr8
        asla
        asla
dr8     sta     <pGrass
        stb     <pRumb
        tfr     a,b
        std     0,u
        std     2,u
        std     4,u
        std     6,u
        std     8,u
        std     10,u
        std     12,u
        std     14,u
        std     16,u
        std     18,u
        std     20,u
        std     22,u
        std     24,u
        std     26,u
        std     28,u
        std     30,u
        ; ---- edges: fast path when the whole road lies on screen ----
        ifndef  OLDROW
        ldd     <cx
        tsta
        lbne    drslow
        cmpb    8,x             ; a = hw+rw
        lblo    drslow
        cmpb    9,x             ; 128-a
        lbhi    drslow
        stb     <cxb
        subb    8,x
        stb     <sx0            ; p0
        ldb     <cxb
        addb    8,x
        stb     <sx1            ; p3
        lda     <pRumb
        sta     <spat
        jsr     SpanX
        TICK
        ldb     <cxb
        subb    ,x
        stb     <sx0            ; p1
        ldb     <cxb
        addb    ,x
        stb     <sx1            ; p2
        clr     <spat           ; road: black
        jsr     SpanX
        TICK
        tst     <fin            ; start/finish checkerboard
        beq     drf1
        lda     <dith           ; colour fixed per screen row, so it cannot flip between frames
        eora    #$F0
        sta     <spat
        jsr     SpanX
drf1    tst     <dashf
        lbne    dr9
        ldb     4,x             ; centre dash
        lbeq    dr9
        ldb     <cxb
        subb    4,x
        stb     <sx0
        ldb     <cxb
        addb    4,x
        stb     <sx1
        lda     #P_WHT
        sta     <spat
        jsr     SpanX
        lbra    dr9
        endc
drslow  ldb     ,x
        clra
        std     <hw16
        ldd     <cx
        subd    <hw16
        std     <xl
        ldd     <cx
        addd    <hw16
        std     <xr
        ldb     3,x
        clra
        std     <rw16
        ldd     <xl
        subd    <rw16
        jsr     Clamp
        stb     <sx0
        ldd     <xr
        addd    <rw16
        jsr     Clamp
        stb     <sx1
        lda     <pRumb
        sta     <spat
        jsr     SpanX
        TICK
        ldd     <xl
        jsr     Clamp
        stb     <sx0
        ldd     <xr
        jsr     Clamp
        stb     <sx1
        lda     #P_BLK          ; road: black
        sta     <spat
        jsr     SpanX
        TICK
        tst     <fin            ; start/finish checkerboard
        beq     dr8b
        lda     <dith           ; colour fixed per screen row, so it cannot flip between frames
        eora    #$F0
        sta     <spat
        jsr     SpanX
        TICK
dr8b    tst     <dashf
        bne     dr9
        ldb     4,x             ; centre dash (white)
        beq     dr9
        clra
        std     <cw16
        ldd     <cx
        subd    <cw16
        jsr     Clamp
        stb     <sx0
        ldd     <cx
        addd    <cw16
        jsr     Clamp
        stb     <sx1
        lda     #P_WHT
        sta     <spat
        jsr     SpanX
        TICK
dr9     leax    12,x
        leau    -32,u
        dec     <rowcnt
        lbne    drrow
        rts

        include "../build/data.inc"
progend
        ifgt    progend-PAGEA
        error   "program and data run into the screen pages"
        endc
        end     start
