; ===========================================================================
; What follows what: the title over a race of its own, the race, its results, the
; garage, the end, the high scores.
; ===========================================================================

ST_TITLE    = 0
ST_COUNT    = 1
ST_RACE     = 2
ST_FIN      = 3
ST_PAUSE    = 4
ST_RESULT   = 5             ; from here on, screens of text
ST_SHOP     = 6
ST_OVER     = 7
ST_SCORES   = 8

J_UP = 1
J_DOWN = 2
J_LEFT = 4
J_RIGHT = 8
J_B1 = 16
J_B2 = 32
J_PAUSE = 64
J_RESET = 128
CREDITS = 2                 ; in reserve: three tries in all
NTRACKS = 6
MAXOIL = 4                  ; a fifth makes Neon Cross late too often

    SUBROUTINE
read_input
    lda joy
    sta joyold
    lda #0
    sta joy
    lda SWCHA               ; right, left, down, up: 0 is pressed
    eor #$FF
    asl
    bcc .r
    ldy #J_RIGHT
    sty joy
.r
    asl
    tax
    bcc .l
    lda joy
    ora #J_LEFT
    sta joy
.l
    txa
    asl
    tax
    bcc .d
    lda joy
    ora #J_DOWN
    sta joy
.d
    txa
    asl
    bcc .u
    lda joy
    ora #J_UP
    sta joy
.u
    lda INPT1
    bpl .b2
    lda joy
    ora #J_B1
    sta joy
.b2
    lda INPT0
    bpl .p
    lda joy
    ora #J_B2
    sta joy
.p
    lda SWCHB
    and #8
    bne .rs
    lda joy
    ora #J_PAUSE
    sta joy
.rs
    lda SWCHB
    and #1
    bne .e
    lda joy
    ora #J_RESET
    sta joy
.e
    lda joyold
    eor #$FF
    and joy
    sta joyhit
    rts

; ---------------------------------------------------------------------------
    SUBROUTINE
game_step
    inc st_t
    bne .t
    inc st_t+1
.t
    lda state
    beq .title
    lda joyhit
    bmi .quit               ; RESET, anywhere but there
    ldx state
    lda step_hi-1,x
    pha
    lda step_lo-1,x
    pha
    rts
.quit
    jmp title_enter
.title
    jmp title_step
step_lo .byte <[count_step-1],<[run_step-1],<[fin_step-1],<[pause_step-1],<[result_step-1],<[shop_step-1],<[over_step-1],<[scores_step-1]
step_hi .byte >[count_step-1],>[run_step-1],>[fin_step-1],>[pause_step-1],>[result_step-1],>[shop_step-1],>[over_step-1],>[scores_step-1]

    SUBROUTINE
set_state                   ; A
    sta state
    lda #0
    sta st_t
    sta st_t+1
    lda #1
    sta state_new
    rts

    SUBROUTINE
game_draw
    lda state
    cmp #ST_RESULT
    bcc .race
    rts
.race
    ldx #0
    lda state
    bne .me
    inx                     ; the title watches a rival
.me
    jsr camera
    jsr eng_build
    jsr items_low
    jsr draw_cars
    jsr items_high
    lda state
    beq .title
    jsr draw_map
    jsr draw_dots
    lda state
    cmp #ST_COUNT
    beq .count
    cmp #ST_RACE
    bne .fin
    lda st_t+1
    bne .fin
    lda st_t
    cmp #60
    bcs .fin
    jsr draw_you
    lda #80
    sta wx
    lda #26                 ; above the road
    sta wyl
    lda #IMG_GO
    jsr draw_at
.fin
    jmp eng_finish
.title
    lda #64                 ; the logo
    sta wx
    lda #56
    sta wyl
    lda #3<<5
    sta spal
    lda #IMG_MEGA
    jsr draw_at
    lda #92
    sta wx
    lda #94
    sta wyl
    lda #4<<5
    sta spal
    lda #IMG_RACER
    jsr draw_at
    jmp eng_finish
.count
    jsr draw_you
    lda #80
    sta wx
    lda #26                 ; above the road
    sta wyl
    lda st_t
    ldx #IMG_N3
    cmp #60
    bcc .c
    ldx #IMG_N2
    cmp #120
    bcc .c
    ldx #IMG_N1
.c
    txa
    jsr draw_at
    jmp eng_finish

; draw_you: which car is yours, until GO! goes. Under it, where every grid is clear.
; Leaves spal as the numbers have it
    SUBROUTINE
draw_you
    lda #3<<5
    sta spal
    lda car_xh
    sta wx
    lda st_t                ; it nods
    lsr
    lsr
    lsr
    and #1
    clc
    adc car_yh
    adc #9
    sta wy
    lda #IMG_YOU
    jmp draw_img

; ---------------------------------------------------------------------------
; blank: a black screen, while the bank and the display lists change under it. No
; DMA, so no NMI either. show: the display again, from dll_next, in vblank.
    SUBROUTINE
blank
.w1                         ; in vblank, or the line on screen is cut
    bit MSTAT
    bpl .w1
    lda #$60
    sta CTRL
    lda #0
    sta BACKGRND
    sta AUDV0
    sta AUDV1
    sta frame_ready
    sta eng_v
    rts

    SUBROUTINE
show
.w1
    bit MSTAT
    bmi .w1
.w2
    bit MSTAT
    bpl .w2
    lda dll_next
    sta DPPL
    lda dll_next+1
    sta DPPH
    lda #0
    sta nmi_phase
    sta frame_ready
    lda #1
    sta pal_dirty
    lda frame
    sta mframe
    lda #$40
    sta CTRL
    rts

; race_enter: track A in, cars on the grid, one frame drawn
    SUBROUTINE
race_enter
    pha
    jsr blank
    pla
    jsr bank_track
    jsr dll_make
    ldx #14
.cp
    lda pal_cars,x
    sta pal+9,x
    dex
    bpl .cp
    jmp race_setup

; ---------------------------------------------------------------------------
; the title
    SUBROUTINE
title_enter
    lda #0
    sta score
    sta score+1
    sta wrenches
    sta ups
    sta ups+1
    sta ups+2
    sta ups+3
    sta wins
    lda #CREDITS
    sta credits
    lda #1
    sta autopilot
    lda demo
    sta track
    jsr race_enter
    ldx demo
    inx
    cpx #NTRACKS
    bcc .d
    ldx #0
.d
    stx demo
    lda #ST_TITLE
    jsr set_state
    jsr game_draw
    jsr title_text
    lda #MUS_TITLE
    jsr mus_play
    jmp show

    SUBROUTINE
title_text
    jsr hud_clear
    INK INK2
    AT hudtext+41
    lda #"<"
    jsr putc
    INK INK1
    ldx ttrack
    jsr track_name
    INK INK2
    AT hudtext+53
    lda #">"
    jsr putc
    INK INK1
    AT hudtext+59
    TXT s_level
    INK INK2
    AT hudtext+65
    ldx level
    lda lv_lo,x
    ldy lv_hi,x
    jsr print
    rts

    SUBROUTINE
track_name                  ; X, at dst
    lda tn_lo,x
    ldy tn_hi,x
    jmp print

s_level .byte "LEVEL",0
l0 .byte "EASY",0
l1 .byte "NORMAL",0
l2 .byte "EXPERT",0
lv_lo .byte <l0,<l1,<l2
lv_hi .byte >l0,>l1,>l2
n0 .byte "MEGA OVAL",0
n1 .byte "DUST DEVIL",0
n2 .byte "DOCKSIDE",0
n3 .byte "FROSTBITE",0
n4 .byte "NEON CROSS",0
n5 .byte "CALDERA",0
tn_lo .byte <n0,<n1,<n2,<n3,<n4,<n5
tn_hi .byte >n0,>n1,>n2,>n3,>n4,>n5
s_fire .byte "PRESS FIRE",0
s_blank .byte "          ",0

    SUBROUTINE
title_step
    lda M_RND               ; so that when fire is pressed makes a difference
    jsr race_step
    AT hudtext+15
    INK INK1
    lda st_t
    and #32
    bne .f
    TXT s_fire
    jmp .k
.f
    TXT s_blank
.k
    lda joyhit
    and #J_B1
    beq .nf
    lda #0
    sta autopilot
    lda ttrack
    sta track
    jmp race_start
.nf
    lda joyhit
    and #J_B2               ; the scores, now
    bne .scores
    lda joyhit
    and #J_LEFT|J_RIGHT|J_UP|J_DOWN
    beq .r
    tay
    and #J_LEFT
    beq .n1
    dec ttrack
    bpl .n1
    ldx #NTRACKS-1
    stx ttrack
.n1
    tya
    and #J_RIGHT
    beq .n2
    inc ttrack
    lda ttrack
    cmp #NTRACKS
    bcc .n2
    lda #0
    sta ttrack
.n2
    tya
    and #J_UP
    beq .n3
    lda level
    cmp #2
    bcs .n3
    inc level
.n3
    tya
    and #J_DOWN
    beq .n4
    lda level
    beq .n4
    dec level
.n4
    jsr title_text
    lda #SFX_MOVE
    jmp sfx
.r
    lda st_t+1              ; 25 seconds, then the scores
    cmp #6
    bcc .x
.scores
    lda #$FF
    sta hs_place
    jsr text_bank
    jmp scores_enter
.x
    rts

; ---------------------------------------------------------------------------
; a race
    SUBROUTINE
race_start
    lda track
    jsr race_enter
    jsr hud_start
    lda #ST_COUNT
    jsr set_state
    ldx #19                 ; its name, over the second line for a while
    jsr line2_clear
    ldx #19
.n
    lda T_NAME,x
    sec
    sbc #32
    ora #INK2
    sta hudtext+50,x
    dex
    bpl .n
    lda #150
    sta msg_t
    jsr game_draw
    lda track
    clc
    adc #MUS_RACE1
    jsr mus_play
    jsr show
    lda #SFX_BEEP
    jmp sfx

    SUBROUTINE
count_step
    jsr hud_step
    ldx #0                  ; the revs can be heard, but nobody moves
    lda joy
    and #J_B1
    sta car_gas
    jsr engine_sound
    lda st_t
    cmp #60
    beq .beep
    cmp #120
    beq .beep
    cmp #180
    bcs .go
    rts
.beep
    lda #SFX_BEEP
    jmp sfx
.go
    lda #ST_RACE
    jsr set_state
    lda #0
    sta state_new
    lda #SFX_GO
    jmp sfx

    SUBROUTINE
run_step
    lda joyhit
    and #J_PAUSE
    beq .np
    lda #ST_PAUSE
    sta state
    lda #0
    sta eng_v
    lda #MSG_PAUSE
    ldy #255
    jmp message
.np
    jsr race_step
    jsr hud_step
    jsr engine_sound
    lda r_fin
    beq .r
    lda #0
    sta eng_v
    lda #ST_FIN
    jsr set_state
    lda r_place
    clc
    adc #MSG_WIN-1
    ldy #255
    jsr message
    lda #MUS_OVER
    ldx r_place
    dex
    bne .m
    lda #MUS_PODIUM
.m
    jsr mus_play
    lda #SFX_CHEER
    jmp sfx
.r
    rts

    SUBROUTINE
pause_step
    lda joyhit
    and #J_PAUSE|J_B1
    beq .r
    lda #ST_RACE
    sta state
    lda #1
    sta msg_t
.r
    rts

; the race goes on, and the AI drives you round, for as long as you like to watch. A
; button goes on to the results: a new press, not the one you came home with
FIN_WAIT = 30
    SUBROUTINE
fin_step
    jsr race_step
    lda st_t                ; your place and PRESS FIRE, by turns
    bne .n0
    lda r_place
    clc
    adc #MSG_WIN-1
    bne .msg
.n0
    cmp #128
    bne .n1
    lda #MSG_FIRE
.msg
    ldy #255
    jsr message
.n1
    lda st_t+1
    bne .on
    lda st_t
    cmp #FIN_WAIT
    bcc .r
.on
    lda joyhit
    and #J_B1|J_B2
    bne .go
.r
    rts
.go
    jsr text_bank
    jmp result_enter

; text_bank: the screens of text are in the spare bank (text.asm)
    SUBROUTINE
text_bank
    jsr blank
    lda #6
    sta $8000
    rts

; engine_sound: your engine's note, for the NMI
    SUBROUTINE
engine_sound
    lda r_out
    beq .on
    lda #0
    sta eng_v
    rts
.on
    lda car_sph
    bpl .f
    eor #$FF
.f
    cmp #28
    bcc .c
    lda #28
.c
    sta t0
    ldx car_gas
    beq .idle
    lda state
    cmp #ST_COUNT
    bne .n
    lda #8                  ; revving
    sta t0
.n
    lda #30
    sec
    sbc t0
    sta eng_f
    lda #5
    sta eng_v
    rts
.idle
    lda #31
    sec
    sbc t0
    sta eng_f
    lda #3
    sta eng_v
    rts
