; Tables

; 4 x the turn a frame at full lock / 16, by speed: 320 standing, 704 at 2 px a frame. A row of 17 for
; each set of tyres: 85% on the car's first ones, up to 116%. Rivals always have the middle row
    MAC RATES               ; percent, and < or >
R SET 0
    REPEAT 17
    .byte {2}[[1280+96*R]*{1}/100]
R SET R+1
    REPEND
    ENDM
rate_lo
    RATES 85,<
    RATES 93,<
    RATES 100,<
    RATES 108,<
    RATES 116,<
rate_hi
    RATES 85,>
    RATES 93,>
    RATES 100,>
    RATES 108,>
    RATES 116,>
turn_row .byte 0,17,34,51,68
