; ===========================================================================
; Text. The font is 3 x 7 in cells of 4 x 8, ASCII 32-95; a code's top bits are its
; ink: 0, 64, 128 for the palette's colours 1-3. Some signs are pictures: & a
; wrench, $% a try in reserve, [] a used one, # and @ a full and an empty pip.
; Text goes to (dst), which moves along.
; ===========================================================================

INK1 = 0
INK2 = 64
INK3 = 128
BARCH = 192

    MAC AT                  ; {1} an address
    lda #<[{1}]
    sta dst
    lda #>[{1}]
    sta dst+1
    ENDM
    MAC MAT                 ; row, column of a screen of text
    AT MENUTXT+[{1}]*40+[{2}]
    ENDM
    MAC INK
    lda #{1}
    sta ink
    ENDM
    MAC TXT                 ; a string's label
    lda #<{1}
    ldy #>{1}
    jsr print
    ENDM

    SUBROUTINE
print                       ; the string at A, Y, ended by a 0
    sta sp
    sty sp+1
    ldy #0
.c
    lda (sp),y
    beq .end
    sec
    sbc #32
    ora ink
    sta (dst),y
    iny
    bne .c
.end
    tya
adv
    clc
    adc dst
    sta dst
    bcc .r
    inc dst+1
.r
    rts

putc                        ; the character A
    sec
    sbc #32
putraw
    ora ink
    ldy #0
    sta (dst),y
    lda #1
    bne adv

; digit: A, 0-9
    SUBROUTINE
digit
    clc
    adc #16
    jmp putraw

; num2: A, 0-99, in two digits
    SUBROUTINE
num2
    ldy #0
.t
    cmp #10
    bcc .u
    sbc #10
    iny
    bne .t
.u
    pha
    tya
    jsr digit
    pla
    jmp digit

; num3: t0, t1 to 999, spaces for leading noughts
    SUBROUTINE
num3
    ldx #100
    jsr div16
    lda t0
    beq .s
    jsr digit
    jmp .r
.s
    lda #32
    jsr putc
    lda t2
    cmp #10
    bcs .r
    lda #32
    jsr putc
    lda t2
    jmp digit
.r
    lda t2
    jmp num2

; div16: t0, t1 / X: the answer in t0, t1, what's left in t2
    SUBROUTINE
div16
    lda t0
    sta M_N
    lda t1
    sta M_N+1
    lda #0
    sta M_N+2
    sta M_N+3
    sta M_D+1
    stx M_D
    lda M_Q
    sta t0
    lda M_Q+1
    sta t1
    lda M_R
    sta t2
    rts

; time: t0, t1 frames, as 0:00.00
    SUBROUTINE
time
    ldx #60
    jsr div16
    lda t2                  ; frames to hundredths: x 5 / 3
    sta M_A
    lda #0
    sta M_A+1               ; (x 427 / 256)
    lda #<427
    sta M_B
    lda #>427
    sta M_B+1
    lda M_P+1
    pha
    ldx #60
    jsr div16
    lda t0
    jsr digit
    lda #":"
    jsr putc
    lda t2
    jsr num2
    lda #"."
    jsr putc
    pla
    jmp num2

; tens: t0, t1 and a 0 after it, six wide
    SUBROUTINE
tens
    ldx #4
.d
    stx t7
    ldx #10
    jsr div16
    ldx t7
    lda t2
    sta digits,x
    dex
    bpl .d
    ldx #0
    ldy #0                  ; nothing yet but noughts
.p
    lda digits,x
    bne .some
    cpy #0
    bne .some
    lda #32-32
    beq .put
.some
    ldy #1
    clc
    adc #16
.put
    sty t6
    stx t7
    jsr putraw
    ldx t7
    ldy t6
    inx
    cpx #5
    bne .p
    lda #16
    jmp putraw

; ---------------------------------------------------------------------------
    SUBROUTINE
hud_clear
    ldx #79
    lda #0
.c
    sta hudtext,x
    dex
    bpl .c
    rts

    SUBROUTINE
line2_clear
    ldx #39
    lda #0
.c
    sta hudtext+40,x
    dex
    bpl .c
    rts

; hud_start: what doesn't change
    SUBROUTINE
hud_start
    jsr hud_clear
    lda #$FF
    sta hudscore+1
    INK INK1
    AT hudtext+1
    TXT s_lap
    AT hudtext+6
    lda #"/"
    jsr putc
    lda T_LAPS
    jsr digit
    INK INK2
    AT hudtext+24
    lda #"&"
    jsr putc
hud_line2
    jsr line2_clear
    INK INK1
    AT hudtext+41
    TXT s_drs
    AT hudtext+76
    TXT s_mph
    rts

s_lap .byte "LAP",0
s_drs .byte "DRS",0
s_mph .byte "MPH",0

; hud_step: a part every other frame
    SUBROUTINE
hud_step
    lda msg_t
    beq .nomsg
    dec msg_t
    bne .nomsg
    jsr hud_line2
.nomsg
    inc hudturn
    lda hudturn
    lsr
    bcs .r
    and #3
    beq .clock
    cmp #1
    beq .lap
    cmp #2
    beq .drsj
    jmp .rest
.r
    rts
.drsj
    jmp .drs
.clock
    INK INK1
    AT hudtext+10
    lda clock
    sta t0
    lda clock+1
    sta t1
    jmp time
.lap
    INK INK1
    lda r_lap
    bmi .l1
    bne .l2
.l1
    lda #1
.l2
    cmp T_LAPS
    bcc .l3
    lda #INK2               ; the last
    sta ink
    lda T_LAPS
.l3
    pha
    AT hudtext+5
    pla
    jsr digit
    INK INK2
    AT hudtext+19
    lda r_place
    jmp place
.drs
    lda msg_t
    beq .d0
    rts
.d0
    ; the bar: 40 pixels for 240
    lda drs_timer
    bne .open
    lda drs_charge
    sta M_A
    lda #43
    bne .bar
.open
    sta M_A
    lda #60
.bar
    sta M_B
    lda #0
    sta M_A+1
    sta M_B+1
    lda M_P+1
    cmp #41
    bcc .b1
    lda #40
.b1
    ldx #0
.b2
    ldy #4
    cmp #4
    bcs .b3
    tay
.b3
    sty t0
    sec
    sbc t0
    pha
    tya
    clc
    adc #BARCH
    sta hudtext+45,x
    pla
    inx
    cpx #10
    bne .b2
    INK INK2
    AT hudtext+56
    lda drs_timer
    beq .s1
    TXT s_open
    rts
.s1
    lda drs_charge
    cmp #DRS_FULL
    bcc .s2
    lda hudturn
    and #32
    beq .s0
    TXT s_ready
    rts
.s0
    TXT s_none
    rts
.s2
    lda drs_range
    beq .s3
    TXT s_range
    rts
.s3
    INK INK1
    lda r_place
    cmp #1
    bne .s0
    TXT s_lead
    rts
.rest
    lda #0
    sta ink
    lda msg_t
    bne .nospeed
    AT hudtext+72           ; as the original has it: a quarter of its speed
    lda car_spl
    sta t0
    lda car_sph
    bpl .sp
    sec
    lda #0
    sbc car_spl
    sta t0
    lda #0
    sbc car_sph
.sp
    ldy #5
.sh
    lsr
    ror t0
    dey
    bne .sh
    sta t1
    jsr num3
.nospeed
    INK INK2
    AT hudtext+25
    lda wrenches
    jsr num2
    AT hudtext+28
    jsr hearts
    lda score               ; (the slowest: only when it's new)
    ldy score+1
    cmp hudscore
    bne .sc
    cpy hudscore+1
    beq .sr
.sc
    sta hudscore
    sta t0
    sty hudscore+1
    sty t1
    INK INK2
    AT hudtext+33
    jmp tens
.sr
    rts

s_open  .byte "OPEN    ",0
s_ready .byte "READY!  ",0
s_none  .byte "        ",0
s_range .byte "IN RANGE",0
s_lead  .byte "LEADING ",0

; hearts: the tries in reserve, at dst. None left: this race is the last
    SUBROUTINE
hearts
    INK INK3
    ldx #0
.h
    lda #"$"
    cpx credits
    bcc .full
    lda #"["
.full
    sta t0
    jsr putc
    ldy t0
    iny                     ; its other half: "%"
    cpy #"$"+1
    beq .half
    iny                     ; or "]"
.half
    tya
    jsr putc
    inx
    cpx #CREDITS
    bne .h
    rts

; place: A = 1-4, as 1ST
    SUBROUTINE
place
    pha
    jsr digit
    pla
    asl
    tax
    lda ordinals-2,x
    pha
    lda ordinals-1,x
    tax
    pla
    stx t0
    jsr putc
    lda t0
    jmp putc
ordinals .byte "STNDRDTH"

; ---------------------------------------------------------------------------
; message: A = which, Y = frames of it, on the second line
MSG_CRASH   = 0
MSG_WRONG   = 1
MSG_FINAL   = 2
MSG_CUT     = 3
MSG_COIN    = 4
MSG_CAN     = 5
MSG_GO      = 6
MSG_PAUSE   = 7
MSG_WIN     = 8
MSG_2ND     = 9
MSG_3RD     = 10
MSG_4TH     = 11
MSG_FIRE    = 12
    SUBROUTINE
message
    tax
    lda autopilot
    bne .r
    sty msg_t
    lda msg_lo,x
    pha
    lda msg_hi,x
    pha
    jsr line2_clear
    INK INK2
    pla
    tay
    pla
    pha
    sta sp
    sty sp+1
    ldy #0                  ; in the middle
.n
    lda (sp),y
    beq .len
    iny
    bne .n
.len
    sty t0
    lda #40
    sec
    sbc t0
    lsr
    clc
    adc #<[hudtext+40]
    sta dst
    lda #>[hudtext+40]
    adc #0
    sta dst+1
    pla
    ldy sp+1
    jmp print
.r
    rts

; msg_lap: LAP and the time t0, t1
    SUBROUTINE
msg_lap
    lda t0
    pha
    lda t1
    pha
    jsr line2_clear
    lda #90
    sta msg_t
    INK INK1
    AT hudtext+54
    TXT s_lap
    INK INK2
    AT hudtext+58
    pla
    sta t1
    pla
    sta t0
    jmp time

m0 .byte "CRASH!",0
m1 .byte "WRONG WAY!",0
m2 .byte "FINAL LAP!",0
m3 .byte "SHORTCUT! +250",0
m4 .byte "+500",0
m5 .byte "DRS CHARGED",0
m6 .byte "GO!",0
m7 .byte "PAUSED - RESET TO QUIT",0
m8 .byte "*** YOU WIN! ***",0
m9 .byte "SECOND - SO CLOSE!",0
m10 .byte "THIRD PLACE",0
m11 .byte "LAST PLACE",0
msg_lo .byte <m0,<m1,<m2,<m3,<m4,<m5,<m6,<m7,<m8,<m9,<m10,<m11,<s_fire
msg_hi .byte >m0,>m1,>m2,>m3,>m4,>m5,>m6,>m7,>m8,>m9,>m10,>m11,>s_fire
