; The 7800's registers, the AstroCart's, and what a track's bank holds.

INPTCTRL = $01
INPT0    = $08
INPT1    = $09
INPT4    = $0C
AUDC0    = $15
AUDC1    = $16
AUDF0    = $17
AUDF1    = $18
AUDV0    = $19
AUDV1    = $1A
BACKGRND = $20
P0C1     = $21
WSYNC    = $24
MSTAT    = $28
DPPH     = $2C
DPPL     = $30
CHARBASE = $34
OFFSET   = $38
CTRL     = $3C
SWCHA    = $280
CTLSWA   = $281
SWCHB    = $282
CTLSWB   = $283

; --- AstroCart math unit (the cart's docs/MATHUNIT.md) ----------------------
; Every answer is there by the next instruction. CTRL is always 1: signed.
M_X     = $0420     ; write X / read XR, X turned by T
M_Y     = $0422     ; write Y / read YR
M_T     = $0424     ; write T / read ANG, the direction of (X, Y)
M_LEN   = $0426
M_A     = $0430
M_B     = $0432
M_P     = $0430     ; read A x B
M_N     = $0434
M_Q     = $0434
M_D     = $0438
M_R     = $0438
M_CTRL  = $043A
M_CMD   = $043B
M_RND   = $043E

PKA     = $0450
PKB     = $0440

; --- a track's bank (tools/tracks.py) ----------------------------------------
BANKSW  = $8000
T_WALLS = $9000     ; 48 rows of 64: quarter px to the nearest wall, at each 8 px
T_PXL   = $9C00     ; the racing line's points, 1/128 px
T_PXH   = $9D00
T_PYL   = $9E00
T_PYH   = $9F00
T_PH    = $B000     ; its heading (0 right, 64 down)
T_PL    = $B100     ; px free to the left, and right
T_PR    = $B200
T_PV    = $B300     ; the speed to take it at, 1/64 px a frame
T_OX    = $B400     ; the picture's objects: x
T_OLO   = $B500
T_OPW   = $B600
T_OHI   = $B700
T_ROW   = $B800     ; each row's first object
T_INFO  = $B820
T_N     = T_INFO    ; points of the line
T_PADS  = T_INFO+1  ; [4] point, lane
T_GATEX = T_INFO+9  ; the gate's corner, 2 px (0 none); it's 32 x 8 px
T_GATEY = T_INFO+10
T_GATEA = T_INFO+11 ; the points where its lane leaves, and joins
T_GATEB = T_INFO+12
T_GRIP  = T_INFO+13
T_OIL   = T_INFO+14
T_TORN  = T_INFO+15
T_LAPS  = T_INFO+16
T_BG    = T_INFO+17
T_PAL   = T_INFO+18 ; [9] palettes 0-2
T_MAP   = T_INFO+27 ; [6] the small map's strips: page, column
T_NAME  = $B850     ; [20]
T_ONEG  = $B900     ; 256 - each object's width
