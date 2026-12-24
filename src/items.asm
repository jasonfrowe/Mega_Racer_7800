; ===========================================================================
; What's on the road: pickups, oil, boost pads, the gate, the tornado; and what's
; in the air: smoke, sparks, a burning wreck, the helicopter. Places are in 2 px.
; ===========================================================================

WRENCH      = 0
COIN        = 1
CAN         = 2
NPUFF       = 6
DEAD        = 255
OIL_LANE    = 25    ; px from a slick's middle to one side of the road, or more: it's 11 px wide each way
OIL_APART   = 64    ; 2 px: one slick from the next, across or down, so that two never shut the road

    MAC LANE_BY             ; A = px off the line, on side {1}: again, if no lane is left past it
    sta t0
    clc
    adc {2},y
    cmp #OIL_LANE
    bcs .fine{1}
    lda {1},y
    sec
    sbc t0
    cmp #OIL_LANE
    bcs .fine{1}
    jmp anywhere
.fine{1}
    lda t0
    ENDM

; anywhere: a place on the road, to t2, t3. t4 bit 7: off the racing line, for oil
    SUBROUTINE
anywhere
    lda T_N                 ; a random point, not on the grid
    sta M_A
    lda #0
    sta M_A+1
    sta M_B+1
    lda M_RND
    sta M_B
    ldy M_P+1
    cpy #6
    bcc .mid
    tya
    clc
    adc #12
    bcs .mid
    cmp T_N
    bcc .at
.mid
    lda T_N
    lsr
    tay
.at
    bit t4
    bmi .off
    lda T_PL,y              ; across the road: -left to right
    clc
    adc T_PR,y
    sta M_A
    lda M_RND
    sta M_B
    lda M_P+1
    sec
    sbc T_PL,y
    jmp .spot
.off
    lda T_PR,y              ; to the side with more room, 9 px or more from the line
    cmp T_PL,y
    bcc .left
    jsr .some
    LANE_BY T_PR,T_PL
    jmp .spot
.left
    lda T_PL,y
    jsr .some
    LANE_BY T_PL,T_PR
    eor #$FF
    clc
    adc #1
.spot
    jsr on_line
    lda ax_+1
    sta t2
    lda ay_+1
    sta t3
    rts
.some
    sec
    sbc #9
    bcs .s1
    lda #1
.s1
    sta M_A
    lda M_RND
    sta M_B
    lda M_P+1
    clc
    adc #9
    rts

; spot: point Y, A px right of the line, to t2, t3
    SUBROUTINE
spot
    jsr on_line
    lda ax_+1
    sta t2
    lda ay_+1
    sta t3
    rts

; new_pickup: X = which
    SUBROUTINE
new_pickup
    ldy #WRENCH
    lda M_RND               ; of 256: 130 wrenches, 106 coins, 20 cans (46 in the original:
    cmp #130                ; too many free DRS charges, which win races)
    bcc .k
    iny
    cmp #236
    bcc .k
    iny
.k
    tya
    sta it_kind,x
    lda #0
    sta t4
    jsr anywhere
    lda t2
    sta it_x,x
    lda t3
    sta it_y,x
    rts

; ---------------------------------------------------------------------------
    SUBROUTINE
items_setup
    ldx #NPUFF-1
    lda #DEAD
    sta boom_age
.p
    sta puff_age,x
    dex
    bpl .p
    ldx #3
.i
    jsr new_pickup
    txa                     ; they come one by one
    asl
    asl
    asl
    asl
    asl
    ora #1
    sta it_wait,x
    lda #0
    sta oil_imm,x
    dex
    bpl .i
    ; oil: one more for every six wins, and clear of the pads and each other
    ldx T_OIL
    lda wins
.six
    cpx #MAXOIL
    bcs .max
    sec
    sbc #6
    bcc .max
    inx
    bne .six
.max
    stx oils
    ldx #0
.o
    cpx oils
    bcs .od
    lda #40
    sta t5
.try
    lda #$80
    sta t4
    jsr anywhere
    jsr oil_clash
    bcc .ok
    dec t5
    bne .try
    stx oils                ; no room: go without
    jmp .od
.ok
    lda t2
    sta oil_x,x
    lda t3
    sta oil_y,x
    inx
    bne .o
.od
    lda T_N
    lsr
    sta torn_at
    tay
    lda #0
    sta torn_part
    sta torn_lane
    sta gate_open
    jsr spot
    lda t2
    sta torn_x
    lda t3
    sta torn_y
    lda #<360
    sta gate_t
    lda #>360
    sta gate_t+1
    rts

; oil_clash: carry set if (t2, t3) is within 36 px of a pad, or OIL_APART of a slick before X
    SUBROUTINE
oil_clash
    stx t6
    ldy #0
.s
    cpy t6
    bcs .pads
    lda oil_x,y
    sec
    sbc t2
    clc
    adc #OIL_APART
    cmp #OIL_APART*2
    bcs .ns
    lda oil_y,y
    sec
    sbc t3
    clc
    adc #OIL_APART
    cmp #OIL_APART*2
    bcs .ns
    sec
    rts
.ns
    iny
    bne .s
.pads
    ldx #0
.p
    ldy T_PADS,x
    cpy #255
    beq .none
    lda T_PXH,y
    sec
    sbc t2
    clc
    adc #18
    cmp #36
    bcs .np
    lda T_PYH,y
    sec
    sbc t3
    clc
    adc #18
    cmp #36
    bcs .np
    ldx t6
    sec
    rts
.np
    inx
    inx
    cpx #8
    bne .p
.none
    ldx t6
    clc
    rts

; ---------------------------------------------------------------------------
; puff: A = 0 smoke, 1 a spark, at (Y, t1)
    SUBROUTINE
puff
    stx t2
    ldx puff_n
    sta puff_kind,x
    tya
    sta puff_x,x
    lda t1
    sta puff_y,x
    lda #0
    sta puff_age,x
    inx
    cpx #NPUFF
    bne .n
    ldx #0
.n
    stx puff_n
    ldx t2
    rts

; near5: carry clear if car X is within 10 px of (t2, t3); near6 12 px
    SUBROUTINE
near5
    lda car_xh,x
    sec
    sbc t2
    clc
    adc #5
    cmp #11
    bcs .r
    lda car_yh,x
    sec
    sbc t3
    clc
    adc #5
    cmp #11
.r
    rts

; ---------------------------------------------------------------------------
    SUBROUTINE
items_step
    lda tick
    and #3
    tax
    ; --- a pickup: each every fourth frame
    lda it_wait,x
    beq .there
    dec it_wait,x
    jmp .cars
.there
    lda autopilot
    ora r_out
    ora r_fin
    bne .cars
    lda it_x,x
    sec
    sbc car_xh
    clc
    adc #7
    cmp #15
    bcs .cars
    lda it_y,x
    sec
    sbc car_yh
    clc
    adc #7
    cmp #15
    bcs .cars
    jsr take
.cars
    ; --- one car a frame, against the road
    lda tick
    and #3
    tax
    stx cur
    lda oil_imm,x
    beq .im
    dec oil_imm,x
.im
    lda r_out,x
    beq .on
    jmp .torn
.on
    lda oil_imm,x
    bne .pads
    ldy #0
.oil
    cpy oils
    bcs .wind
    lda car_xh,x            ; near5, but quicker: it's a long list late in a career
    sec
    sbc oil_x,y
    clc
    adc #5
    cmp #11
    bcs .no
    lda car_yh,x
    sec
    sbc oil_y,y
    clc
    adc #5
    cmp #11
    bcs .no
    lda car_sph,x           ; fast enough to slide
    cmp #6
    bcc .no
    cmp #$FA
    bcs .no
    lda #40
    jsr skid
    jmp .pads
.no
    iny
    bne .oil
.wind
    lda T_TORN
    beq .pads
    lda torn_x
    sta t2
    lda torn_y
    sta t3
    jsr near5
    bcs .pads
    lda #46
    jsr skid
.pads
    lda r_boost,x
    bne .torn
    ldy #0
.pad
    lda T_PADS,y
    cmp #255
    beq .torn
    sec
    sbc r_wp,x
    clc
    adc #1
    cmp #3
    bcs .np
    sty t4
    lda T_PADS+1,y
    sta t5
    ldy r_wp,x
    jsr lateral
    sec
    sbc t5
    clc
    adc #10
    cmp #21
    ldy t4
    bcs .np
    lda #BOOST_TIME
    sta r_boost,x
    cpx #0
    bne .torn
    lda #SFX_BOOST
    jsr sfx
    jmp .torn
.np
    iny
    iny
    cpy #8
    bne .pad

    ; --- the tornado goes the wrong way round, from side to side
.torn
    lda T_TORN
    beq .gate
    lda tick
    lsr
    bcc .gate
    inc torn_part
    lda torn_part
    cmp #7
    bcc .tw
    lda #0
    sta torn_part
    ldy torn_at
    bne .t1
    ldy T_N
.t1
    dey
    sty torn_at
    lda M_RND
    and #7
    sec
    sbc #3
    clc
    adc torn_lane
    jsr clamp_lane
    sta torn_lane
.tw
    lda tick
    and #2
    bne .gate
    ldy torn_at
    lda torn_lane
    jsr spot
    lda torn_x
    cmp t2
    beq .ty
    bcc .tr
    dec torn_x
    dec torn_x
.tr
    inc torn_x
.ty
    lda torn_y
    cmp t3
    beq .gate
    bcc .td
    dec torn_y
    dec torn_y
.td
    inc torn_y

    ; --- the gate
.gate
    lda T_GATEX
    beq .r
    lda gate_t
    bne .g1
    dec gate_t+1
.g1
    dec gate_t
    lda gate_t
    ora gate_t+1
    bne .r
    lda gate_open
    beq .turn
    ldx #NCAR-1             ; never shut on a car
.in
    lda car_xh,x
    sec
    sbc T_GATEX
    clc
    adc #4
    cmp #24
    bcs .ni
    lda car_yh,x
    sec
    sbc T_GATEY
    clc
    adc #5
    cmp #14
    bcs .ni
    lda #5
    sta gate_t
    rts
.ni
    dex
    bpl .in
.turn
    lda gate_open
    eor #1
    sta gate_open
    tay
    lda gate_tl,y
    sta gate_t
    lda gate_th,y
    sta gate_t+1
    lda car_xh              ; near enough to hear?
    sec
    sbc T_GATEX
    clc
    adc #80
    cmp #176
    bcs .r
    lda #SFX_GATE
    jmp sfx
.r
    rts

gate_tl .byte <360,<200
gate_th .byte >360,>200

; skid: car X on oil for A frames
    SUBROUTINE
skid
    cpx #0
    bne .ai
    sta t0
    lda ups+2               ; 4 less for each set of tyres
    asl
    asl
    eor #$FF
    sec
    adc t0
    sta car_slip
    ldy #6
    lda M_RND
    bmi .l
    ldy #256-6
.l
    sty car_spin
    lda #SFX_SPIN
    jsr sfx
    ldx #0
    beq .im
.ai
    lsr
    sta car_slip,x
    ldy #1
    lda M_RND
    bmi .l2
    ldy #255
.l2
    tya
    sta car_spin,x
.im
    lda #23
    sta oil_imm,x
    rts

; take: pickup X is yours
    SUBROUTINE
take
    stx t7
    lda it_y,x
    sta t1
    ldy it_x,x
    lda #1
    jsr puff
    lda it_kind,x
    beq .wrench
    cmp #COIN
    beq .coin
    lda #DRS_FULL
    sta drs_charge
    lda #SFX_CHARGE
    jsr sfx
    lda #MSG_CAN
    ldy #45
    jsr message
    jmp .new
.wrench
    lda wrenches
    cmp #99
    bcs .w9
    inc wrenches
.w9
    lda #10
    jsr points
    lda #SFX_WRENCH
    jsr sfx
    jmp .new
.coin
    lda #50
    jsr points
    lda #SFX_COIN
    jsr sfx
    lda #MSG_COIN
    ldy #45
    jsr message
.new
    ldx t7
    jsr new_pickup
    lda M_RND
    and #63
    ora #64
    sta it_wait,x
    rts

; ===========================================================================
; items_low: what cars drive over. items_high: what's above them.
    SUBROUTINE
items_low
    lda #3<<5
    sta spal
    ldx oils
    beq .noil
.o
    dex
    lda oil_y,x             ; above or below the screen, as most are: no more to do
    sta wy
    clc
    adc rowk
    cmp #120
    bcs .oo
    stx t7
    lda oil_x,x
    sta wx
    lda #IMG_OIL
    jsr draw_img
    ldx t7
.oo
    cpx #0
    bne .o
.noil
    ldx #3
.p
    stx t7
    lda it_wait,x
    bne .np
    lda it_y,x
    sta wy
    clc
    adc rowk
    cmp #120
    bcs .np
    lda it_x,x
    sta wx
    ldx t7
    lda it_kind,x
    beq .w
    cmp #COIN
    beq .c
    lda #IMG_CAN
    bne .d
.w
    lda #IMG_WRENCH
    bne .d
.c
    lda frame
    lsr
    lsr
    lsr
    and #3
    tay
    lda coin_turn,y
.d
    jsr draw_img
.np
    ldx t7
    dex
    bpl .p
    lda T_GATEX
    beq .r
    ldy gate_open
    bne .r
    clc
    adc #8
    sta wx
    lda T_GATEY
    clc
    adc #2
    sta wy
    lda #IMG_GATE
    jmp draw_img
.r
    rts

coin_turn .byte IMG_COIN,IMG_COIN+1,IMG_COIN+2,IMG_COIN+1

    SUBROUTINE
items_high
    lda #3<<5
    sta spal
    ldx #NPUFF-1
.p
    lda puff_age,x
    cmp #12
    bcs .np
    inc puff_age,x
    stx t7
    sta t6
    txa                     ; by turns: they flicker
    eor frame
    lsr
    bcs .np
    lda puff_x,x
    sta wx
    lda puff_y,x
    sta wy
    ldx t7
    lda t6
    lsr
    lsr
    ldy puff_kind,x
    beq .s
    lsr
    clc
    adc #IMG_SPARK
    bne .d
.s
    clc
    adc #IMG_SMOKE
.d
    jsr draw_img
    ldx t7
.np
    dex
    bpl .p

    lda boom_age
    cmp #32
    bcs .nb
    lda boom_x
    sta wx
    lda boom_y
    sta wy
    lda boom_age
    inc boom_age
    lsr
    lsr
    lsr
    tay
    lda boom_img,y
    ldy #3
    jsr draw_tall
.nb
    lda T_TORN
    beq .nt
    lda torn_x
    sta wx
    lda torn_y
    sta wy
    sec                     ; it stands on its place
    sbc #5
    sta wy
    lda frame
    lsr
    lsr
    and #1
    clc
    adc #IMG_TORNADO
    ldy #2
    jsr draw_tall
.nt
    ; the helicopter comes and goes up the screen
    lda heli
    beq .r
    lda car_xh
    sta wx
    lda car_yh
    sec
    sbc #7
    sec
    sbc fly_alt
    sta wy
    lda heli
    cmp #2
    beq .hold
    cmp #3
    beq .leave
    lda heli_t
    beq .hold
    dec heli_t
    jmp .away
.leave
    dec heli_t
    bne .l1
    lda #0
    sta heli
    rts
.l1
    lda #60
    sec
    sbc heli_t
.away
    asl                     ; 4 lines a frame
    sta t0
    lda wy
    sec
    sbc t0
    sta wy
.hold
    lda frame
    lsr
    and #1
    clc
    adc #IMG_HELI
    ldy #2
    jmp draw_tall
.r
    rts

boom_img .byte IMG_BOOM,IMG_BOOM+1,IMG_BOOM+1,IMG_BOOM+2

; draw_cars: yours last, on top
    SUBROUTINE
draw_cars
    ldx #NCAR-1
.c
    stx t7
    lda r_out,x
    cmp #OUT_WAIT
    bne .show
    lda r_cut,x             ; blown up
    cmp #2
    beq .n
.show
    lda car_xh,x
    sta wx
    lda car_yl,x
    asl
    lda #0
    rol
    sta wyb
    lda car_yh,x
    cpx #0
    bne .fl
    sec
    sbc fly_alt
.fl
    sta wy
    lda pal_of,x
    sta spal
    lda car_hh,x            ; 32 ways
    clc
    adc #4
    lsr
    lsr
    lsr
    clc
    adc #IMG_CAR
    jsr draw_img
.n
    ldx t7
    dex
    bpl .c
    lda #0
    sta wyb
    rts

pal_of .byte 4<<5,5<<5,6<<5,7<<5

; draw_dots: the cars on the small map
    SUBROUTINE
draw_dots
    lda img_lo+IMG_DOT
    sta slo
    lda img_top+IMG_DOT
    sta itop
    lda img_end+IMG_DOT
    sta iend
    ldx #NCAR-1
.c
    stx t7
    lda pal_of,x
    ora img_pw+IMG_DOT
    sta spw
    lda car_xh,x            ; the world / 8, in 160A pixels
    lsr
    lsr
    lsr
    adc #MAPX-2             ; the dot's middle is 2 in; the carry rounds it
    sta sx
    lda car_yh,x
    lsr
    lsr
    adc #MAPY+8
    clc
    adc pfs
    jsr strip
    ldx t7
    dex
    bpl .c
    rts
