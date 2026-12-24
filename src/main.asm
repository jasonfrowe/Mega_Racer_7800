; ===========================================================================
; MEGA RACER 7800
;
; A top-down racer for the Atari 7800 with the AstroCart: its math unit
; ($0420-$043F) and two POKEYs ($0450, $0440). docs/ENGINE.md explains it.
;
; A 144K cart. This file makes the 48K that are always there or stand in the
; seventh switched bank; tools/build.py puts the six tracks' banks between:
;
;   $4000-$6FFF  code                                  fixed
;   $7000-$77FF  the font (8 lines)
;   $7800-$7FFF  tables
;   $8000-$BFFF  the track (tools/tracks.py), switched
; (or, on screens of text, their code: text.asm)
;   $C000-$CFFF  sprites (tools/sprites.py)            fixed
;   $D000-$FFFF  code, music, start, NMI
;
; Holey DMA is on in the playfield: $9000, $B000, $D000 and $F000 read as
; nothing, so a sprite may hang over the edge of a zone. $C000's neighbours
; are both holes, so that's where the sprites are.
; ===========================================================================

    processor 6502
    include "hardware.asm"
    include "ram.asm"

    SEG ROM
    ORG $4000
    include "engine.asm"
    include "physics.asm"
    include "ai.asm"
    include "race.asm"
    include "items.asm"
END_4000 = .
    if . > $7000
        echo "code at $4000 overflows by", [. - $7000]d
        err
    endif

    ORG $7000
    INCBIN "gen/font.bin"
    ORG $7800
    include "gen/sprites.asm"
    include "tables.asm"
END_7800 = .
    if . > $8000
        echo "tables at $7800 overflow by", [. - $8000]d
        err
    endif

    ORG $8000                       ; the seventh switched bank: results, garage, scores
    include "text.asm"
END_8000 = .
    ORG $BFFF
    .byte 0

    ORG $C000
    INCBIN "gen/sprites.bin"

    ORG $D000
    include "hud.asm"
    include "screens.asm"
    include "save.asm"
    include "sound.asm"
    include "gen/music.asm"

; ---------------------------------------------------------------------------
START
    sei
    cld
    lda #$07
    sta INPTCTRL            ; lock into 7800 mode
    lda #$7F
    sta CTRL                ; DMA off
    lda #0
    sta OFFSET
    sta INPTCTRL
    sta BACKGRND
    ldx #$FF
    txs

    ; clear $1800-$203F, $2100-$219F (the stack isn't in use yet), $2200-$27FF and the zero page
    ldx #$40
    lda #0
.zp
    sta $00,x
    inx
    bne .zp
    ldx #$3F
.sm
    sta $2000,x
    sta $2100,x
    dex
    bpl .sm
    ldx #$5F
.sn
    sta $2140,x
    dex
    bpl .sn
    ldx #$18
.pg
    cpx #$20
    bne .pg1
    ldx #$22
.pg1
    stx tp+1
    ldy #0
    tya
.by
    sta (tp),y
    iny
    bne .by
    inx
    cpx #$28
    bne .pg
    lda #0
    sta tp+1

    lda #$14                ; two-button joysticks
    sta CTLSWB
    lda #0
    sta SWCHB

    lda #1                  ; math unit: signed
    sta M_CTRL

    jsr snd_init
    jsr save_init
    jsr eng_init
    jsr title_enter

; ---------------------------------------------------------------------------
; The main loop: a step of the game, then its picture, in the display lists that
; aren't showing. The step is done while the last picture still waits for its turn,
; so a heavy frame may borrow from the light ones about it. mframe is the frame the
; game has got to; when it's behind what's shown there's another step and no
; picture, so a slow patch costs smoothness and not speed.
    SUBROUTINE
main_loop
    lda mframe              ; at most a step ahead
    sec
    sbc frame
    bmi .behind
    cmp #2
    bcs main_loop
    bcc .step
.behind
    cmp #256-4
    bcs .step
    lda frame               ; hopeless: let it go
    sta mframe
.step
    inc mframe
    jsr read_input
    jsr game_step
    lda state_new           ; a new screen: its first step is the next pass's
    bne .wait
    lda mframe
    sec
    sbc frame
    bpl .wait
    inc lag_frames          ; for the tests
    bne main_loop
    inc lag_frames+1
    jmp main_loop
.wait
    lda frame_ready         ; until the NMI has taken the last one
    bne .wait
    sta state_new
    jsr game_draw
    lda #1
    sta frame_ready
    jmp main_loop

; ---------------------------------------------------------------------------
; NMI, from three display list interrupts:
;   0 the end of the HUD: the playfield's background and palette 7
;   1 the end of the playfield: the black border
;   2 the bottom: the next frame's lists, palettes, sound
    SUBROUTINE
NMI
    pha
    txa
    pha
    tya
    pha
    cld
    lda nmi_phase
    bne .not0
    inc nmi_phase
    lda pal_bg
    sta WSYNC
    sta BACKGRND
    lda pal+21
    sta P0C1+28
    lda pal+22
    sta P0C1+29
    lda pal+23
    sta P0C1+30
    jmp .out
.not0
    cmp #1
    bne .bottom
    inc nmi_phase
    lda pal_border
    sta WSYNC
    sta BACKGRND
    jmp .out
.bottom
    lda #0
    sta nmi_phase
    lda pal_border
    sta BACKGRND
    lda frame_ready
    beq .same
    lda dll_next+1
    sta DPPH
    lda dll_next
    sta DPPL
    lda #0
    sta frame_ready
.same
    lda pal_hud
    sta P0C1+28
    lda pal_hud+1
    sta P0C1+29
    lda pal_hud+2
    sta P0C1+30
    lda pal_dirty
    beq .nopal
    lda #0
    sta pal_dirty
    ldx #0
    ldy #0
.p
    lda pal,y
    sta P0C1,x
    iny
    inx
    lda pal,y
    sta P0C1,x
    iny
    inx
    lda pal,y
    sta P0C1,x
    iny
    inx
    inx
    cpy #21
    bne .p
.nopal
    inc frame
    jsr snd_tick
.out
    pla
    tay
    pla
    tax
    pla
IRQ
    rti

END_D000 = .
    if . > $FF7A
        echo "code at $D000 overflows by", [. - $FF7A]d
    endif

    ORG $FF7A
    .byte 0,0,0,0,0,0
    ORG $FFF8
    .byte $FF                   ; all regions
    .byte $F7                   ; hash from $F000
    .word NMI
    .word START
    .word IRQ
