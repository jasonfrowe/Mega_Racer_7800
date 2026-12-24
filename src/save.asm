; ===========================================================================
; What's kept on a SaveKey, or an AtariVox, in the second port: the high scores,
; the track records and the level. Without one they last until the power goes off.
;
; 53 bytes at SV_ADDR, inside one 64-byte page of the EEPROM: "M2", the scores,
; the records, a spare byte, the level, and a checksum. (Cosmic Arc II has
; $7400-$79FF, Sheepdog 7800 $7A00-$7A3F.) "MR" is an older version's: the spare byte was
; the tracks reached, and its records were laps, not races, so they aren't used.
;
;   save_init   at the start: what was kept, or else what the game comes with
;   save_store  keeps it: 2 or 3 frames. Only between screens
; ===========================================================================

SV_ADDR = $7A40
SV_LEN  = 53
SV_HS   = 36                ; hs_score, hs_name, hs_wins, as they are in RAM
SV_REC  = 12                ; rec_l, rec_h

    include "i2c7800.inc"   ; Alex Herbert's AtariVox driver, for the 7800 by Mike Saarna

    SUBROUTINE
    I2C_SUBS sk_scr

    SUBROUTINE
save_init
    ; what the game comes with
    lda #1
    sta level
    ldx #5
.h
    lda hs0_l,x
    sta hs_score,x
    lda hs0_h,x
    sta hs_score+6,x
    lda hs0_a,x
    sta hs_name,x
    lda hs0_b,x
    sta hs_name+6,x
    lda hs0_c,x
    sta hs_name+12,x
    lda hs0_w,x
    sta hs_wins,x
    dex
    bpl .h
    ; what was kept
    jsr sk_addr
    bcs .none
    jsr i2c_stopwrite
    jsr i2c_startread
    bcs .none
    ldx #0
.rd
    jsr i2c_rxbyte          ; (it uses Y)
    sta sv_buf,x
    inx
    cpx #SV_LEN
    bne .rd
    jsr i2c_stopread
    lda sv_buf
    cmp #"M"
    bne .r
    lda sv_buf+1
    cmp #"2"
    beq .ours
    cmp #"R"
    bne .r
.ours
    jsr sv_sum
    cmp sv_buf+SV_LEN-1
    bne .r
    ldy sv_buf+3+SV_HS+SV_REC
    cpy #3
    bcs .r
    sty level
    lda sv_buf+1
    cmp #"2"
    beq .new
    ldx #SV_REC-1
    lda #0
.old
    sta sv_buf+2+SV_HS,x
    dex
    bpl .old
.new
    ldx #SV_HS-1
.s
    lda sv_buf+2,x
    sta hs_score,x
    dex
    bpl .s
    ldx #SV_REC-1
.b
    lda sv_buf+2+SV_HS,x
    sta rec_l,x
    dex
    bpl .b
.r
    rts
.none
    jmp i2c_stopwrite

hs0_l .byte <1200,<1000,<800,<600,<400,<200
hs0_h .byte >1200,>1000,>800,>600,>400,>200
hs0_a .byte "RAZVGO"
hs0_b .byte "PCIEAI"
hs0_c .byte "MEPESL"
hs0_w .byte 6,5,4,3,2,1

    SUBROUTINE
save_store
    lda #"M"
    sta sv_buf
    lda #"2"
    sta sv_buf+1
    ldx #SV_HS-1
.s
    lda hs_score,x
    sta sv_buf+2,x
    dex
    bpl .s
    ldx #SV_REC-1
.b
    lda rec_l,x
    sta sv_buf+2+SV_HS,x
    dex
    bpl .b
    lda #NTRACKS
    sta sv_buf+2+SV_HS+SV_REC
    lda level
    sta sv_buf+3+SV_HS+SV_REC
    jsr sv_sum
    sta sv_buf+SV_LEN-1
    jsr sk_addr
    bcs .done
    ldx #0
.wr
    lda sv_buf,x
    jsr i2c_txbyte
    inx
    cpx #SV_LEN
    bne .wr
    jsr i2c_stopwrite
    ldx #0                  ; it doesn't answer until it's written: 5 ms at most
.poll
    jsr i2c_startwrite
    bcc .done
    jsr i2c_stopwrite
    dex
    bne .poll
.done
    jmp i2c_stopwrite

; sk_addr: starts a write at SV_ADDR. Carry set: there's no SaveKey
    SUBROUTINE
sk_addr
    jsr i2c_startwrite
    bcs .r
    lda #>SV_ADDR
    jsr i2c_txbyte
    lda #<SV_ADDR
    jsr i2c_txbyte
    clc
.r
    rts

; sv_sum: A = the sum of all but the last byte, changed so that a blank one is wrong
    SUBROUTINE
sv_sum
    lda #0
    ldx #SV_LEN-2
.l
    clc
    adc sv_buf,x
    dex
    bpl .l
    eor #$A5
    rts
