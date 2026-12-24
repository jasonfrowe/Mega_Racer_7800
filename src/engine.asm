; ===========================================================================
; Display engine: the track, scrolling both ways, under a HUD.
;
; Lines: 11 blank (a TV, or the browser's emulator, may not show those), the HUD
; (two rows of 8), 2 blank, the playfield (209), 5 blank. The playfield is 14 zones over rows of 16 lines: zone 1 the last 16-f
; lines of row R0, zones 2-13 whole rows, zone 14 the first f+1 lines of row
; R0+13, where the view's top line is camy = 16 R0 + f. MARIA counts a zone's
; lines down to 0, so zone 1 shows the bottom of its row as it is; zone 14's
; objects point 15-f pages higher.
;
; A frame is built in lists that aren't showing: each zone's list is the row's
; objects that are in view (from the track's bank), then sprites. Most of that is
; the same as two frames ago, when these lists were last built, so they stay with
; their row (a ring of 14: row r is in slot r mod 14) and remember what they hold:
; c_min to c_max is the range of camx in which no more objects come into view (those
; that go out do no harm), and only their x changes; if camx is what it was, not
; even that. Zone 14's are made
; afresh, as its objects point elsewhere.
; The NMI points MARIA at the finished frame in vblank, so nothing tears and a
; frame that's late only leaves the last one up.
; ===========================================================================

SLOT = 85                   ; bytes a list has: 20 objects, and its end

    SUBROUTINE
eng_init
    jsr dll_make
    lda #$FF
    sta zslot
    sta zslot+15
    lda #>$7000
    sta CHARBASE
    lda #<dll_a
    sta dll_next
    lda #>dll_a
    sta dll_next+1
    lda #$0F
    sta pal_hud
    lda #$1C
    sta pal_hud+1
    lda #$36
    sta pal_hud+2
    ldx #14
.cp
    lda pal_cars,x
    sta pal+9,x
    dex
    bpl .cp
    ; the display on, in vblank
.w1
    bit MSTAT
    bmi .w1
.w2
    bit MSTAT
    bpl .w2
    lda #<dll_a
    sta DPPL
    lda #>dll_a
    sta DPPH
    lda #0
    sta nmi_phase
    lda #$40                ; DMA on, one-byte characters, 160A
    sta CTRL
    rts

; dll_make: both of the race's display list lists, showing nothing yet
    SUBROUTINE
dll_make
    ldx #DLL_LEN-1
.d
    lda dll_race,x
    sta dll_a,x
    sta dll_b,x
    dex
    bpl .d
    lda #$FF
    sta d_row
    sta d_row+1
    ldx #27
.s
    sta c_row,x
    sta c_end,x
    dex
    bpl .s
    ldx #23
.h
    lda hud_init,x
    sta huddl,x
    dex
    bpl .h
    lda #0
    sta emptydl
    sta emptydl+1
    ldx #79
.t
    sta hudtext,x
    dex
    bpl .t
    rts

pal_cars                    ; 3: things; 4-7: the cars
    .byte $1A,$0F,$00
    .byte $43,$0F,$00
    .byte $86,$0F,$00
    .byte $19,$0F,$00
    .byte $C8,$0F,$00

dll_race
    .byte $0A,>emptydl,<emptydl
    .byte $07,>huddl,<huddl
    .byte $07,>[huddl+12],<[huddl+12]
    .byte $81,>emptydl,<emptydl     ; a DLI comes as its zone begins
    REPEAT 13
    .byte $4F,>emptydl,<emptydl
    REPEND
    .byte $4F,>emptydl,<emptydl
    .byte $82,>emptydl,<emptydl     ; the bottom. The last DLI must come before line 243
    .byte $8F,>emptydl,<emptydl
    .byte $0F,>emptydl,<emptydl
DLL_LEN = . - dll_race
ZDLL = 4*3                          ; zone 1's entry

hud_init                            ; five-byte headers: characters, 20 each
    .byte <hudtext,$60,>hudtext,$E0|((-20)&31),0
    .byte <[hudtext+20],$60,>[hudtext+20],$E0|((-20)&31),80
    .byte 0,0
    .byte <[hudtext+40],$60,>[hudtext+40],$E0|((-20)&31),0
    .byte <[hudtext+60],$60,>[hudtext+60],$E0|((-20)&31),80
    .byte 0,0

; ---------------------------------------------------------------------------
; bank_track: the track's bank in (A = 0-5). Only while the screen is a black one.
    SUBROUTINE
bank_track
    sta BANKSW
    ldx #8
.p
    lda T_PAL,x
    sta pal,x
    dex
    bpl .p
    lda T_BG
    sta pal_bg
    lda #1
    sta pal_dirty
    rts

; ---------------------------------------------------------------------------
; the lists' places, by slot: three to a page. The first 14 are buffer A's.
SR SET 0
sl_lo
    REPEAT 28
    .byte [[SR % 14] % 3]*SLOT
SR SET SR+1
    REPEND
SR SET 0
sl_hi
    REPEAT 28
    .byte [[SR % 14]/3]+[[SR/14]*>[DLBUF_B-DLBUF_A]]+>DLBUF_A
SR SET SR+1
    REPEND
SR SET 0
slot_of                             ; by row, and 32 + row in buffer B
    REPEAT 64
    .byte [[SR % 32] % 14]+14*[SR/32]
SR SET SR+1
    REPEND

; eng_build: the track in view, into the lists being built
    SUBROUTINE
eng_build
    lda camy
    and #15
    sta pfs
    eor #15
    sta pfshift
    lda camy
    lsr
    lsr
    lsr
    lsr
    sta row0
    ldx dbuf
    beq .a
    ora #32
.a
    sta row                 ; with the buffer
    sec
    sbc #1
    sta zone0               ; + a zone: its row
    lda row0
    asl
    asl
    asl
    eor #$FF
    clc
    adc #1+4
    sta rowk
    lda #0
    sta wyb
    lda #1
    sta zk
.zone
    ldy row
    ldx slot_of,y
    ldy zk
    stx zslot,y
    lda row
    cmp c_row,x
    bne .new
    lda camx
    cmp c_x,x
    beq .same
    cmp c_min,x
    bcc .new
    cmp c_max,x
    bcs .new
    ; the same objects, in other places
    sta c_x,x
    lda c_len,x
    sta zend,x
    beq .next
    tay
    dey
    lda sl_lo,x
    sta tp
    lda sl_hi,x
    sta tp+1
    lda c_last,x
    tax
    sec                     ; (it stays set until one that begins left of the view; the next may be a pixel out)
.mv
    lda T_OX,x
    sbc camx
    sta (tp),y
    dey
    dey
    dey
    dey
    bmi .next
    lda T_OX-1,x
    sbc camx
    sta (tp),y
    dex
    dex
    dey
    dey
    dey
    dey
    bpl .mv
    bmi .next
.new
    ldy row
    lda #0
    jsr zone_new
    jmp .next
.same
    lda c_len,x
    sta zend,x
.next
    inc row
    inc zk
    lda zk
    cmp #14
    bne .zone
    ldy row                 ; zone 14 shows the top of its row
    ldx slot_of,y
    stx zslot+14
    tya
    ora #$40                ; (so that it won't do for another zone)
    cmp c_row,x
    bne .n14
    lda c_x,x
    cmp camx
    bne .n14
    ldy dbuf
    lda pfshift
    cmp d_shift,y
    bne .n14
    lda c_len,x
    sta zend,x
    rts
.n14
    ldy dbuf
    lda pfshift
    sta d_shift,y
    ldy row
    jsr zone_new
    lda row
    ora #$40
    sta c_row,x
    rts

; zone_new: the list of slot X afresh, for row Y, its pictures A pages on
    SUBROUTINE
zone_new
    sta t1
    stx t2
    tya
    sta c_row,x
    and #31
    tay
    lda camx
    sta c_x,x
    lda sl_lo,x
    sta tp
    lda sl_hi,x
    sta tp+1
    lda T_ROW,y
    sta t3
    lda T_ROW+1,y
    sta rend
    lda #0
    sta t4                  ; c_min
    lda #255
    sta t5                  ; c_max
    ldy #0
    ldx t3
    cpx rend
    bne *+5
    jmp .end
    ; the first in view
.find
    lda T_OX,x
    sec
    sbc camx
    bcs .first
    cmp T_ONEG,x            ; begins left of the view: does it reach into it?
    beq .no
    bcs .part
.no
    inx
    cpx rend
    bne .find
    beq .left               ; none
.first
    cmp #160
    bcs .right              ; none: it's past the right edge
.part
    sta t0
.in
    lda T_OLO,x
    sta (tp),y
    iny
    lda T_OPW,x
    sta (tp),y
    iny
    lda T_OHI,x
    clc
    adc t1
    sta (tp),y
    iny
    lda t0
    sta (tp),y
    iny
    inx
    cpx rend
    beq .last
    lda T_OX,x
    sec
    sbc camx
    sta t0
    cmp #160
    bcc .in
.right                      ; X comes in when the view gets there
    lda T_OX,x
    sec
    sbc #159
    sta t5
.last
.left                       ; and the one before the first, when the view gets back to it:
    stx t0
    tya                     ; X - the number in view - 1
    lsr
    lsr
    sta t6
    txa
    sec
    sbc t6
    cmp t3
    beq .end
    tax
    lda T_OX-1,x
    sec
    sbc T_ONEG-1,x          ; its end
    sta t4
    ldx t0
.end
    dex
    txa
    ldx t2
    sta c_last,x
    tya
    sta c_len,x
    sta zend,x
    lda t4
    sta c_min,x
    lda t5
    sta c_max,x
    rts

; eng_finish: ends the lists, and makes the list of them
    SUBROUTINE
eng_finish
    lda #13
    ldy dbuf
    beq .a
    lda #27
.a
    tax
    lda #14
    sta zk
.z
    lda zend,x
    cmp c_end,x             ; it ended there last time too
    beq .nz
    sta c_end,x
    tay
    lda sl_lo,x
    sta tp
    lda sl_hi,x
    sta tp+1
    iny
    lda #0
    sta (tp),y
.nz
    dex
    dec zk
    bne .z

    ldx #0                  ; dll_a, or dll_b
    ldy dbuf
    beq .b
    ldx #dll_b-dll_a
.b
    lda pfshift             ; 16 - f lines
    ora #$40
    sta dll_a+ZDLL,x
    lda pfs                 ; f + 1
    ora #$40
    sta dll_a+ZDLL+39,x
    txa
    clc
    adc #<dll_a
    sta dll_next
    lda #>dll_a
    adc #0
    sta dll_next+1
    lda row0
    cmp d_row,y
    beq .r
    sta d_row,y
    ldy zone0
    iny
    lda #14
    sta zk
.d
    sty row
    lda slot_of,y
    tay
    lda sl_hi,y
    sta dll_a+ZDLL+1,x
    lda sl_lo,y
    sta dll_a+ZDLL+2,x
    inx
    inx
    inx
    ldy row
    iny
    dec zk
    bne .d
.r
    lda dbuf
    eor #1
    sta dbuf
    rts

; ---------------------------------------------------------------------------
; draw_img: image A, of one strip, with its middle at (wx, wy) in the world, in 2 px
;           (and wyb: a line more). spal = palette << 5
; draw_tall: two strips, images A and A + Y, one above the other
; draw_at:  an image of any height, on the screen: wx in 160A pixels, wyl in lines
    SUBROUTINE
draw_img
    tax
    lda wx                  ; its left edge
    sec
    sbc camx
    sec
    sbc img_half,x
    sta sx
    cmp #160                ; clear of the screen, to the side?
    bcc .on
    cmp #256-32
    bcs *+5
    jmp .out
.on
    lda wy                  ; a row is 8 of these, so the scroll doesn't matter
    clc
    adc rowk
    cmp #120
    bcc *+5
    jmp .out
    asl
    ora wyb
    tay
    lda img_lo,x
    sta slo
    lda img_pw,x
    ora spal
    sta spw
    lda img_top,x
    sta itop
    lda img_end,x
    sta iend
    tya

; strip: 16 lines (slo, spw) at sx, its top at line A, 16 being zone 1's
; first: into the zone its top is in, and the next; but not where it has nothing in
; it (itop, iend)
strip
    tay
    and #15
    sta off
    tya
    lsr
    lsr
    lsr
    lsr
    sta zn
    tay
    lda off
    clc
    adc itop
    cmp #16
    bcs .low
    ldx zslot,y
    bmi .low
    lda off
    ora #>SPRITES
    cpy #14
    bne .n
    clc
    adc pfshift
.n
    sta t0
    ldy zend,x
    cpy #SLOT-4
    bcs .low
    lda sl_lo,x
    sta tp
    lda sl_hi,x
    sta tp+1
    lda slo
    sta (tp),y
    iny
    lda spw
    sta (tp),y
    iny
    lda t0
    sta (tp),y
    iny
    lda sx
    sta (tp),y
    iny
    tya
    sta zend,x
.low
    lda off
    clc
    adc iend
    cmp #16
    bcc .out
    ldy zn
    ldx zslot+1,y
    bmi .out
    lda off
    clc
    adc #>SPRITES-16
    cpy #13
    bne .m
    clc
    adc pfshift
.m
    sta t0
    ldy zend,x
    cpy #SLOT-4
    bcs .out
    lda sl_lo,x
    sta tp
    lda sl_hi,x
    sta tp+1
    lda slo
    sta (tp),y
    iny
    lda spw
    sta (tp),y
    iny
    lda t0
    sta (tp),y
    iny
    lda sx
    sta (tp),y
    iny
    tya
    sta zend,x
.out
    rts

    SUBROUTINE
draw_tall
    pha
    sty t1
    lda wy
    sec
    sbc #4
    sta wy
    pla
    pha
    jsr draw_img
    lda wy
    clc
    adc #8
    sta wy
    pla
    clc
    adc t1
    jmp draw_img

    SUBROUTINE
draw_at
    tax
    lda wx
    sec
    sbc img_half,x
    sta sx
    lda img_lo,x
    sta slo
    lda img_pw,x
    ora spal
    sta spw
    lda #0
    sta itop
    lda #15
    sta iend
    lda img_n,x
    sta sn
    lda wyl                 ; from its middle to its top, and 16 on
    clc
    adc img_lift,x
    clc
    adc pfs
    sec
    sbc #16
    sta sy
.strip
    jsr strip
    dec sn
    beq .out
    lda spw                 ; the next strip is as many columns on as it's wide
    ora #$E0
    eor #$FF
    sec
    adc slo
    sta slo
    lda sy
    clc
    adc #16
    sta sy
    bne .strip
.out
    rts

; ---------------------------------------------------------------------------
; camera: the view's corner, for the car watched (X)
    SUBROUTINE
camera
    lda car_xh,x
    sec
    sbc #80
    bcs .x1
    lda #0
.x1
    cmp #95                 ; (95: see .mv)
    bcc .x2
    lda #95
.x2
    sta camx
    lda car_yl,x            ; y in lines: 9 bits
    asl
    lda car_yh,x
    rol
    tay
    lda #0
    rol
    sta t0
    tya
    sec
    sbc #104
    tay
    lda t0
    sbc #0
    bmi .y0
    bne .ymax
    cpy #175
    bcc .y1
.ymax
    ldy #175
.y1
    sty camy
    rts
.y0
    ldy #0
    beq .y1

; the small map, at the bottom left: three strips of the track's graphics
MAPX = 3
MAPY = 156                  ; its top line on the screen
    SUBROUTINE
draw_map
    lda pfs
    clc
    adc #MAPY+16            ; (as strip has it)
    tay
    and #15
    ora #$A0                ; in the track's second block, which has holes either side
    sta t0                  ; its page
    tya
    lsr
    lsr
    lsr
    lsr
    sta zn
    ldy #0
.s
    sty t7
    ldy zn
    ldx zslot,y
    lda t0
    sta t2
    jsr .part
    lda t0                  ; the rest of the strip is in the next zone
    cmp #$A0
    beq .whole
    sbc #16
    sta t0
    inc zn
    ldy zn
    ldx zslot,y
    cpy #14
    bne .nl
    adc pfshift             ; (carry's set)
    sbc #0
.nl
    sta t2
    jsr .part
    lda t0
    clc
    adc #16
    sta t0
    bne .n
.whole
    inc zn
.n
    ldy t7
    iny
    iny
    cpy #6
    bne .s
    rts
.part
    ldy t7
    lda T_MAP+1,y
    sta t1
    lda sl_lo,x
    sta tp
    lda sl_hi,x
    sta tp+1
    ldy zend,x
    cpy #SLOT-4
    bcs .full
    lda t1
    sta (tp),y
    iny
    lda #$40|((-8)&31)      ; palette 2: white, black, the pads' colour
    sta (tp),y
    iny
    lda t2
    sta (tp),y
    iny
    lda #MAPX
    sta (tp),y
    iny
    tya
    sta zend,x
.full
    rts
