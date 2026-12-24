; ===========================================================================
; Screens of text: 25 rows of 40 in RAM. All of this is in the seventh switched
; bank, which text_bank (screens.asm) brings in; nothing here can see a track.
; ===========================================================================
    SUBROUTINE
text_enter
    jsr blank
    ldx #0
    txa
.c
    sta MENUTXT,x
    sta MENUTXT+$100,x
    sta MENUTXT+$200,x
    sta MENUTXT+$300,x
    inx
    bne .c
    ; a display list a row
    AT MENUDL
    lda #<MENUTXT
    sta tp
    lda #>MENUTXT
    sta tp+1
    ldx #0                  ; the DLL as it goes: three blank zones first
.b
    lda dll_text,x
    sta dll_a,x
    inx
    cpx #9
    bne .b
    lda #25
    sta t7
.row
    lda #7
    sta dll_a,x
    inx
    lda dst+1
    sta dll_a,x
    inx
    lda dst
    sta dll_a,x
    inx
    ldy #0
    jsr .half
    jsr .half
    lda #0
    sta (dst),y
    iny
    sta (dst),y
    iny
    tya
    jsr adv
    dec t7
    bne .row
    ldy #0
.e
    lda dll_text+9,y
    sta dll_a,x
    inx
    iny
    cpy #12
    bne .e
    lda #<dll_a
    sta dll_next
    lda #>dll_a
    sta dll_next+1
    lda #0
    sta pal_bg
    ldx #11
.p
    lda pal_text,x
    sta pal,x
    dex
    bpl .p
    rts
.half
    lda tp
    sta (dst),y
    iny
    lda #$60
    sta (dst),y
    iny
    lda tp+1
    sta (dst),y
    iny
    lda #(-20)&31
    sta (dst),y
    iny
    lda #0
    cpy #5
    bcc .h
    lda #80
.h
    sta (dst),y
    iny
    lda tp
    clc
    adc #20
    sta tp
    bcc .hr
    inc tp+1
.hr
    rts

dll_text
    .byte $07,>emptydl,<emptydl     ; (three DLIs, as the race's screen has)
    .byte $07,>emptydl,<emptydl
    .byte $82,>emptydl,<emptydl
    .byte $87,>emptydl,<emptydl
    .byte $8F,>emptydl,<emptydl
    .byte $0F,>emptydl,<emptydl
    .byte $0F,>emptydl,<emptydl
pal_text
    .byte $0F,$1C,$C9               ; 0: white, yellow, green
    .byte $08,$9A,$36               ; 1: grey, cyan, red
    .byte $9C,$1C,$C9               ; 2: the line chosen
    .byte $36,$0F,$1C

; row_pal: row X in palette A
    SUBROUTINE
row_pal
    asl
    asl
    asl
    asl
    asl
    ora #(-20)&31
    pha
    lda #0
    sta tp+1
    txa                     ; x 12
    asl
    sta tp
    txa
    adc tp                  ; x 3
    asl
    asl
    rol tp+1
    clc
    adc #<MENUDL
    sta tp
    lda tp+1
    adc #>MENUDL
    sta tp+1
    pla
    ldy #3
    sta (tp),y
    ldy #8
    sta (tp),y
    rts

; ---------------------------------------------------------------------------
; the results
    SUBROUTINE
result_enter
    jsr text_enter
    lda #ST_RESULT
    jsr set_state
    ; the prize, and the points: half on EASY, double on EXPERT
    ldx r_place
    lda prizes-1,x
    sta prize
    clc
    adc wrenches
    cmp #100
    bcc .w
    lda #99
.w
    sta wrenches
    lda finals-1,x
    ldy level
    bne .l1
    lsr
.l1
    cpy #2
    bne .l2
    asl
.l2
    jsr points
    ; a record? The quickest race that's been won here
    lda #0
    sta record
    lda r_place
    cmp #1
    bne .nr
    ldx track
    lda rec_l,x
    ora rec_h,x
    beq .rec
    lda r_timel
    cmp rec_l,x
    lda r_timeh
    sbc rec_h,x
    bcs .nr
.rec
    lda r_timel
    sta rec_l,x
    lda r_timeh
    sta rec_h,x
    inc record
    lda #50
    jsr points
.nr
    MAT 2,15
    INK INK2
    ldx track
    jsr track_name
    MAT 4,12
    INK INK3
    ldx r_place
    lda msg_lo+MSG_WIN-1,x
    ldy msg_hi+MSG_WIN-1,x
    jsr print
    ; the field, by place
    ldx #NCAR-1
.car
    stx cur
    ldy r_place,x
    lda rowlo-1,y
    sta dst
    lda rowhi-1,y
    sta dst+1
    lda #INK1
    cpx #0
    bne .i
    lda #INK2
.i
    sta ink
    lda r_place,x
    jsr place
    lda #3
    jsr adv
    ldx cur
    lda dr_lo,x
    ldy dr_hi,x
    jsr print
    ldx cur
    lda r_fin,x
    beq .out
    lda r_timel,x
    sta t0
    lda r_timeh,x
    sta t1
    jsr time
    jmp .nx
.out
    TXT s_racing
.nx
    ldx cur
    dex
    bpl .car
    INK INK1
    MAT 16,8
    TXT s_best
    MAT 16,23
    lda r_bestl
    sta t0
    lda r_besth
    sta t1
    jsr time
    MAT 18,8
    lda record
    beq .orec
    INK INK2
    TXT s_record
    jmp .nrec
.orec
    ldx track               ; the time to beat
    lda rec_l,x
    ora rec_h,x
    beq .nrec
    TXT s_rec
    MAT 18,23
    ldx track
    lda rec_l,x
    sta t0
    lda rec_h,x
    sta t1
    jsr time
.nrec
    INK INK1
    MAT 20,8
    TXT s_prize
    MAT 20,23
    INK INK2
.pz
    lda #"&"
    jsr putc
    dec prize
    bne .pz
    INK INK1
    MAT 22,8
    TXT s_score
    MAT 22,23
    INK INK2
    lda score
    sta t0
    lda score+1
    sta t1
    jsr tens
    INK INK3
    MAT 24,15
    TXT s_fire
    lda record
    beq .ns
    jsr save_store
.ns
    jmp show

prizes  .byte 4,2,1,1
finals  .byte 100,50,25,10
rowlo   .byte <[MENUTXT+7*40+8],<[MENUTXT+9*40+8],<[MENUTXT+11*40+8],<[MENUTXT+13*40+8]
rowhi   .byte >[MENUTXT+7*40+8],>[MENUTXT+9*40+8],>[MENUTXT+11*40+8],>[MENUTXT+13*40+8]
d0 .byte "YOU       ",0
d1 .byte "BLUE BOLT ",0
d2 .byte "GOLD RUSH ",0
d3 .byte "VIPER     ",0
dr_lo .byte <d0,<d1,<d2,<d3
dr_hi .byte >d0,>d1,>d2,>d3
s_racing .byte "RACING",0
s_best  .byte "BEST LAP",0
s_rec   .byte "RECORD",0
s_record .byte "TRACK RECORD!  +500",0
s_prize .byte "PRIZE",0
s_score .byte "SCORE",0

    SUBROUTINE
result_step
    lda joyhit
    and #J_B1
    bne .go
.r
    rts
.go
    lda st_t+1              ; not a press meant for the race
    bne .ok
    lda st_t
    cmp #20
    bcc .r
.ok
    lda r_place
    cmp #1
    bne .lost
    inc wins
    inc track
    lda track
    cmp #NTRACKS
    bcc .n
    lda #0                  ; round again, against faster cars
    sta track
    lda round
    cmp #99
    bcs .rm
    inc round
.rm
    lda #250
    jsr points
.n
    jsr save_store
    jmp shop_enter
.lost
    jsr save_store
    lda credits             ; none in reserve: that was the last
    beq .over
    dec credits
    jmp shop_enter
.over
    jmp over_enter

; ---------------------------------------------------------------------------
; the garage
SHOP_CASH = 4
SHOP_RACE = 5
SHOP_ROW = 7                ; and every other row
    SUBROUTINE
shop_enter
    jsr text_enter
    lda #ST_SHOP
    jsr set_state
    INK INK1
    MAT 2,15
    TXT s_garage
    lda #1
    ldx #22
    jsr row_pal
    lda #1
    ldx #24
    jsr row_pal
    INK INK1
    MAT 22,4
    TXT s_next
    INK INK2
    MAT 22,14
    ldx track
    jsr track_name
    INK INK1
    MAT 24,4
    TXT s_rec
    INK INK2
    MAT 24,14
    ldx track
    lda rec_l,x
    sta t0
    lda rec_h,x
    sta t1
    ora t0
    beq .none
    jsr time
    jmp .cr
.none
    TXT s_noneyet
.cr
    MAT 24,31
    jsr hearts
    lda #SHOP_RACE
    ldx wrenches
    cpx #2
    bcc .cu
    lda #0
.cu
    sta cursor
    jsr shop_draw
    lda #MUS_GARAGE
    jsr mus_play
    jmp show

s_garage .byte "THE GARAGE",0
s_next  .byte "NEXT",0
s_noneyet .byte "NONE YET",0
u0 .byte "ENGINE",0
u1 .byte "GEARBOX",0
u2 .byte "TYRES",0
u3 .byte "TURBO",0
u4 .byte "CASH IN",0
u5 .byte "RACE!",0
up_lo .byte <u0,<u1,<u2,<u3,<u4,<u5
up_hi .byte >u0,>u1,>u2,>u3,>u4,>u5
h0 .byte "      MORE TOP SPEED      ",0
h1 .byte " QUICKER START AND EXITS  ",0
h2 .byte " TURN TIGHTER, SKID LESS  ",0
h3 .byte "   LONGER, STRONGER DRS   ",0
h4 .byte "    WRENCHES FOR POINTS   ",0
h5 .byte "      ON TO THE GRID      ",0
hp_lo .byte <h0,<h1,<h2,<h3,<h4,<h5
hp_hi .byte >h0,>h1,>h2,>h3,>h4,>h5
s_max .byte "MAX",0
s_pts .byte " PTS",0
SR SET 0
shop_lo
    REPEAT 6
    .byte <[MENUTXT+[SHOP_ROW+2*SR]*40+4]
SR SET SR+1
    REPEND
SR SET 0
shop_hi
    REPEAT 6
    .byte >[MENUTXT+[SHOP_ROW+2*SR]*40+4]
SR SET SR+1
    REPEND

    SUBROUTINE
upgrade_cost                ; X: to A; 0 when it's at the top
    lda ups,x
    cmp #4
    bcs .top
    asl
    adc #2
    rts
.top
    lda #0
    rts

; cash_count: how many wrenches go next, to A: five, or the rest
    SUBROUTINE
cash_count
    lda wrenches
    cmp #5
    bcc .r
    lda ups
    clc
    adc ups+1
    adc ups+2
    adc ups+3
    cmp #16                 ; nothing left to buy: all of them
    lda wrenches
    bcs .r
    lda #5
.r
    cmp #0                  ; for the caller: Z if there's nothing to cash in
    rts

    SUBROUTINE
shop_draw
    INK INK1
    MAT 4,4
    TXT s_score
    INK INK2
    MAT 4,10
    lda score
    sta t0
    lda score+1
    sta t1
    jsr tens
    MAT 4,31
    lda #"&"
    jsr putc
    lda wrenches
    jsr num2
    ldx #SHOP_RACE
.row
    stx cur
    lda #0
    cpx cursor
    bne .np
    lda #2
.np
    pha
    txa
    asl
    clc
    adc #SHOP_ROW
    tax
    pla
    jsr row_pal
    ldx cur
    lda shop_lo,x
    sta dst
    lda shop_hi,x
    sta dst+1
    ldy #31
    lda #0
.cl
    sta (dst),y
    dey
    bpl .cl
    INK INK2
    ldx cur
    lda #32
    cpx cursor
    bne .nc
    lda #">"
.nc
    jsr putc
    lda #1
    jsr adv
    INK INK1
    ldx cur
    cpx #SHOP_RACE
    bne .nm
    lda #INK3
    sta ink
.nm
    lda up_lo,x
    ldy up_hi,x
    jsr print
    ldx cur
    cpx #SHOP_CASH
    bcc .up
    beq .cash
    jmp .next
.cash
    jsr cash_count
    bne *+5
    jmp .next
    sta prize
    lda shop_lo+SHOP_CASH
    clc
    adc #13
    sta dst
    lda shop_hi+SHOP_CASH
    adc #0
    sta dst+1
    INK INK2
    lda #"&"
    jsr putc
    lda prize
    jsr num2
    lda #3
    jsr adv
    INK INK3
    lda prize               ; 20 tens each
    sta M_A
    lda #20
    sta M_B
    lda #0
    sta M_A+1
    sta M_B+1
    lda M_P
    sta t0
    lda M_P+1
    sta t1
    jsr tens
    TXT s_pts
    jmp .next
.up
    lda shop_lo,x
    clc
    adc #13
    sta dst
    lda shop_hi,x
    adc #0
    sta dst+1
    ldy #0
.pip
    tya
    ldx cur
    cmp ups,x
    lda #"#"-32+INK3
    bcc .full
    lda #"@"-32
.full
    pha
    tya
    asl
    tay
    pla
    sta (dst),y
    tya
    lsr
    tay
    iny
    cpy #4
    bne .pip
    lda #12
    jsr adv
    INK INK2
    ldx cur
    jsr upgrade_cost
    beq .max
    jsr num2
    jmp .next
.max
    INK INK3
    TXT s_max
.next
    ldx cur
    dex
    bmi .help
    jmp .row
.help
    INK INK1
    MAT 20,7
    ldx cursor
    lda hp_lo,x
    ldy hp_hi,x
    jmp print

    SUBROUTINE
shop_step
    lda joyhit
    and #J_UP|J_DOWN
    beq .nm
    ldx cursor
    and #J_UP
    beq .dn
    dex
    bpl .set
    ldx #SHOP_RACE
    bne .set
.dn
    inx
    cpx #SHOP_RACE+1
    bcc .set
    ldx #0
.set
    stx cursor
    jsr shop_draw
    lda #SFX_MOVE
    jmp sfx
.nm
    lda joyhit
    and #J_B1
    beq .r
    ldx cursor
    cpx #SHOP_RACE
    bne .buy
    jmp race_start
.buy
    cpx #SHOP_CASH
    beq .cash
    jsr upgrade_cost
    beq .no
    sta t0
    lda wrenches
    cmp t0
    bcc .no
    sbc t0
    sta wrenches
    inc ups,x
.yes
    jsr shop_draw
    lda #SFX_BUY
    jmp sfx
.no
    lda #SFX_DENY
    jmp sfx
.cash
    jsr cash_count
    beq .no
    sta t7
    lda wrenches
    sec
    sbc t7
    sta wrenches
.pt
    lda #20
    jsr points
    dec t7
    bne .pt
    beq .yes
.r
    rts

; ---------------------------------------------------------------------------
; that was the last try
    SUBROUTINE
over_enter
    jsr text_enter
    lda #ST_OVER
    jsr set_state
    lda #MUS_OVER
    jsr mus_play
    lda #0
    sta cursor
    lda #"A"
    sta initials
    sta initials+1
    sta initials+2
    ; where it comes in the table, or 6
    ldx #0
.p
    lda hs_score,x
    cmp score
    lda hs_score+6,x
    sbc score+1
    bcc .here
    inx
    cpx #6
    bne .p
.here
    stx hs_place
    INK INK2
    MAT 6,15
    TXT s_over
    INK INK1
    MAT 9,11
    TXT s_score
    MAT 9,23
    lda score
    sta t0
    lda score+1
    sta t1
    jsr tens
    MAT 11,11
    TXT s_won
    MAT 11,27
    lda wins
    jsr num2
    lda hs_place
    cmp #6
    bcs .no
    INK INK3
    MAT 15,6
    TXT s_high
    jsr over_draw
    jmp show
.no
    INK INK1
    MAT 18,15
    TXT s_fire
    jmp show

s_over  .byte "GAME OVER",0
s_won   .byte "RACES WON",0
s_high  .byte "A HIGH SCORE! YOUR INITIALS:",0

    SUBROUTINE
over_draw
    MAT 18,17
    ldx #0
.c
    stx t7
    lda #INK1
    cpx cursor
    bne .i
    lda #INK2
.i
    sta ink
    lda initials,x
    jsr putc
    lda #1
    jsr adv
    ldx t7
    inx
    cpx #3
    bne .c
    rts

    SUBROUTINE
over_step
    lda hs_place
    cmp #6
    bcc .name
    lda joyhit
    and #J_B1
    beq .r
    jmp scores_enter
.name
    ldx cursor
    lda joyhit
    and #J_UP|J_RIGHT
    beq .n1
    inc initials,x
    lda initials,x
    cmp #"Z"+1
    bcc .ch
    lda #"A"
    sta initials,x
    bne .ch
.n1
    lda joyhit
    and #J_DOWN|J_LEFT
    beq .n2
    dec initials,x
    lda initials,x
    cmp #"A"
    bcs .ch
    lda #"Z"
    sta initials,x
.ch
    lda #SFX_MOVE
    jsr sfx
    jmp over_draw
.n2
    lda joyhit
    and #J_B2
    beq .n3
    cpx #0
    beq .r
    dec cursor
    jmp over_draw
.n3
    lda joyhit
    and #J_B1
    beq .r
    inc cursor
    lda cursor
    cmp #3
    bne .ch
    jsr score_insert
    jsr save_store
    jmp scores_enter
.r
    rts

; score_insert: yours at hs_place, the rest down one
    SUBROUTINE
score_insert
    ldx #4
.d
    cpx hs_place
    bmi .in
    lda hs_score,x
    sta hs_score+1,x
    lda hs_score+6,x
    sta hs_score+7,x
    lda hs_wins,x
    sta hs_wins+1,x
    lda hs_name,x
    sta hs_name+1,x
    lda hs_name+6,x
    sta hs_name+7,x
    lda hs_name+12,x
    sta hs_name+13,x
    dex
    bpl .d
.in
    ldx hs_place
    lda score
    sta hs_score,x
    lda score+1
    sta hs_score+6,x
    lda wins
    sta hs_wins,x
    lda initials
    sta hs_name,x
    lda initials+1
    sta hs_name+6,x
    lda initials+2
    sta hs_name+12,x
    rts

; ---------------------------------------------------------------------------
    SUBROUTINE
scores_enter
    jsr text_enter
    lda #ST_SCORES
    jsr set_state
    INK INK3
    MAT 2,14
    TXT s_drivers
    MAT 16,13
    TXT s_records
    ldx #0
.s
    stx cur
    lda hsr_lo,x
    sta dst
    lda hsr_hi,x
    sta dst+1
    lda #INK1
    cpx hs_place
    bne .i
    lda #INK2
.i
    sta ink
    inx
    txa
    jsr digit
    lda #2
    jsr adv
    ldx cur
    lda hs_name,x
    jsr putc
    ldx cur
    lda hs_name+6,x
    jsr putc
    ldx cur
    lda hs_name+12,x
    jsr putc
    lda #3
    jsr adv
    ldx cur
    lda hs_score,x
    sta t0
    lda hs_score+6,x
    sta t1
    jsr tens
    lda #3
    jsr adv
    ldx cur
    lda hs_wins,x
    jsr num2
    TXT s_wonw
    ; and a track's record
    INK INK1
    ldx cur
    lda hst_lo,x
    sta dst
    lda hst_hi,x
    sta dst+1
    jsr track_name
    ldx cur
    lda hst_lo,x
    clc
    adc #11
    sta dst
    lda hst_hi,x
    adc #0
    sta dst+1
    lda rec_l,x
    sta t0
    lda rec_h,x
    sta t1
    ora t0
    beq .none
    INK INK2
    jsr time
    jmp .n
.none
    TXT s_notime
.n
    ldx cur
    inx
    cpx #6
    beq .done
    jmp .s
.done
    lda #0
    sta cursor              ; 1: asking whether to clear them
    jsr scores_foot
    jmp show

; scores_foot: the last line: how to clear the records, if there are any
    SUBROUTINE
scores_foot
    INK INK1
    MAT 24,5
    lda cursor
    bne .ask
    jsr any_record
    beq .r
    TXT s_clear
.r
    rts
.ask
    INK INK2
    TXT s_sure
    rts

; any_record: Z if there are none
    SUBROUTINE
any_record
    ldx #11
    lda #0
.l
    ora rec_l,x
    dex
    bpl .l
    cmp #0
    rts

s_clear .byte "BUTTON 2: CLEAR TRACK RECORDS ",0
s_sure  .byte "CLEAR THEM?  UP: YES  FIRE: NO",0
s_drivers .byte "BEST DRIVERS",0
s_records .byte "TRACK RECORDS",0
s_wonw  .byte " WON",0
s_notime .byte "-:--.--",0
SR SET 0
hsr_lo
    REPEAT 6
    .byte <[MENUTXT+[4+2*SR]*40+8]
SR SET SR+1
    REPEND
SR SET 0
hsr_hi
    REPEAT 6
    .byte >[MENUTXT+[4+2*SR]*40+8]
SR SET SR+1
    REPEND
SR SET 0
hst_lo
    REPEAT 6
    .byte <[MENUTXT+[18+2*[SR % 3]]*40+1+21*[SR/3]]
SR SET SR+1
    REPEND
SR SET 0
hst_hi
    REPEAT 6
    .byte >[MENUTXT+[18+2*[SR % 3]]*40+1+21*[SR/3]]
SR SET SR+1
    REPEND

    SUBROUTINE
scores_step
    lda cursor
    bne .asked
    lda joyhit
    and #J_B2
    beq .nb2
    jsr any_record
    beq .nb2
    inc cursor
.foot
    lda #0                  ; and time to think
    sta st_t
    sta st_t+1
    jsr scores_foot
    lda #SFX_MOVE
    jmp sfx
.asked
    lda joyhit
    and #J_B1
    beq .nb1
    dec cursor
    beq .foot
.nb1
    lda joyhit
    and #J_UP
    beq .time
    ldx #11
    lda #0
.z
    sta rec_l,x
    dex
    bpl .z
    jsr save_store
    jmp scores_enter
.nb2
    lda joyhit
    and #J_B1
    bne .go
.time
    lda st_t+1
    cmp #3
    bcs .go
    rts
.go
    jmp title_enter

