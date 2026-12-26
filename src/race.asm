; ===========================================================================
; A race: the grid, the rules, DRS, crashes and the helicopter.
; ===========================================================================

DRS_FULL    = 240
DRS_TIME    = 150           ; frames, and 10 for each turbo
BOOST_TIME  = 32
WAIT_FRAMES = 44            ; the wreck burns
FLY_FRAMES  = 32            ; then the helicopter carries it (a power of 2)
OUT_NOT     = 0
OUT_WAIT    = 1
OUT_FLY     = 2

    MAC EVERYCAR            ; loop heads: X = 3..0
    ldx #NCAR-1
    ENDM

; rival_keep: how far on the rivals are, to A: one for each step your garage has
; fitted (EASY: every other one), or 9 for every six wins, 18 at most, if
; that's more. Not both: a full garage is worth about 16 of these.
    SUBROUTINE
rival_keep
    lda ups
    clc
    adc ups+1
    adc ups+2
    adc ups+3
    ldy level
    bne .all
    lsr
.all
    sta t6
    ldy #0                  ; by wins, not times past CALDERA: a career may start there
    lda wins
    cmp #6
    bcc .r
    iny
    cmp #12
    bcc .r
    iny
.r
    lda wins_more,y
    cmp t6
    bcs .x
    lda t6
.x
    rts

wins_more   .byte 0,9,18

; ---------------------------------------------------------------------------
; race_setup: four cars on the grid of the track that's in
    SUBROUTINE
race_setup
    ; everything about the cars
    ldx #VARS_END-car_xl-1
    lda #0
.clr
    sta car_xl,x
    dex
    cpx #$FF
    bne .clr
    sta clock
    sta clock+1
    sta finished
    sta tick
    sta psteer
    sta rescue_t
    sta wrong
    sta drs_charge
    sta drs_timer
    sta drs_range
    sta heli
    sta msg_t
    EVERYCAR
.car
    stx cur
    ; the slot: how far behind the line, and to which side
    lda T_N
    sec
    sbc grid_back,x
    sta r_wp,x
    tay
    lda grid_back,x         ; its progress is that much less than none
    eor #$FF
    clc
    adc #1
    sta r_progl,x
    lda #$FF
    sta r_progh,x
    lda grid_side,x
    jsr clamp_lane
    jsr on_line
    jsr car_put
    lda grid_place,x
    sta r_place,x
    lda #1
    sta car_acch,x
    lda T_GRIP
    sta car_grip,x
    ; the driver
    lda r_home0,x
    sta r_home,x
    sta r_goal,x
    sta r_lane,x
    ; skill: 256 + its own + 4 a track + 18 a level
    lda track
    asl
    asl
    clc
    adc r_skill0,x
    ldy level
    clc
    adc tune_power,y
    sta r_skill,x
    lda #0                  ; the rivals keep up with your garage
    cpx #0
    beq .even
    jsr rival_keep
    ldy T_GATEX             ; a quarter more where there's a shortcut: Jason won those by most
    beq .nogate
    sta t6
    lsr
    lsr
    ldy track
    cpy #3
    bne .quarter
    sta t0                  ; and three quarters on FROSTBITE, still the easiest after that
    asl
    adc t0
.quarter
    clc
    adc t6
.nogate
    ldy level               ; NORMAL and EXPERT have more on the tracks that were easy
    beq .even
    ldy track
    clc
    adc more,y
.even
    sta t6                  ; 39 at most, so the power stays below 256
    asl
    clc
    adc r_skill,x
    sta r_skill,x
    ldy level
    ; corner speed: 256 + its own + 32 a level
    lda r_pace0,x
    clc
    adc tune_turnl,y
    sta r_pacel,x
    lda tune_turnh,y
    adc #0
    sta r_paceh,x
    lda t6                  ; 3 of corner speed for 2 of power, and a half of grip
    asl
    clc
    adc t6
    adc r_pacel,x
    sta r_pacel,x
    bcc .np
    inc r_paceh,x
.np
    cpx #0
    beq .me
    lda t6
    lsr
    clc
    adc car_grip,x
    adc tune_grip,y
    sta car_grip,x
    jmp .next
.me
    lda ups+2               ; what the garage has fitted: 9 a set of tyres
    asl
    asl
    asl
    adc ups+2
    adc car_grip,x
    sta car_grip,x
.next
    ldx cur
    dex
    bmi .done
    jmp .car
.done
    jsr rubber_band
    jmp items_setup

grid_back   .byte 5,2,2,5       ; points behind the line: you're third
grid_side   .byte -10,-10,10,10
grid_place  .byte 3,1,2,4
r_home0     .byte 0,-5,0,5
r_skill0    .byte 128,120,128,134
r_pace0     .byte 10,0,10,18    ; and tune_turn, 246 at par
tune_power  .byte -18,0,18      ; by level
tune_turnl  .byte 214,246,22
tune_turnh  .byte 0,0,1
tune_grip   .byte -5,0,5
more        .byte 6,7,2,9,0,0 ; by track: 9 is about a level

; car_put: car X at (ax_, ay_), stopped, facing along the line's point Y
    SUBROUTINE
car_put
    lda ax_
    sta car_xl,x
    lda ax_+1
    sta car_xh,x
    lda ay_
    sta car_yl,x
    lda ay_+1
    sta car_yh,x
    lda T_PH,y
    sta car_hh,x
    lda #0
    sta car_hl,x
car_stop
    lda #0
    sta car_vxl,x
    sta car_vxh,x
    sta car_vyl,x
    sta car_vyh,x
    sta car_spl,x
    sta car_sph,x
    sta car_steer,x
    sta car_gas,x
    sta car_brake,x
    sta car_slip,x
    sta car_extra,x
    sta car_imp,x
    sta car_slide,x
    rts

; ---------------------------------------------------------------------------
; free_point: Y = a point of the line a little ahead of car X, clear of the others
    SUBROUTINE
free_point
    lda r_wp,x
    clc
    adc #1
    sta bi
    lda #6
    sta t6
.try
    lda bi
    cmp T_N                 ; not over the line: that would be a lap
    bcc .in
    ldy r_wp,x
    rts
.in
    ldy #NCAR-1
.o
    sty oth
    cpy cur
    beq .no
    lda bi
    tay
    lda T_PXH,y
    sta t0
    lda T_PYH,y
    sta t1
    ldy oth
    lda car_xh,y
    sec
    sbc t0
    clc
    adc #8
    cmp #16
    bcs .no
    lda car_yh,y
    sec
    sbc t1
    clc
    adc #8
    cmp #16
    bcs .no
    lda bi                  ; somebody's there
    clc
    adc #2
    sta bi
    dec t6
    bne .try
    beq .take
.no
    ldy oth
    dey
    bpl .o
.take
    ldy bi
    rts

; rescue: car X, at once
    SUBROUTINE
rescue
    stx cur
    jsr free_point
put_down                    ; or at point Y, with cur set
    tya
    sec
    sbc r_wp,x
    clc
    adc r_progl,x
    sta r_progl,x
    bcc .n
    inc r_progh,x
.n
    tya
    sta r_wp,x
    lda T_PXL,y
    sta ax_
    lda T_PXH,y
    sta ax_+1
    lda T_PYL,y
    sta ay_
    lda T_PYH,y
    sta ay_+1
    jsr car_put
    lda #0
    sta r_lane,x
    sta r_goal,x
    sta r_stuck,x
    sta r_rev,x
    sta r_idle,x
    sta r_thru,x
    rts

; airlift: car X is off the road until its crew has put it back
    SUBROUTINE
airlift
    jsr car_stop
    sta r_thru,x
    sta r_boost,x
    lda #OUT_WAIT
    sta r_out,x
    lda #WAIT_FRAMES
    sta r_outl,x
    cpx #0
    bne .r
    lda #0
    sta drs_timer
    lda #1
    sta heli
    lda #WAIT_FRAMES
    sta heli_t
    lda #SFX_CHOPPER
    jmp sfx
.r
    rts

; crash: car X hit a wall head on at speed
    SUBROUTINE
crash
    lda car_xh,x
    sta boom_x
    lda car_yh,x
    sta boom_y
    lda #0
    sta boom_age
    jsr airlift
    lda #2                  ; a wreck: nothing left to see
    sta r_cut,x
    cpx #0
    bne .r
    lda #SFX_CRASH
    jsr sfx
    lda #MSG_CRASH
    ldy #60
    jmp message
.r
    rts

; out_step: car X, off the road
    SUBROUTINE
out_step
    lda r_out,x
    cmp #OUT_WAIT
    beq .wait
    jmp .fly
.wait
    dec r_outl,x
    beq .up
    rts
.up
    cpx #0
    beq .me
    lda #OUT_NOT            ; a rival's crew is quicker, and not worth a helicopter
    sta r_out,x
    sta r_cut,x
    jmp rescue
.me
    lda #OUT_FLY
    sta r_out,x
    lda #FLY_FRAMES
    sta r_outl,x
    lda #0
    sta r_cut,x
    lda #2
    sta heli
    stx cur
    jsr free_point
    sty fly_to
    lda T_PH,y
    sta car_hh,x
    lda T_PXL,y             ; a 32nd of the way each frame
    sec
    sbc car_xl,x
    sta M_A
    lda T_PXH,y
    sbc car_xh,x
    sta M_A+1
    lda #0
    sta M_B
    lda #8
    sta M_B+1
    lda M_P+2
    sta fly_xl
    lda M_P+3
    sta fly_xh
    lda T_PYL,y
    sec
    sbc car_yl,x
    sta M_A
    lda T_PYH,y
    sbc car_yh,x
    sta M_A+1
    lda M_P+2
    sta fly_yl
    lda M_P+3
    sta fly_yh
    rts
.fly
    clc
    lda car_xl,x
    adc fly_xl
    sta car_xl,x
    lda car_xh,x
    adc fly_xh
    sta car_xh,x
    clc
    lda car_yl,x
    adc fly_yl
    sta car_yl,x
    lda car_yh,x
    adc fly_yh
    sta car_yh,x
    lda r_outl,x            ; up, and down again
    cmp #FLY_FRAMES/2
    bcc .dn
    eor #$FF
    sec
    adc #FLY_FRAMES
.dn
    cmp #6                  ; (2 px)
    bcc .al
    lda #6
.al
    sta fly_alt
    dec r_outl,x
    bne .r
    lda #OUT_NOT
    sta r_out,x
    lda #0
    sta fly_alt
    lda #3
    sta heli
    lda #60
    sta heli_t
    stx cur                 ; where it was flying to, even if a car is there by now: a new
    ldy fly_to              ; place would make the picture jump
    jmp put_down
.r
    rts

; ---------------------------------------------------------------------------
; player_drive: the joystick, to car 0
    SUBROUTINE
player_drive
    ldx #0
    lda joy
    and #$10
    sta car_gas
    ldy #0
    lda joy
    and #$10
    bne .nb
    lda joy
    and #$20
    beq .nb
    iny
.nb
    sty car_brake
    ; the wheel eases over in a few frames, so that a tap is a small correction. Letting go is at once.
    lda joy
    and #$0C
    cmp #$04
    beq .l
    cmp #$08
    beq .r
    lda #0
    beq .set
.l
    lda psteer
    bmi .l1
    lda #0
.l1
    sec
    sbc #3
    cmp #256-16
    bcs .set
    lda #256-16
    bne .set
.r
    lda psteer
    bpl .r1
    lda #0
.r1
    clc
    adc #3
    cmp #16
    bcc .set
    lda #16
.set
    sta psteer
    sta car_steer
    ; up: DRS
    lda joyhit
    and #1
    beq .nd
    lda drs_charge
    cmp #DRS_FULL
    bcc .nd
    lda drs_timer
    bne .nd
    jsr drs_go
    lda #SFX_DRS
    jsr sfx
.nd
    ; down, held: the helicopter
    lda joy
    and #2
    bne .dn
    sta rescue_t
    rts
.dn
    inc rescue_t
    lda rescue_t
    cmp #40
    bne .x
    ldx #0
    jmp airlift
.x
    bcc .y
    dec rescue_t
.y
    rts

    SUBROUTINE
drs_go
    lda #0
    sta drs_charge
    jsr drs_time
    sta drs_timer
    rts

    SUBROUTINE
drs_time                    ; 150, and 10 a turbo
    lda ups+3
    asl
    asl
    adc ups+3
    asl
    adc #DRS_TIME
    rts

; ---------------------------------------------------------------------------
; places: how many are ahead of each
    SUBROUTINE
places
    EVERYCAR
.i
    lda r_fin,x
    bne .ni
    lda #1
    sta t0
    ldy #NCAR-1
.j
    stx t1
    cpy t1
    beq .nj
    lda r_fin,y
    bne .ahead
    lda r_progl,x
    cmp r_progl,y
    bne .df
    lda r_progh,x
    cmp r_progh,y
    bne .df
    cpy t1                  ; level: any order, but no two in one place
    bcc .ahead
    bcs .nj
.df
    lda r_progl,x
    cmp r_progl,y
    lda r_progh,x
    sbc r_progh,y
    bvc .v
    eor #$80
.v
    bpl .nj
.ahead
    inc t0
.nj
    dey
    bpl .j
    lda t0
    sta r_place,x
.ni
    dex
    bpl .i
    rts

; ---------------------------------------------------------------------------
; drs_step: your engine, and DRS: more power for a while. It charges behind the
; leader, and fast close behind the car ahead.
    SUBROUTINE
drs_step
    lda #0
    sta drs_range
    ldy #NCAR-1
.o
    lda r_fin,y
    bne .no
    lda r_place,y
    clc
    adc #1
    cmp r_place
    bne .no
    lda r_progl,y
    sec
    sbc r_progl
    tax
    lda r_progh,y
    sbc r_progh
    bne .no
    cpx #7
    bcs .no
    inc drs_range
.no
    dey
    bne .o
    ; the engine: 256, and 13 an upgrade, 5%
    lda ups
    asl
    adc ups
    asl
    asl
    adc ups
    sta t0
    lda drs_timer
    beq .off
    dec drs_timer
    lda ups+3               ; open: 72 more, and 3 a turbo
    asl
    adc ups+3
    adc #72
    adc t0
    sta car_accl
    rts
.off
    lda t0
    sta car_accl
    lda r_place
    cmp #2
    bcc .r
    lda r_fin
    bne .r
    lda drs_charge
    cmp #DRS_FULL
    bcs .r
    lda tick
    and #1
    ldy drs_range
    beq .slow
    lda #3
.slow
    ldy ups+3
    cpy #2
    bcc .add
    sta t1                  ; from the second turbo, one more every other frame
    lda tick
    and #1
    clc
    adc t1
.add
    clc
    adc drs_charge
    cmp #DRS_FULL
    bcc .st
    lda #DRS_FULL
.st
    sta drs_charge
.r
    rts

; rubber_band: a rival's power, its skill and at most a tenth more or less
    SUBROUTINE
rubber_band
    ldx #NCAR-1
.c
    lda #0
    sta rl
    lda r_fin
    ora r_fin,x
    bne .set
    lda r_progl             ; + when you lead
    sec
    sbc r_progl,x
    tay
    lda r_progh
    sbc r_progh,x
    beq .lead
    bmi .trail
    ldy #8
    bne .l8
.lead
    cpy #8
    bcc .l8
    ldy #8
.l8
    lda drs_timer           ; no catching up on someone who's using DRS to pass
    bne .set
    tya
    jmp .x3
.trail
    cmp #$FF
    bne .t10
    cpy #256-10
    bcs .ty
.t10
    ldy #256-10
.ty
    tya
.x3
    sta t0
    asl
    clc
    adc t0
    sta rl
.set
    ; skill + 128 + rl, 16 bits
    ldy #0
    lda rl
    bpl .p
    dey
.p
    clc
    adc r_skill,x
    sta car_accl,x
    tya
    adc #0
    sta t0
    clc
    lda car_accl,x
    adc #128
    sta car_accl,x
    lda t0
    adc #0
    sta car_acch,x
    dex
    bne .c
    lda autopilot
    beq .r
    lda r_skill             ; on the title nobody's driving yours either
    clc
    adc #128
    sta car_accl
    lda #0
    adc #0
    sta car_acch
.r
    rts

; ---------------------------------------------------------------------------
; laps: after progress, car X. t7 = its laps before
    SUBROUTINE
laps
    lda r_lap,x
    cmp t7
    beq .r
    sec
    sbc t7
    bmi .r
    lda r_fin,x
    bne .r
    lda t7
    beq .start
    bmi .r
    sec                     ; the next one that counts? Backing over the line and across again is no lap
    sbc #1
    cmp r_done,x
    bne .r
    inc r_done,x
    jsr lap_done
    lda r_done,x
    cmp T_LAPS
    bcc .r
    ; home
    lda #1
    sta r_fin,x
    inc finished
    lda finished
    sta r_place,x
    lda clock
    sta r_timel,x
    lda clock+1
    sta r_timeh,x
    txa
    pha
    jsr places
    pla
    tax
.r
    rts
.start
    lda r_done,x
    bne .r
    lda clock
    sta r_startl,x
    lda clock+1
    sta r_starth,x
    rts

    SUBROUTINE
lap_done
    lda clock
    sec
    sbc r_startl,x
    sta t0
    lda clock+1
    sbc r_starth,x
    sta t1
    lda clock
    sta r_startl,x
    lda clock+1
    sta r_starth,x
    lda r_bestl,x
    ora r_besth,x
    beq .best
    lda t0
    cmp r_bestl,x
    lda t1
    sbc r_besth,x
    bcs .nb
.best
    lda t0
    sta r_bestl,x
    lda t1
    sta r_besth,x
.nb
    cpx #0
    bne .r
    lda state
    cmp #ST_RACE
    bne .r
    lda r_done
    clc
    adc #1
    cmp T_LAPS
    beq .final
    bcs .r
    jsr msg_lap             ; the time, t0 and t1
    lda #SFX_LAP
    jsr sfx
    ldx #0
.r
    rts
.final
    lda #MSG_FINAL
    ldy #120
    jsr message
    lda #SFX_FINAL
    jsr sfx
    ldx #0
    rts

; ---------------------------------------------------------------------------
; cut_check: car X past the gate and back on the road: the points between are skipped
    SUBROUTINE
cut_check
    lda T_GATEX
    bne *+5
    jmp .r
    lda r_wp,x
    clc
    adc #12
    cmp T_GATEA
    bcs *+5
    jmp .off
    lda r_wp,x
    cmp T_GATEB
    bcc *+5
    jmp .off
    lda car_xh,x
    sec
    sbc T_GATEX
    cmp #16
    bcs .t
    lda car_yh,x
    sec
    sbc T_GATEY
    cmp #4
    bcs .t
    lda #1
    sta r_thru,x
.t
    lda r_thru,x
    beq .r
    lda T_GATEB             ; the far side's a wide road, that may be joined at any angle
    sec
    sbc #3
    sta bi
.p
    ldy bi
    jsr to_point
    lda M_LEN+1
    cmp #15                 ; 30 px
    bcc .joined
    lda bi
    clc
    adc #3
    sta bi
    sec
    sbc #13
    cmp T_GATEB
    bcc .p
    rts
.joined
    lda bi
    sec
    sbc r_wp,x
    clc
    adc r_progl,x
    sta r_progl,x
    bcc .n
    inc r_progh,x
.n
    lda bi
    sta r_wp,x
    lda #0
    sta r_idle,x
    sta r_thru,x
    cpx #0
    bne .r
    lda r_fin               ; not when it's only the AI, going round after the race
    bne .r
    lda #25
    jsr points
    lda #MSG_CUT
    ldy #60
    jsr message
    lda #SFX_COIN
    jsr sfx
    ldx #0
.r
    rts
.off
    lda #0
    sta r_thru,x
    rts

; points: A tens to the score
    SUBROUTINE
points
    ldy autopilot
    bne .r
    clc
    adc score
    sta score
    bcc .r
    inc score+1
    bne .r
    lda #$FF
    sta score
    sta score+1
.r
    rts

; ---------------------------------------------------------------------------
; race_step: a frame of a race
    SUBROUTINE
race_step
    inc tick
    EVERYCAR
.drive
    lda r_out,x
    bne .dn
    cpx #0
    bne .ai
    lda autopilot
    ora r_fin
    bne .ai
    jsr player_drive
    ldx #0
    jmp .extra
.ai
    txa                     ; 15 times a second is plenty: one car a frame
    eor tick
    and #3
    bne .extra
    jsr ai_drive
.extra
    lda #0
    sta car_extra,x
    lda r_boost,x
    beq .gear
    dec r_boost,x
    lda #200
    sta car_extra,x
    sta car_gas,x
    bne .dn
.gear
    cpx #0
    bne .dn
    lda car_sph             ; a low gear: 55 an upgrade, below 3328
    bmi .g1
    cmp #13
    bcs .dn
.g1
    ldy ups+1
    lda gear_power,y
    sta car_extra
.dn
    dex
    bpl .drive

    lda autopilot
    bne .nodrs
    jsr drs_step
.nodrs
    lda tick
    and #7
    bne .nrb
    jsr rubber_band
.nrb

    EVERYCAR
.move
    lda r_out,x
    beq .on
    jsr out_step
    jmp .mn
.on
    jsr car_update
    lda car_imp,x
    cmp #CRASH
    bcc .fx
    lda r_fin,x
    bne .mn
    jsr crash
    jmp .mn
.fx
    jsr effects
.mn
    dex
    bpl .move

    ; the six pairs: 0-1, 1-2 and 1-3 one frame, the others the next
    ldx #NCAR-2
.pi
    lda r_out,x
    bne .pn
    stx oth
    ldy #NCAR-1
.pj
    txa                     ; half of them a frame
    eor half_of,y
    eor tick
    lsr
    bcs .pk
    lda r_out,y
    bne .pk
    jsr car_contact
.pk
    dey
    cpy oth
    bne .pj
.pn
    dex
    bpl .pi

    EVERYCAR
.where
    lda r_out,x
    bne .wn
    txa                     ; two of them a frame
    eor tick
    lsr
    bcs .wn
    lda r_lap,x
    sta t7
    jsr cut_check
    jsr progress
    jsr laps
.wn
    dex
    bpl .where

    inc clock
    bne .ck
    inc clock+1
.ck
    lda tick
    and #7
    cmp #4
    bne .np
    jsr places
.np
    jsr wrong_way
    jmp items_step

half_of    .byte 0,0,1,1
gear_power .byte 0,55,110,165,220

    SUBROUTINE
wrong_way
    lda r_out
    ora car_slip
    ora autopilot
    ora r_fin
    bne .ok
    lda car_sph
    bmi .ok
    cmp #3
    bcc .ok
    ldy r_wp
    lda car_hh
    sec
    sbc T_PH,y
    clc
    adc #88
    cmp #176
    bcc .ok
    inc wrong
    lda wrong
    cmp #40
    bne .r
    lda #MSG_WRONG
    ldy #40
    jsr message
.ok
    lda #0
    sta wrong
.r
    rts

; effects: tyre smoke and sparks, car X
    SUBROUTINE
effects
    txa
    clc
    adc tick
    and #3
    bne .nosmoke
    lda r_boost,x
    bne .fire
    cpx #0
    bne .sl
    lda drs_timer
    bne .fire
    lda ups+1               ; a good gearbox spins the wheels off the line
    beq .sl
    lda car_gas
    beq .sl
    lda car_sph
    cmp #7
    bcc .smoke
.sl
    lda car_slide,x
    cmp #5
    bcc .nosmoke
.smoke
    lda #0
    beq .puff
.fire
    lda #1
.puff
    ldy car_yh,x
    sty t1
    ldy car_xh,x
    jsr puff
.nosmoke
    lda car_whit,x
    cmp #8
    bne .nw
    lda car_imp,x
    cmp #5
    bcc .nw
    lda car_yh,x
    sta t1
    ldy car_xh,x
    lda #1
    jsr puff
    cpx #0
    bne .nw
    lda #SFX_WALL
    jsr sfx
    ldx #0
.nw
    lda car_chit,x
    cmp #7
    bne .r
    cpx #0
    bne .r
    lda #SFX_BUMP
    jsr sfx
    ldx #0
.r
    rts
