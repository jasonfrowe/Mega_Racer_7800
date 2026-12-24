"""The tracks, for make_tracks.py: a shape and a theme each. MakeTrack.md explains it all.

  layout   a folder of tracks/, whose road is taken from the tiles drawn there; or
  line     points that the middle of the road goes through, in race order, from the start; and its width
  verge    px of slow ground between the road and the barrier; runoff: more of it, (x, y, radius)
  gate     a shortcut: its lane (points, from the road and back to it further on), and the rect that opens and shuts;
           open and shut are in frames
  pads     boost pads: (how far round the lap, 0 to 1; px right of the racing line)
  oil      slicks a race; tornado 1 for one that wanders
  bridges  footbridges: how far round the lap, where the road is straight
  ai_turn  how hard the AI corners: 1 as a rule, and it sets the rivals' lap times
"""

THEMES = dict(
    park=dict(ground=(52, 134, 48), stripes=(66, 152, 56), road=(84, 84, 96), line=(232, 232, 224),
              kerb=((214, 40, 36), (240, 240, 236)), barrier=((206, 44, 40), (228, 228, 232)), prop="oak", grain=5),
    desert=dict(ground=(214, 168, 96), stripes=(206, 158, 88), road=(120, 96, 84), line=(250, 236, 200),
                kerb=((226, 108, 28), (250, 240, 216)), barrier=((168, 88, 48), (236, 196, 128)), prop="palm", grain=7,
                shade=(70, 30, 20), pad=(255, 220, 60)),
    harbour=dict(ground=(128, 136, 142), stripes=(120, 128, 136), road=(66, 70, 82), line=(250, 206, 60),
                 kerb=((246, 190, 30), (30, 30, 34)), barrier=((38, 96, 176), (226, 232, 238)), prop="crate", grain=4),
    snow=dict(ground=(226, 236, 246), stripes=(216, 228, 242), verge=(204, 218, 236), road=(134, 156, 184), line=(250, 252, 255),
              kerb=((40, 110, 210), (250, 250, 255)), barrier=((34, 86, 180), (236, 242, 250)), prop="pine", grain=4,
              shade=(40, 60, 110), grip=44, pad=(255, 90, 60)),
    neon=dict(ground=(26, 20, 48), stripes=(30, 24, 58), road=(44, 42, 66), line=(80, 240, 250),
              kerb=((250, 50, 170), (40, 220, 250)), barrier=((236, 40, 160), (60, 60, 190)), prop="tower", grain=4,
              rim=(8, 4, 20), pad=(255, 240, 80)),
    lava=dict(ground=(58, 40, 42), stripes=(66, 44, 44), verge=(92, 62, 54), road=(74, 70, 76), line=(255, 200, 90),
              kerb=((250, 130, 20), (56, 30, 30)), barrier=((120, 34, 26), (230, 120, 36)), prop="rock", grain=7,
              pad=(120, 255, 160)),
)

TRACKS = [
    dict(name="MEGA OVAL", theme="park", layout="track01", pads=((0.40, 0), (0.72, 0)), oil=1, bridges=(0.47,)),
    dict(name="DUST DEVIL", theme="desert", layout="track02", pads=((0.20, 0), (0.62, -6)), oil=2, tornado=1),
    dict(name="DOCKSIDE", theme="harbour", layout="track03", pads=((0.09, 0), (0.73, 0)), oil=3),
    dict(name="FROSTBITE", theme="snow", width=50, verge=4, ai_turn=0.90,
         line=((262, 48), (150, 48), (74, 66), (50, 124), (84, 178), (156, 184), (200, 222), (152, 260), (74, 268), (48, 310),
               (100, 342), (260, 340), (386, 340), (456, 310), (458, 254), (394, 224), (336, 186), (360, 144), (430, 134), (468, 92),
               (430, 52), (350, 48)),
         gate=dict(lane=((400, 224), (400, 180), (400, 140)), rect=(384, 178, 32, 8)),
         pads=((0.06, 0), (0.50, 0)), oil=2),
    dict(name="NEON CROSS", theme="neon", width=56,
         line=((458, 200), (454, 110), (404, 56), (330, 78), (256, 192), (182, 306), (108, 330), (58, 280),
               (56, 192), (58, 104), (108, 54), (182, 78), (256, 192), (330, 306), (404, 328), (454, 284)),
         pads=((0.16, 0), (0.66, 0)), oil=3),
    dict(name="CALDERA", theme="lava", width=48, verge=4,
         line=((300, 46), (180, 46), (76, 52), (48, 104), (86, 150), (170, 150), (222, 188), (180, 228), (96, 230), (48, 278),
               (76, 330), (170, 342), (300, 340), (420, 340), (466, 290), (436, 240), (352, 230), (312, 186), (356, 144), (440, 136), (468, 88), (420, 48)),
         gate=dict(lane=((112, 152), (112, 190), (112, 226)), rect=(96, 186, 32, 8)),
         pads=((0.07, 0), (0.52, 0)), oil=3, tornado=1),
]
