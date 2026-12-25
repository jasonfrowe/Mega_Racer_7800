; ===========================================================================
; The rivals (after the RP6502 game's src/ai.c). Each aims at a point on its own
; lane a little way along the racing line, slows for what the line says is
; coming, goes round what's in front, and backs out of trouble.
; ===========================================================================

PASS_GAP    = 14            ; px beside a car to pass it
LOOK_AHEAD  = 6             ; points ahead that it looks for traffic
CUT_NO      = 0             ; not at the gate
CUT_STAY    = 1             ; keeping to the road
CUT_IN      = 2             ; turning in to it
CUT_OUT     = 3             ; out of its far side
CUT_HINT    = 96            ; the speed to take it at, as T_PV has them for the line

; clamp_lane: A (px right of the line) kept on the road at the line's point Y
    SUBROUTINE
clamp_lane
    sta t0
    bmi .left
    lda T_PR,y
    sec
    sbc #2
    bcs .r1
    lda #0
.r1
    cmp t0
    bcc .use                ; the room's less: that
    lda t0
.use
    rts
.left
    lda #2
    sec
    sbc T_PL,y              ; -(room - 2)
    beq .z
    bpl .z
    cmp t0                  ; both negative: the greater
    bcs .use
    lda t0
    rts
.z
    lda #0
    rts

; lane_ok: carry set if A is a lane on the road at point Y
    SUBROUTINE
lane_ok
    sta t1
    jsr clamp_lane
    cmp t1
    beq .y
    clc
    rts
.y
    sec
    rts

; signed: is A > B, for lanes: A - B, saturated into N
    MAC SDIFF               ; A = {1} - {2}, signed, -128..127
    lda {1}
    sec
    sbc {2}
    bvc .sd{3}
    bmi .sp{3}
    lda #$80
    bne .sd{3}
.sp{3}
    lda #$7F
.sd{3}
    ENDM

; ---------------------------------------------------------------------------
; ai_drive: car X
    SUBROUTINE
ai_drive
    stx cur
    ; --- the cars about it
    lda #$7F
    sta hold+1
    lda #$FF
    sta hold
    lda r_home,x
    sta goal
    ldy r_wp,x
    jsr lateral
    sta mylat
    ldy #NCAR-1
.car
    sty oth
    cpy cur
    beq .nextj
    lda r_out,y
    bne .nextj
    lda r_progl,y
    sec
    sbc r_progl,x
    sta gap
    lda r_progh,y
    sbc r_progh,x
    bne .nextj              ; behind, or far ahead
    lda gap
    cmp #LOOK_AHEAD+1
    bcc .near
.nextj
    ldy oth
    dey
    bpl .car
    jmp .lane
.near
    ldx oth
    ldy r_wp,x
    jsr lateral
    sta olat
    ldx cur
    SDIFF mylat,olat,1
    sta dl_                 ; + it's on our left
    clc
    adc #PASS_GAP-1
    cmp #2*PASS_GAP-1
    bcs .nextj              ; well clear to one side
    lda gap
    cmp #2
    bcs .ahead
    ; alongside: keep to our side of it, or tuck in behind
    lda #PASS_GAP
    bit dl_
    bpl .k1
    lda #-PASS_GAP
.k1
    clc
    adc olat
    ldy r_wp,x
    sta t2
    jsr lane_ok
    bcc .tuck
    lda t2
    sta goal
    jmp .nextj
.tuck
    ldy oth
    lda car_spl,y           ; its speed, less 256
    sta t0
    lda car_sph,y
    sec
    sbc #1
    jmp .slower
.ahead
    ; only matters if it's no faster than us
    ldy oth
    lda car_sph,x
    clc
    adc #2
    sec
    sbc car_sph,y
    bmi .nextj
    ; round it, on the side we're on if there's room
    lda olat
    sec
    sbc #PASS_GAP
    sta t3                  ; to its left
    lda olat
    clc
    adc #PASS_GAP
    sta t4                  ; to its right
    ldx oth
    ldy r_wp,x
    ldx cur
    lda t3
    jsr lane_ok
    lda #0
    rol
    sta t5
    lda t4
    jsr lane_ok
    lda #0
    rol
    sta t6
    lda t5
    beq .right
    bit dl_
    bmi .goleft
    lda t6
    bne .right
.goleft
    lda t3
    sta goal
    jmp .nextj
.right
    lda t6
    beq .boxed
    lda t4
    sta goal
    jmp .nextj
.boxed
    ldy oth
    lda car_spl,y
    sec
    sbc #128
    sta t0
    lda car_sph,y
    sbc #0
.slower
    sta t1
    lda t0
    cmp hold
    lda t1
    sbc hold+1
    bvc .sv
    eor #$80
.sv
    bpl .j2
    lda t0
    sta hold
    lda t1
    sta hold+1
.j2
    jmp .nextj

    ; --- ease over to the lane wanted, 2 px a time
.lane
    ldy r_wp,x
    lda goal
    jsr clamp_lane
    sta r_goal,x
    sec
    sbc r_lane,x
    beq .laned
    bmi .ln
    cmp #3
    bcc .lset
    lda #2
    bne .lset
.ln
    cmp #256-2
    bcs .lset
    lda #256-2
.lset
    clc
    adc r_lane,x
    sta r_lane,x
.laned
    ; --- the point to aim at: further ahead the faster, but close in for a tight corner
    ldy car_sph,x
    bpl .sp
    ldy #0
.sp
    tya
    lsr
    lsr
    lsr
    clc
    adc #2
    sta look
    ldy r_wp,x
    NEXTP 1
    NEXTP 2
    lda T_PV,y
    cmp #100
    bcc .tight
    NEXTP 3
    lda T_PV,y
    cmp #100
    bcs .wide
.tight
    lda #2
    sta look
.wide
    ; the slowest hint on the way there
    lda #255
    sta hint
    ldy r_wp,x
    lda look
    sta t2
.hint
    lda T_PV,y
    cmp hint
    bcs .h1
    sta hint
.h1
    dec t2
    bmi .h2
    NEXTP 4
    jmp .hint
.h2
    lda r_lane,x
    jsr clamp_lane
    jsr on_line
    ; --- the shortcut?
    lda #0
    sta aim                 ; 1: about to leave the line; $80: off it
    lda T_GATEX
    beq .noc
    jsr shortcut
    lda aim
    beq .noc
    bmi .cut                ; through it: the line's own hints are for the bend it misses
    lda hint
    cmp #CUT_HINT
    bcc .noc
.cut
    lda #CUT_HINT
    sta hint
.noc
    ; --- steer for it
    lda ax_
    sec
    sbc car_xl,x
    sta M_X
    lda ax_+1
    sbc car_xh,x
    sta M_X+1
    lda ay_
    sec
    sbc car_yl,x
    sta M_Y
    lda ay_+1
    sbc car_yh,x
    sta M_Y+1
    lda M_T+1
    sec
    sbc car_hh,x
    sta err
    bmi .en
    cmp #8
    bcc .e2
    lda #8
    bne .e2
.en
    cmp #256-8
    bcs .e2
    lda #256-8
.e2
    asl
    sta car_steer,x
    ; --- the speed to do: the hint, by this car's pace
    lda #0
    sta tgt
    lda hint
    lsr
    ror tgt
    lsr
    ror tgt
    lsr
    ror tgt
    sta M_A+1
    lda tgt
    sta M_A
    lda r_pacel,x
    sta M_B
    lda r_paceh,x
    sta M_B+1
    lda M_P+1
    sta tgt
    lda M_P+2
    sta tgt+1
    lda r_fin,x
    beq .nf
    lda tgt+1               ; a lap to cool down: three quarters
    lsr
    lsr
    sta t0
    lda tgt+1
    sec
    sbc t0
    sta tgt+1
.nf
    lda hold                ; no faster than the car in the way
    cmp tgt
    lda hold+1
    sbc tgt+1
    bvc .hv
    eor #$80
.hv
    bpl .free
    lda hold
    sta tgt
    lda hold+1
    sta tgt+1
.free
    ldy #0                  ; gas
    lda car_spl,x
    cmp tgt
    lda car_sph,x
    sbc tgt+1
    bvc .gv
    eor #$80
.gv
    bpl .nogas
    lda err                 ; ease off for a sharp turn, unless it's too slow to turn well
    bpl .ea
    eor #$FF
.ea
    cmp #40
    bcc .gas
    lda car_sph,x
    bmi .gas
    cmp #5
    bcs .nogas
.gas
    iny
.nogas
    tya
    sta car_gas,x
    ldy #0
    lda tgt+1
    clc
    adc #2
    sec
    sbc car_sph,x           ; more than 512 over: brake
    bpl .nobr
    iny
.nobr
    tya
    sta car_brake,x

    ; --- trying to go and not moving: back out, turning to the line, and try again
    lda r_rev,x
    beq .norev
    dec r_rev,x
    lda #0
    sta car_gas,x
    sta r_stuck,x
    lda #1
    sta car_brake,x
    jmp .idle
.norev
    lda car_gas,x
    beq .unstuck
    lda car_spl,x
    clc
    adc #<384
    lda car_sph,x
    adc #>384
    cmp #3
    bcs .unstuck
    inc r_stuck,x
    lda r_stuck,x
    cmp #23
    bcc .idle
    lda #20
    sta r_rev,x
.unstuck
    lda #0
    sta r_stuck,x
.idle
    lda r_idle,x            ; no new point for 5 seconds: put it back on the road
    cmp #75
    bcc .out
    jmp rescue
.out
    rts

; ---------------------------------------------------------------------------
; shortcut: through the gate, if it'll be open by then. Changes the aim (ax_, ay_)
CUT_AHEAD = 7               ; points before the gate's to slow for the turn
    SUBROUTINE
shortcut
    lda r_wp,x
    clc
    adc #CUT_AHEAD
    cmp T_GATEA
    bcc .no
    lda r_wp,x
    cmp T_GATEB
    bcs .no
    lda r_fin,x
    beq .at
.no
    lda #CUT_NO
    sta r_cut,x
    rts
.at
    lda r_cut,x
    bne .chosen
    ldy #CUT_STAY
    lda M_RND               ; nearly always, if the gate allows
    cmp #240
    bcs .ch
    lda gate_open
    bne .isopen
    lda gate_t+1
    bne .ch
    lda gate_t
    cmp #30
    bcs .ch
    bcc .in
.isopen
    lda gate_t+1
    bne .in
    lda gate_t
    cmp #55
    bcc .ch
.in
    ldy #CUT_IN
.ch
    tya
    sta r_cut,x
.chosen
    cmp #CUT_STAY
    beq .r
    cmp #CUT_OUT
    beq .out
    lda #1
    sta aim
    ; in the gateway?
    lda car_xh,x
    sec
    sbc T_GATEX
    sec
    sbc #1
    cmp #14
    bcs .notyet
    lda car_yh,x
    sec
    sbc T_GATEY
    clc
    adc #5
    cmp #14
    bcs .notyet
    lda #CUT_OUT
    sta r_cut,x
    bne .out
.notyet
    lda r_wp,x
    clc
    adc #2
    cmp T_GATEA
    bcc .r                  ; not at the turn: along the line
    lda gate_open
    bne .go
    lda #CUT_STAY           ; missed it
    sta r_cut,x
    rts
.go
    lda #$80
    sta aim
    lda T_GATEX
    clc
    adc #8
    sta ax_+1
    lda T_GATEY
    clc
    adc #2
    sta ay_+1
    rts
.out
    lda #$80
    sta aim
    ldy T_GATEB
    lda T_PXL,y
    sta ax_
    lda T_PXH,y
    sta ax_+1
    lda T_PYL,y
    sta ay_
    lda T_PYH,y
    sta ay_+1
.r
    rts
