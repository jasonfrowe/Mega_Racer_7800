; ===========================================================================
; The cars, on the math unit. Positions are 1/128 px (so 512 px is 16 bits),
; velocities 1/2048 px a frame, angles 65536ths of a turn, clockwise from the
; right. The numbers are the RP6502 game's (its src/car.c), in these units.
;
;   car_update   one frame of car X
;   car_contact  cars X and Y touching
;   progress     where car X is along the racing line
;   lateral      how far car X is to the right of the line's point Y
; ===========================================================================

GRIP_SLIP   = 3
WALL_R      = 18            ; quarter px from a car's middle to a wall it touches
WALL_NEAR   = 28            ; and to one that pushes it away
CONTACT     = 10*128        ; between two cars
CRASH       = 14            ; into a wall, x 256 / 2048 px a frame: it blows up

    MAC SETX                ; the math unit's vector from {1},x and {2},x (low, high)
    lda {1},x
    sta M_X
    lda {2},x
    sta M_X+1
    ENDM
    MAC SETY
    lda {1},x
    sta M_Y
    lda {2},x
    sta M_Y+1
    ENDM

    SUBROUTINE
car_update
    lda #0
    sta car_imp,x
    ; --- the wheel, or the oil
    lda car_slip,x
    beq .wheel
    dec car_slip,x
    lda car_hh,x
    clc
    adc car_spin,x
    sta car_hh,x
    lda #GRIP_SLIP
    jmp .grip
.wheel
    lda car_steer,x
    beq .straight
    asl
    asl
    sta M_B+1               ; steer x 1024
    lda #0
    sta M_B
    lda car_sph,x           ; quicker at speed: rate_ has 4 x the turn for each 256
    bpl .fw
    eor #$FF
.fw
    cmp #16
    bcc .rt
    lda #16
.rt
    cpx #0                  ; the row for its tyres
    bne .par
    ldy autopilot
    bne .par
    ldy ups+2
    bpl .row
.par
    ldy #2
.row
    clc
    adc turn_row,y
    tay
    lda rate_lo,y
    sta M_A
    lda rate_hi,y
    sta M_A+1
    clc
    lda car_hl,x
    adc M_P+2
    sta car_hl,x
    lda car_hh,x
    adc M_P+3
    sta car_hh,x
.straight
    lda car_grip,x
.grip
    sta t0
    ; --- its speed, forward and sideways
    SETX car_vxl,car_vxh
    SETY car_vyl,car_vyh
    sec
    lda #0
    sbc car_hl,x
    sta M_T
    lda #0
    sbc car_hh,x
    sta M_T+1
    lda M_Y+1
    bpl .ab
    eor #$FF
.ab
    sta car_slide,x
    ; the tyres take some of the slide; drag takes a 32nd of everything
    lda M_Y
    sta M_A
    lda M_Y+1
    sta M_A+1
    lda #0
    sta M_B+1
    sec
    sbc t0                  ; 256 - grip, less a 32nd
    sta t0
    lsr
    lsr
    lsr
    lsr
    lsr
    sta t1
    lda t0
    sec
    sbc t1
    sta M_B
    lda M_P+1
    sta lat
    lda M_P+2
    sta lat+1
    lda M_X
    sta M_A
    lda M_X+1
    sta M_A+1
    lda #248
    sta M_B
    lda M_P+1
    sta fwd
    lda M_P+2
    sta fwd+1
    ; --- the engine, or the brakes
    lda car_gas,x
    beq .nogas
    lda car_accl,x          ; half its power a frame
    clc
    adc car_extra,x
    sta t0
    lda car_acch,x
    adc #0
    lsr
    ror t0
    tay
    clc
    lda t0
    adc fwd
    sta fwd
    tya
    adc fwd+1
    sta fwd+1
    jmp .drive
.nogas
    lda car_brake,x
    beq .coast
    ldy #64                 ; backwards, slowly
    lda fwd+1
    bmi .br
    cmp #2
    bcc .br
    ldy #192                ; still going forward: they bite
.br
    sty t0
    lda fwd
    sec
    sbc t0
    sta fwd
    bcs .drive
    dec fwd+1
    jmp .drive
.coast
    lda fwd                 ; all but stopped: stop
    clc
    adc #128
    lda fwd+1
    adc #0
    bne .drive
    lda lat
    clc
    adc #128
    lda lat+1
    adc #0
    bne .drive
    sta fwd
    sta fwd+1
    sta lat
    sta lat+1
.drive
    ; --- back to the world's axes
    lda fwd
    sta car_spl,x
    sta M_X
    lda fwd+1
    sta car_sph,x
    sta M_X+1
    lda lat
    sta M_Y
    lda lat+1
    sta M_Y+1
    lda car_hl,x
    sta M_T
    lda car_hh,x
    sta M_T+1
    lda M_X
    sta car_vxl,x
    sta M_A
    lda M_X+1
    sta car_vxh,x
    sta M_A+1
    lda M_Y
    sta car_vyl,x
    lda M_Y+1
    sta car_vyh,x
    ; --- move: a 16th of the velocity
    lda #0
    sta M_B
    lda #16
    sta M_B+1
    clc
    lda car_xl,x
    adc M_P+2
    sta car_xl,x
    lda car_xh,x
    adc M_P+3
    sta car_xh,x
    lda car_vyl,x
    sta M_A
    lda car_vyh,x
    sta M_A+1
    clc
    lda car_yl,x
    adc M_P+2
    sta car_yl,x
    lda car_yh,x
    adc M_P+3
    sta car_yh,x

    lda car_whit,x
    beq .w0
    dec car_whit,x
.w0
    lda car_chit,x
    beq .c0
    dec car_chit,x
.c0
    lda T_GATEX
    beq .ng
    jsr gate_wall
.ng
    txa                     ; yours every frame, the rivals' every other
    beq wall_test
    eor tick
    lsr
    bcc wall_test
    rts

; --- the walls ---------------------------------------------------------------
; The track's bank has the distance to the nearest wall at every 8 px. Between
; four of those it's worked out: d = d00 + fx a + fy (b + fx c), whose slope is
; the way out. So a car needs no feelers, and a wall may lie at any angle.
wall_test
    lda car_yh,x
    lsr
    lsr
    sta t0
    lsr
    lsr
    clc
    adc #>T_WALLS
    sta tp+1
    lda t0
    and #3
    lsr
    ror
    ror
    sta t0                  ; (row & 3) << 6
    lda car_xh,x
    lsr
    lsr
    ora t0
    sta tp
    ldy #0
    lda (tp),y
    sta dd
    bmi .close
    cmp #WALL_NEAR+46       ; 11.4 px is as far as a corner can be
    bcc .close
.far
    rts
.close
    iny
    lda (tp),y
    sec
    sbc dd
    sta gx                  ; a
    ldy #64
    lda (tp),y
    sta t1
    sec
    sbc dd
    sta gy                  ; b
    iny
    lda (tp),y
    sec
    sbc t1
    sec
    sbc gx
    sta t2                  ; c
    ; where in the cell, in 256ths
    lda car_xh,x
    and #3
    lsr
    ror
    ror
    sta fx
    lda car_xl,x
    lsr
    lsr
    ora fx
    sta fx
    lda car_yh,x
    and #3
    lsr
    ror
    ror
    sta fy
    lda car_yl,x
    lsr
    lsr
    ora fy
    sta fy
    lda #0
    sta M_B+1
    ldy #0
    lda gx                  ; fx a
    sta M_A
    bpl .p1
    dey
.p1
    sty M_A+1
    lda fx
    sta M_B
    clc
    lda M_P+1
    adc dd
    sta dd
    ldy #0
    lda t2                  ; c
    sta M_A
    bpl .p2
    dey
.p2
    sty M_A+1
    clc
    lda M_P+1               ; fx c
    adc gy
    sta gy
    lda fy
    sta M_B
    clc
    lda M_P+1               ; fy c
    adc gx
    sta gx
    ldy #0
    lda gy
    sta M_A
    bpl .p3
    dey
.p3
    sty M_A+1
    clc
    lda M_P+1               ; fy (b + fx c)
    adc dd
    sta dd
    bmi .touch
    cmp #WALL_NEAR
    bcc *+5
    jmp .far
.touch
    ; the way out of it
    ldy #0
    lda gx
    sta M_X
    bpl .p4
    dey
.p4
    sty M_X+1
    ldy #0
    lda gy
    sta M_Y
    bpl .p5
    dey
.p5
    sty M_Y+1
    lda M_T
    sta na
    lda M_T+1
    sta na+1
wall_hit                    ; (the gate comes in here: na, dd)
    ; the velocity, away from the wall and along it
    SETX car_vxl,car_vxh
    SETY car_vyl,car_vyh
    sec
    lda #0
    sbc na
    sta M_T
    lda #0
    sbc na+1
    sta M_T+1
    lda M_X
    sta ax_
    lda M_X+1
    sta ax_+1
    lda M_Y
    sta ay_
    lda M_Y+1
    sta ay_+1

    lda #WALL_R
    sec
    sbc dd
    bmi .push
    beq .push
    ; in it: out again
    ldy #0
    sty M_X
    sty M_Y
    sty M_Y+1
    lsr                     ; quarter px to 1/128 px: x 32
    ror M_X_shadow
    lsr
    ror M_X_shadow
    lsr
    ror M_X_shadow
    sta M_X+1
    lda M_X_shadow
    and #$E0
    sta M_X
    lda na
    sta M_T
    lda na+1
    sta M_T+1
    clc
    lda car_xl,x
    adc M_X
    sta car_xl,x
    lda car_xh,x
    adc M_X+1
    sta car_xh,x
    clc
    lda car_yl,x
    adc M_Y
    sta car_yl,x
    lda car_yh,x
    adc M_Y+1
    sta car_yh,x
    lda ax_+1
    bmi .hit
    jmp .back
.push
    ; near it: it leans on the car a little, 8 a quarter px
    lda #WALL_NEAR
    sec
    sbc dd
    asl
    asl
    asl
    clc
    adc ax_
    sta ax_
    bcc .pb
    inc ax_+1
.pb
    jmp .back
.hit
    sec
    lda #0
    sbc ax_
    sta t0
    lda #0
    sbc ax_+1
    sta t1                  ; how hard
    lda #8
    sta car_whit,x
    ; less than 384 is a touch
    lda t0
    sec
    sbc #<384
    sta t2
    lda t1
    sbc #>384
    bcs .hard
    lda #0
    sta ax_
    sta ax_+1
    jmp .align
.hard
    sta t3
    lda t1
    sta car_imp,x
    ; a quarter of the rest comes off the speed along it
    lsr t3
    ror t2
    lsr t3
    ror t2
    lda ay_+1
    bmi .neg
    lda ay_
    sec
    sbc t2
    sta ay_
    lda ay_+1
    sbc t3
    sta ay_+1
    bcs .bounce
    bcc .stop
.neg
    lda ay_
    clc
    adc t2
    sta ay_
    lda ay_+1
    adc t3
    sta ay_+1
    bcc .bounce
.stop
    lda #0
    sta ay_
    sta ay_+1
.bounce
    ; 3/16 comes back
    lda t0
    sta M_A
    lda t1
    sta M_A+1
    lda #48
    sta M_B
    lda #0
    sta M_B+1
    lda M_P+1
    sta ax_
    lda M_P+2
    sta ax_+1
.align
    ; a glancing hit turns the car to run along the wall, 2 of 256 a frame
    lda ay_+1
    bmi .left
    cmp #2
    bcc .back
    lda na+1
    clc
    adc #64
    jmp .al
.left
    cmp #$FE
    bcs .back
    lda na+1
    sec
    sbc #64
.al
    sec
    sbc car_hh,x
    bmi .am
    cmp #40
    bcs .back
    cmp #2
    bcc .ad
    lda #2
    bne .ad
.am
    cmp #256-40
    bcc .back
    cmp #256-2
    bcs .ad
    lda #256-2
.ad
    clc
    adc car_hh,x
    sta car_hh,x
.back
    lda ax_
    sta M_X
    lda ax_+1
    sta M_X+1
    lda ay_
    sta M_Y
    lda ay_+1
    sta M_Y+1
    lda na
    sta M_T
    lda na+1
    sta M_T+1
    lda M_X
    sta car_vxl,x
    lda M_X+1
    sta car_vxh,x
    lda M_Y
    sta car_vyl,x
    lda M_Y+1
    sta car_vyh,x
    rts

M_X_shadow = t4

; The gate, when it's shut: 32 x 8 px across its lane, which runs up the screen
    SUBROUTINE
gate_wall
    lda gate_open
    bne .r
    lda car_xh,x
    sec
    sbc T_GATEX
    cmp #16
    bcs .r
    lda car_yh,x            ; 2 px: from its middle
    sec
    sbc T_GATEY
    sec
    sbc #2
    bmi .above
    cmp #5
    bcs .r
    ldy #$40                ; below it: out is down
    bne .in
.above
    cmp #256-5
    bcc .r
    eor #$FF
    clc
    adc #1
    ldy #$C0
.in
    sty na+1
    asl                     ; quarter px from its middle, x 8, less its own 4 px
    asl
    asl
    sec
    sbc #16
    sta dd
    lda #0
    sta na
    jmp wall_hit
.r
    rts

; ---------------------------------------------------------------------------
; car_contact: cars X and Y. Pushes them apart, and trades their speed along the
; line between them.
    SUBROUTINE
car_contact
    lda car_xh,y            ; 2 px: close at all?
    sec
    sbc car_xh,x
    clc
    adc #6
    cmp #12
    bcs .no
    lda car_yh,y
    sec
    sbc car_yh,x
    clc
    adc #6
    cmp #12
    bcs .no
    lda car_xl,y
    sec
    sbc car_xl,x
    sta M_X
    lda car_xh,y
    sbc car_xh,x
    sta M_X+1
    lda car_yl,y
    sec
    sbc car_yl,x
    sta M_Y
    lda car_yh,y
    sbc car_yh,x
    sta M_Y+1
    lda M_LEN+1
    cmp #>CONTACT
    bcc .touch
.no
    rts
.touch
    lda M_T                 ; the way from X to Y
    sta na
    lda M_T+1
    sta na+1
    ; half the overlap each
    sec
    lda #<CONTACT
    sbc M_LEN
    sta t0
    lda #>CONTACT
    sbc M_LEN+1
    lsr
    ror t0
    sta M_X+1
    lda t0
    sta M_X
    lda #0
    sta M_Y
    sta M_Y+1
    lda na
    sta M_T
    lda na+1
    sta M_T+1
    sec
    lda car_xl,x
    sbc M_X
    sta car_xl,x
    lda car_xh,x
    sbc M_X+1
    sta car_xh,x
    sec
    lda car_yl,x
    sbc M_Y
    sta car_yl,x
    lda car_yh,x
    sbc M_Y+1
    sta car_yh,x
    clc
    lda car_xl,y
    adc M_X
    sta car_xl,y
    lda car_xh,y
    adc M_X+1
    sta car_xh,y
    clc
    lda car_yl,y
    adc M_Y
    sta car_yl,y
    lda car_yh,y
    adc M_Y+1
    sta car_yh,y
    ; closing?
    lda car_vxl,y
    sec
    sbc car_vxl,x
    sta M_X
    lda car_vxh,y
    sbc car_vxh,x
    sta M_X+1
    lda car_vyl,y
    sec
    sbc car_vyl,x
    sta M_Y
    lda car_vyh,y
    sbc car_vyh,x
    sta M_Y+1
    sec
    lda #0
    sbc na
    sta M_T
    lda #0
    sbc na+1
    sta M_T+1
    lda M_X+1
    bmi .closing
    rts
.closing
    cmp #$FD                ; hard enough to hear
    bcs .soft
    lda #8
    sta car_chit,x
    sta car_chit,y
.soft
    lda M_X                 ; each gets half of it, and 40/256 more: a nudge
    sta M_A
    lda M_X+1
    sta M_A+1
    lda #148
    sta M_B
    lda #0
    sta M_B+1
    sta M_Y
    sta M_Y+1
    lda M_P+1
    sta M_X
    lda M_P+2
    sta M_X+1
    lda na
    sta M_T
    lda na+1
    sta M_T+1
    clc
    lda car_vxl,x
    adc M_X
    sta car_vxl,x
    lda car_vxh,x
    adc M_X+1
    sta car_vxh,x
    clc
    lda car_vyl,x
    adc M_Y
    sta car_vyl,x
    lda car_vyh,x
    adc M_Y+1
    sta car_vyh,x
    sec
    lda car_vxl,y
    sbc M_X
    sta car_vxl,y
    lda car_vxh,y
    sbc M_X+1
    sta car_vxh,y
    sec
    lda car_vyl,y
    sbc M_Y
    sta car_vyl,y
    lda car_vyh,y
    sbc M_Y+1
    sta car_vyh,y
    rts

; ---------------------------------------------------------------------------
; to_point: the vector from car X to the line's point Y, in the math unit
    SUBROUTINE
to_point
    lda T_PXL,y
    sec
    sbc car_xl,x
    sta M_X
    lda T_PXH,y
    sbc car_xh,x
    sta M_X+1
    lda T_PYL,y
    sec
    sbc car_yl,x
    sta M_Y
    lda T_PYH,y
    sbc car_yh,x
    sta M_Y+1
    rts

; lateral: A = px car X is right of the line's point Y (signed)
    SUBROUTINE
lateral
    jsr to_point
    lda #0
    sta M_T
    sec
    sbc T_PH,y
    sta M_T+1
    lda M_Y
    asl
    lda M_Y+1
    rol                     ; px, from the car to the line
    eor #$FF
    clc
    adc #1
    rts

    MAC NEXTP               ; A = the point after Y
    iny
    cpy T_N
    bne .np{1}
    ldy #0
.np{1}
    ENDM

; progress: keeps r_wp on the nearest point, moving along the line only, so that a
; car can't skip to a part of the track that's close by. Crossing point 0 is a lap.
    SUBROUTINE
progress
    ldy r_wp,x
    sty bi
    jsr to_point
    lda M_LEN
    sta bestd
    lda M_LEN+1
    sta bestd+1
    lda #0
    sta moved
.fw
    ldy bi
    NEXTP 1
    jsr to_point
    lda M_LEN
    cmp bestd
    lda M_LEN+1
    sbc bestd+1
    bcs .fwend
    lda M_LEN
    sta bestd
    lda M_LEN+1
    sta bestd+1
    sty bi
    cpy #0
    bne .nolap
    inc r_lap,x
.nolap
    inc r_progl,x
    bne .np
    inc r_progh,x
.np
    inc moved
    lda moved
    cmp #4
    bne .fw
.fwend
    lda moved
    beq .back
    lda #0
    sta r_idle,x
    beq .set
.back
    lda tick                ; still at the same one: how long?
    and #2
    bne .bk
    inc r_idle,x
    bne .bk
    dec r_idle,x
.bk
    ldy bi
    bne .b1
    ldy T_N
.b1
    dey
    jsr to_point
    lda M_LEN
    cmp bestd
    lda M_LEN+1
    sbc bestd+1
    bcs .done
    lda bi
    bne .b2
    dec r_lap,x
.b2
    sty bi
    lda r_progl,x
    bne .b3
    dec r_progh,x
.b3
    dec r_progl,x
.set
    lda bi
    sta r_wp,x
.done
    rts

; ---------------------------------------------------------------------------
; on_line: puts the place A px right of the line's point Y in the math unit's
; answer: ax_, ay_ (1/128 px)
    SUBROUTINE
on_line
    pha
    lda #0
    sta M_X
    sta M_X+1
    sta M_T
    lda T_PH,y
    sta M_T+1
    pla
    cmp #$80                ; x 128
    ror
    sta M_Y+1
    lda #0
    ror
    sta M_Y
    clc
    lda T_PXL,y
    adc M_X
    sta ax_
    lda T_PXH,y
    adc M_X+1
    sta ax_+1
    clc
    lda T_PYL,y
    adc M_Y
    sta ay_
    lda T_PYH,y
    adc M_Y+1
    sta ay_+1
    rts
