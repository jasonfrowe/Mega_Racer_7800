; Tables

rate_lo                         ; 4 x the turn a frame at full lock / 16, by speed: 320 standing, 704 at 2 px a frame
R SET 0
    REPEAT 17
    .byte <[1280+96*R]
R SET R+1
    REPEND
rate_hi
R SET 0
    REPEAT 17
    .byte >[1280+96*R]
R SET R+1
    REPEND
