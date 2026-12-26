; RAM. Free: the end of each block, as the build prints.

    SEG.U zp
    ORG $40
tp          ds 2    ; pointers, scratch
sp          ds 2
dst         ds 2
t0          ds 1    ; scratch: any routine's, kept over no call
t1          ds 1
t2          ds 1
t3          ds 1
t4          ds 1
t5          ds 1
t6          ds 1
t7          ds 1
cur         ds 1    ; the car being worked on
oth         ds 1    ; and another
frame       ds 1    ; frames shown (NMI)
frame_ready ds 1    ; the main loop has built one
nmi_phase   ds 1
mframe      ds 1    ; the one the game has got to
tick        ds 1    ; game steps

camx        ds 1    ; the view's corner: 160A pixels, lines
camy        ds 1
pfs         ds 1    ; camy & 15
pfshift     ds 1    ; 15 - that
zk          ds 1
row         ds 1
row0        ds 1    ; zone 1's
zone0       ds 1
zn          ds 1
rowk        ds 1    ; from the world's y to the zones'
zslot       ds 16   ; each zone's list. 0 and 15 have none ($FF)
itop        ds 1
iend        ds 1
rend        ds 1
sx          ds 1    ; sprites
sy          ds 1
wx          ds 1    ; draw_img's place, in 2 px
wy          ds 1
wyb         ds 1
wyl         ds 1    ; draw_at's, in lines
spal        ds 1    ; palette << 5
slo         ds 1
spw         ds 1
sn          ds 1
off         ds 1

fwd         ds 2    ; car_update
lat         ds 2
na          ds 2    ; a wall's direction, away from it
gx          ds 1
gy          ds 1
dd          ds 1
fx          ds 1
fy          ds 1
ax_         ds 2
ay_         ds 2
bestd       ds 2    ; progress
bi          ds 1
moved       ds 1

look        ds 1    ; ai
hold        ds 2
goal        ds 1
mylat       ds 1
aim         ds 1
hint        ds 1
tgt         ds 2
err         ds 1
gap         ds 1
olat        ds 1
dl_         ds 1

joy         ds 1    ; bits: 0 up 1 down 2 left 3 right 4 button 1 5 button 2 6 select 7 reset
joyold      ds 1
joyhit      ds 1    ; just pressed
ink         ds 1    ; text
sk_scr      ds 1    ; the SaveKey's bits
ZP_END = .
    if . > $B0
        echo "zero page overflows"
        err
    endif
; $B0-$BF: the sound's (NMI). $C0-$FF: the stack's mirror is $0140 up: free.

SPRITES     = $C000
DLBUF_A     = $1800 ; $1800-$1CFF, $2200-$26FF: the playfield's display lists, twice
DLBUF_B     = $2200
MENUDL      = $1800 ; on the screens of text
MENUTXT     = $2200

NCAR        = 4

    SEG.U vars
    ORG $1D00
dll_a       ds 64
dll_b       ds 64
huddl       ds 24   ; two rows of two objects
emptydl     ds 2
hudtext     ds 80
pal         ds 24   ; palettes 0-7 of the playfield
pal_bg      ds 1
pal_border  ds 1
pal_hud     ds 3
pal_dirty   ds 1
dll_next    ds 2
dbuf        ds 1    ; the display lists being built, 0 or 1
zend        ds 28   ; each list's length, with its sprites (engine.asm)
c_end       ds 28   ; the length it was ended at
c_row       ds 28   ; what it holds of the track: the row,
c_len       ds 28   ; so many bytes,
c_last      ds 28   ; up to this object,
c_x         ds 28   ; as they are at this camx,
c_min       ds 28   ; and they'd do from here
c_max       ds 28   ; to here
d_shift     ds 2    ; pfshift in zone 14's
d_row       ds 2    ; the row each display list list begins at

car_xl      ds NCAR ; 1/128 px, so the high byte is a 160A pixel, or two lines
car_xh      ds NCAR
car_yl      ds NCAR
car_yh      ds NCAR
car_vxl     ds NCAR ; 1/2048 px a frame
car_vxh     ds NCAR
car_vyl     ds NCAR
car_vyh     ds NCAR
car_hl      ds NCAR ; heading: 0 right, $4000 down
car_hh      ds NCAR
car_spl     ds NCAR ; forward speed
car_sph     ds NCAR
car_steer   ds NCAR ; -16 to 16, + right
car_gas     ds NCAR
car_brake   ds NCAR
car_accl    ds NCAR ; engine power: 256 is normal
car_acch    ds NCAR
car_extra   ds NCAR
car_grip    ds NCAR ; of the slide, how much goes each frame, of 256
car_slip    ds NCAR ; frames left on oil
car_spin    ds NCAR
car_whit    ds NCAR ; frames since a wall, a car
car_chit    ds NCAR
car_imp     ds NCAR ; the speed into the wall this frame, high byte
car_slide   ds NCAR
r_wp        ds NCAR ; the line's nearest point
r_lap       ds NCAR
r_done      ds NCAR ; laps counted
r_progl     ds NCAR ; points, over the laps
r_progh     ds NCAR
r_place     ds NCAR
r_fin       ds NCAR
r_lane      ds NCAR
r_goal      ds NCAR
r_home      ds NCAR
r_skill     ds NCAR ; less 128
r_pacel     ds NCAR ; corner speed, 256 is as the line says
r_paceh     ds NCAR
r_stuck     ds NCAR
r_rev       ds NCAR
r_cut       ds NCAR
r_idle      ds NCAR ; in 4 frames
r_boost     ds NCAR
r_timel     ds NCAR
r_timeh     ds NCAR
r_bestl     ds NCAR
r_besth     ds NCAR
r_startl    ds NCAR
r_starth    ds NCAR
r_out       ds NCAR
r_outl      ds NCAR
r_thru      ds NCAR
VARS_END = .
    if . > $2040
        echo "variables at $1D00 overflow by", [. - $2040]d
        err
    endif

    SEG.U vars2
    ORG $2700
clock       ds 2    ; frames since the start
finished    ds 1
state       ds 1
state_new   ds 1
st_t        ds 2    ; frames in it
autopilot   ds 1
track       ds 1    ; 0-5
psteer      ds 1
rescue_t    ds 1
wrong       ds 1
drs_charge  ds 1
drs_timer   ds 1
drs_range   ds 1
fly_xl      ds 1
fly_xh      ds 1
fly_yl      ds 1
fly_yh      ds 1
fly_alt     ds 1
fly_to      ds 1 ; the point of the line it lands at
heli        ds 1    ; 0 none, 1 comes, 2 holds, 3 leaves
heli_t      ds 1
msg_t       ds 1
hudturn     ds 1
hudscore    ds 2    ; the score that's shown
it_x        ds 4    ; pickups, in 2 px
it_y        ds 4
it_kind     ds 4
it_wait     ds 4
oils        ds 1
oil_x       ds MAXOIL
oil_y       ds MAXOIL
oil_imm     ds NCAR
puff_x      ds 6
puff_y      ds 6
puff_age    ds 6
puff_kind   ds 6
puff_n      ds 1
boom_x      ds 1
boom_y      ds 1
boom_age    ds 1
torn_x      ds 1
torn_y      ds 1
torn_at     ds 1
torn_lane   ds 1
torn_part   ds 1
gate_open   ds 1
gate_t      ds 2
score       ds 2    ; in tens
wrenches    ds 1
ups         ds 4    ; engine, gearbox, tyres, turbo
credits     ds 1    ; tries in reserve, after this one
wins        ds 1
level       ds 1    ; 0 easy, 1 normal, 2 expert
ttrack      ds 1    ; the title's choice
demo        ds 1
cursor      ds 1
prize       ds 1
record      ds 1
lag_frames  ds 2
eng_f       ds 1    ; the engine's note, for the NMI
eng_v       ds 1
eng_c       ds 1
digits      ds 5
rec_l       ds 6    ; track records: the quickest races won
rec_h       ds 6
rl          ds 1    ; rubber banding scratch
sv_buf      ds 53   ; what goes to the SaveKey (save.asm)
VARS2_END = .
    if . > $2800
        echo "variables at $2700 overflow by", [. - $2800]d
        err
    endif

    SEG.U vars3
    ORG $2100
hs_score    ds 12   ; six high scores, low and high bytes
hs_name     ds 18
hs_wins     ds 6
initials    ds 3
hs_place    ds 1
VARS3_END = .
    if . > $2140
        echo "variables at $2100 overflow"
        err
    endif
