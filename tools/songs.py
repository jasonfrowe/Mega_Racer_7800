"""The songs of RP Mega Racer, for gen_music.py (after Cosmic Arc II's, whose songs.py explained the notation):

A song is sections, played in order, and all the parts of a section play at once.

  chords  a bar each, between |; two in a bar share it. "Bb/D" has D in the bass
  lead    a tune: note:sixteenths, r for a rest; bars between |
  second  the second voice: "echo" (the lead again, late and soft), "harmony" (under the lead, in the
          chord), or a tune of its own
  bass    a bar's pattern, or a list taken in turn, a character for each sixteenth: R root, O its octave,
          5 fifth, 3 third, a a step up to the next chord's root, - hold, . rest
  arp     the same: 0-7 the chord's notes going up
  pad     the same: x all three notes of the chord
  kit     two lines: K kick, S snare, s a soft one, T M L toms / h hat, o open, C crash, r ride
  fill    the kit of the section's last bar
  ins     instruments, for the parts that change theirs
  mix     decibels up or down, for parts
  up      semitones to raise it all
  speed   frames a sixteenth: 6 is 150 beats a minute, 7 is 129; (a, b) swings

The game's own motif (E G A B, then D) is the title's, and comes back in OVAL, NEON and PODIUM.
"""

NONE = "................"
HATS = "h.h.h.h.h.h.h.o."
HATS16 = "hhhhh.hhhhhhh.ho"
OFF = "h.o.h.o.h.o.h.o."
FOUR = "K...S...K...S..."
DRIVE = "K..KS..K..K.S..."
ROLL = "K...S..KK.S.SSTL"

HOOK = "E5:3 G5:3 A5:2 B5:6 D6:2|B5:3 A5:3 G5:2 A5:8|E5:3 G5:3 A5:2 B5:4 E6:4|D6:3 B5:3 A5:2 B5:8"
TITLE_A = dict(chords="Em|C|G|D|Em|C|Am|B", lead=HOOK + "|G5:3 A5:3 B5:2 D6:4 E6:4|E6:3 D6:3 B5:2 G5:8|C6:3 B5:3 A5:2 E5:4 A5:4|B5:6 D#6:6 F#6:4",
               second="echo", bass=["R.RRO.R.R.RRO.5.", "R.RRO.R.R.R.O.a."], arp=["0123432101234321", "0213243502132435"],
               pad="x-----x-----x---", kit=[DRIVE, HATS16], fill=["K..KS..KSSTTMMLL", "h.h.h.h........."])
TITLE_B = dict(chords="C|D|Em|Em|C|D|G|B",
               lead="G5:6 E5:2 G5:4 C6:4|A5:6 F#5:2 A5:4 D6:4|B5:4 E6:8 D6:2 B5:2|G5:4 A5:4 B5:8|"
                    "E6:6 D6:2 C6:4 G5:4|F#6:6 E6:2 D6:4 A5:4|G6:8 D6:4 B5:4|D#6:8 F#6:8",
               second="harmony", ins=dict(lead="saw", second="brass"), bass=["R.R.O.R.R.R.O.5."], arp=["0.2.4.2.3.4.3.2."],
               pad="x-------x-------", kit=["K...S...K.K.S...", OFF], fill=[ROLL, "o..............."])
TITLE = dict(speed=6, loop=1, ins=dict(lead="brass", second="brass", bass="synbass", pad="strings", arp="sequence"), sections=[
    dict(chords="Em|Em|C|D", bass=["R---------------", "R-------R---O.O."], arp=["0123432101234321"], pad="x---------------",
         lead="r:16|r:8 E5:3 G5:3 A5:2|B5:12 r:4|D6:6 B5:6 A5:4", second="echo", ins=dict(lead="horn"),
         kit=["K.......K.......", "r...r...r...r..."], fill=["K.K.S.S.SSSSSTML", NONE]),
    TITLE_A, TITLE_B, dict(TITLE_A, second="harmony", kit=[DRIVE, OFF]),
    dict(chords="Am|Em|C|G|Am|Em|F#m|B", lead="A5:8 C6:4 E6:4|B5:12 r:4|G5:8 C6:4 E6:4|D6:12 r:4|C6:6 B5:2 A5:4 E5:4|G5:6 F#5:2 E5:4 B4:4|A5:4 C#6:4 F#6:8|D#6:8 B5:8",
         second="echo", ins=dict(lead="bell", second="bell", arp="pluck"), bass=["R-------R-----5."], arp=["0.2.4.5.4.2.1.2."],
         pad="x---------------", kit=["K.........K.....", "r.......r......."], fill=["K.K.S.S.SSSSSSSS", "r..............."]),
    dict(TITLE_B, up=2), dict(TITLE_A, up=2, second="harmony", kit=[DRIVE, HATS16])])

# Between races: a lazy shuffle
GARAGE_A = dict(chords="A7|D7|A7|E7", lead="C#5:3 E5:1 G5:4 r:2 A5:2 G5:4|F#5:3 A5:1 C6:4 A5:4 r:4|E5:3 G5:1 A5:6 r:2 C#5:4|D5:4 B4:4 G#4:4 r:4",
                second="echo", bass=["R---5---O---5-3-", "R---5---O---3-a-"], arp=["....2.....3.....", "......4.....2..."],
                pad=["....x.......x...", "....x.....x.x..."], kit=["K.....K.S.....K.", "r..rr..rr..rr..r"], fill=["K.....K.S..sS.T.", "r..rr..ro......."])
GARAGE = dict(speed=(8, 6), loop=0, ins=dict(lead="epiano", second="vibes", bass="roundbass", pad="epiano", arp="pluck"), sections=[
    GARAGE_A, GARAGE_A,
    dict(chords="D7|D7|A7|A7|Bm7|E7|A7|E7", lead="A5:4 F#5:2 A5:2 C6:4 r:4|D6:4 C6:4 A5:4 F#5:4|G5:4 E5:4 C#5:4 E5:4|A5:12 r:4|"
         "F#5:4 A5:4 B5:4 D6:4|B5:4 G#5:4 E5:4 D5:4|C#5:4 E5:4 A5:8|r:8 G#5:4 B5:4", second="harmony", ins=dict(lead="reed", second="horn"),
         bass=["R---3---5---O---", "R---5---3---a---"], pad=["....x.......x..."], arp=[NONE],
         kit=["K.....K.S..s..K.", "r..rr..rr..rr..r"], fill=["K.....K.S..sSTML", "r..rr..r........"]),
    dict(GARAGE_A, ins=dict(lead="vibes"))])

# 1 MEGA OVAL: bright and quick, with the title's hook
R1_A = dict(chords="G|D|Em|C|G|D|C|D", lead="G5:3 B5:3 D6:2 G5:4 A5:4|F#5:3 A5:3 D6:2 A5:8|E5:3 G5:3 B5:2 E6:4 D6:4|C6:3 B5:3 G5:2 E5:8|"
            "G5:3 B5:3 D6:2 G6:4 F#6:4|D6:3 A5:3 F#5:2 A5:8|E6:3 D6:3 C6:2 G5:4 E5:4|F#5:4 A5:4 D6:8", second="echo",
            bass=["R.O.R.O.R.O.R.5.", "R.O.R.O.R.O.5.a."], arp=["0231023102310231"], pad="x---x---x---x---", kit=[FOUR, OFF], fill=["K...S...K.SSSSTL", OFF])
RACE1 = dict(speed=6, loop=0, ins=dict(lead="saw", second="brass", bass="synbass", pad="strings", arp="pluck"), sections=[
    R1_A, dict(R1_A, second="harmony", kit=[DRIVE, HATS16]),
    dict(chords="Em|C|G|D|Em|C|D|D", lead=HOOK + "|G5:4 B5:4 E6:8|E6:4 D6:4 C6:4 G5:4|D6:6 C6:2 A5:4 F#5:4|A5:4 D6:4 F#6:8", second="harmony",
         ins=dict(lead="brass"), bass=["R.RRO.RRR.RRO.5."], arp=["0123432101234321"], pad="x-------x-------", kit=[DRIVE, HATS], fill=[ROLL, "o..............."]),
    dict(R1_A, up=2, kit=[DRIVE, OFF], second="harmony")])

# 2 DUST DEVIL: E phrygian, a snake of a tune
R2_A = dict(chords="E|F|E|F|E|F|G|E", lead="E5:2 F5:2 G#5:2 A5:2 B5:4 A5:2 G#5:2|A5:2 C6:2 A5:2 F5:2 A5:8|B5:2 A5:2 G#5:2 F5:2 E5:4 B4:4|C5:2 F5:2 A5:2 C6:2 A5:8|"
            "E6:4 D6:2 C6:2 B5:4 G#5:4|A5:2 B5:2 C6:2 A5:2 F5:8|B5:4 D6:2 B5:2 G5:2 F5:2 D5:4|E5:12 r:4", second="echo",
            bass=["R..R..O.R..R..5.", "R..R..O.R..RO.a."], arp=["0.1.2.1.0.1.3.1."], pad="x---------------",
            kit=["K..T..K.S..T..M.", "h.hhh.hhh.hhh.hh"], fill=["K..T.TS.S.TTMMLL", "h.hhh..........."])
RACE2 = dict(speed=6, loop=0, ins=dict(lead="reed", second="flute", bass="growl", pad="horn", arp="marimba"), sections=[
    R2_A, dict(R2_A, second="harmony", ins=dict(lead="saw", second="reed"), kit=["K..TS.K.K..TS.M.", "h.hhh.hhh.hhh.ho"]),
    dict(chords="Am|G|F|E|Am|G|F|E", lead="A5:6 B5:2 C6:4 E6:4|D6:6 B5:2 G5:8|C6:6 A5:2 F5:4 A5:4|G#5:4 B5:4 E6:8|E6:4 C6:2 E6:2 A6:4 E6:4|D6:4 B5:2 D6:2 G6:4 D6:4|C6:4 A5:2 C6:2 F6:4 C6:4|B5:4 G#5:4 E5:8",
         second="harmony", ins=dict(lead="brass"), bass=["R.RRO.R.R.RRO.5."], arp=["0213243502132435"], pad="x-------x-------", kit=[DRIVE, HATS], fill=[ROLL, "o..............."])])

# 3 DOCKSIDE: funk
R3_A = dict(chords="Dm7|G7|Dm7|G7|Bb|C|Dm7|A7", lead="D5:2 F5:2 r:2 A5:2 C6:4 A5:4|B5:2 G5:2 r:2 F5:2 D5:8|D5:2 F5:2 r:2 A5:2 D6:4 C6:4|B5:4 D6:4 G5:8|"
            "F5:2 A#5:2 D6:4 C6:2 A#5:6|G5:2 C6:2 E6:4 D6:2 C6:6|A5:2 C6:2 D6:4 F6:4 D6:4|C#6:4 A5:4 E5:8", second="echo",
            bass=["R..OR.O.5.R..RO.", "R..OR.O.3.5.R.a."], arp=["..2..3....2.4...", "....4..3..2....."], pad=["..x...x...x..x..", "x...x...x.....x."],
            kit=["K..K..s.S..K.sK.", "hhohhhohhhohhhoh"], fill=["K..K..s.S.SSTTML", "hhohhhoh........"])
RACE3 = dict(speed=7, loop=0, ins=dict(lead="stab", second="epiano", bass="synbass", pad="epiano", arp="pluck"), sections=[
    R3_A, dict(R3_A, second="harmony", ins=dict(lead="brass", second="horn")),
    dict(chords="Gm7|C7|Fmaj7|Bb|Gm7|A7|Dm|Dm", lead="A#5:6 D6:2 F6:4 D6:4|E6:6 D6:2 C6:4 A#5:4|A5:6 C6:2 E6:8|D6:4 A#5:4 F5:8|G5:4 A#5:4 D6:4 F6:4|E6:4 C#6:4 A5:8|D6:12 A5:4|D6:8 r:8",
         second="harmony", ins=dict(lead="saw", second="reed"), bass=["R.R.O.R.5.5.O.a."], arp=["0123432101234321"], pad="x-------x-------", kit=[DRIVE, OFF], fill=[ROLL, "o..............."])])

# 4 FROSTBITE: bells over a fast, cold run
R4_A = dict(chords="Bm|G|D|A|Bm|G|Em|F#", lead="F#5:4 B5:4 D6:4 C#6:4|B5:6 A5:2 G5:8|A5:4 D6:4 F#6:4 E6:4|C#6:6 B5:2 A5:8|D6:4 F#6:4 B6:4 F#6:4|G6:6 F#6:2 D6:8|E6:4 B5:4 G5:4 B5:4|A#5:4 C#6:4 F#6:8",
            second="echo", bass=["R.R.R.R.O.R.R.5.", "R.R.R.R.O.R.5.a."], arp=["0123454321012345", "5432101234543210"], pad="x---------------",
            kit=["K...S...K.K.S...", HATS16], fill=["K...S..K.SSsSsSS", HATS])
RACE4 = dict(speed=6, loop=0, ins=dict(lead="bell", second="musicbox", bass="synbass", pad="glass", arp="pluck"), sections=[
    R4_A, dict(R4_A, second="harmony", ins=dict(lead="flute", second="bell"), kit=[DRIVE, OFF]),
    dict(chords="G|A|Bm|Bm|G|A|D|F#", lead="B5:8 D6:4 G6:4|A6:8 E6:4 C#6:4|D6:6 C#6:2 B5:8|F#5:4 B5:4 D6:8|G6:6 F#6:2 E6:4 D6:4|E6:6 D6:2 C#6:4 A5:4|F#6:8 A6:8|A#5:8 C#6:8",
         second="harmony", ins=dict(lead="brass", second="strings"), bass=["R-----R-O---5---"], arp=["0.2.4.5.4.2.4.2."], pad="x-------x-------", kit=["K.......S.......", "r.r.r.r.r.r.r.r."], fill=[ROLL, NONE]),
    dict(R4_A, up=2, second="harmony", ins=dict(lead="saw", second="bell"), kit=[DRIVE, HATS16])])

# 5 NEON CROSS: synthwave, the hook in the minor
R5_A = dict(chords="Am|F|C|G|Am|F|Dm|E", lead="A4:3 C5:3 D5:2 E5:6 G5:2|E5:3 D5:3 C5:2 A4:8|G4:3 C5:3 E5:2 G5:6 A5:2|G5:3 D5:3 B4:2 D5:8|A5:3 C6:3 D6:2 E6:6 G6:2|E6:3 D6:3 C6:2 A5:8|F5:3 A5:3 D6:2 F6:4 E6:4|G#5:4 B5:4 E6:8",
            second="echo", bass=["R.R.R.R.R.R.R.R.", "RRO.RRO.RRO.RRO."], arp=["0123012301230123", "0213021302130213"], pad="x---------------",
            kit=[FOUR, OFF], fill=["K...S...K.S.SSSS", OFF])
RACE5 = dict(speed=7, loop=0, ins=dict(lead="saw", second="saw", bass="synbass", pad="strings", arp="sequence"), sections=[
    dict(R5_A, lead=None, second=None, kit=["K...K...K...K...", "..o...o...o...o."]), R5_A, dict(R5_A, second="harmony", ins=dict(second="brass")),
    dict(chords="F|G|Am|Em|F|G|C|E", lead="C6:8 A5:4 C6:4|D6:8 B5:4 D6:4|E6:12 C6:4|B5:12 G5:4|A5:4 C6:4 F6:4 E6:4|D6:4 G6:4 F6:4 D6:4|E6:8 G6:8|G#6:8 E6:8",
         second="harmony", ins=dict(lead="brass", second="horn"), bass=["R.O.R.O.R.O.R.O."], arp=["0123454301234543"], pad="x-------x-------", kit=["K...S...K..KS...", HATS16], fill=["K.SSS.SSTTTTMMLL", "o..............."])])

# 6 CALDERA: the last, fast and dark
R6_A = dict(chords="Cm|Ab|Fm|G|Cm|Ab|Bb|G", lead="C5:2 r:1 C5:1 D#5:2 G5:2 C6:4 A#5:4|G#5:4 G5:2 D#5:2 C5:8|F5:2 r:1 F5:1 G#5:2 C6:2 F6:4 D#6:4|D6:4 B5:4 G5:8|"
            "D#6:2 r:1 D#6:1 D6:2 C6:2 G5:4 C6:4|C6:4 D#6:2 C6:2 G#5:8|D6:2 r:1 D6:1 F6:2 D6:2 A#5:4 F5:4|G5:4 B5:4 D6:4 F6:4", second="echo",
            bass=["RRR.RRR.RRR.O.5.", "RRR.RRR.O.O.5.a."], arp=["0231023102310231", "4231423142314231"], pad="x-----x-----x---",
            kit=["K.KKS.K.K.KKS.K.", HATS16], fill=["K.KKS.KKSSSSTTML", "h.h.h.h........."])
RACE6 = dict(speed=(6, 5), loop=0, ins=dict(lead="saw", second="stab", bass="growl", pad="strings", arp="sequence"), sections=[
    R6_A, dict(R6_A, second="harmony", ins=dict(lead="brass", second="saw")),
    dict(chords="Ab|Bb|Cm|Cm|Fm|G|Cm|G", lead="C6:6 D#6:2 G#6:4 D#6:4|D6:6 F6:2 A#6:4 F6:4|G6:12 D#6:4|C6:4 D6:4 D#6:8|F6:6 D#6:2 C6:4 G#5:4|D6:6 F6:2 B5:4 G5:4|C6:8 D#6:4 G6:4|D6:8 B5:8",
         second="harmony", ins=dict(lead="horn", second="strings"), bass=["R.RRO.R.R.RRO.5."], arp=["0123454301234543"], pad="x-------x-------", kit=["K...S...KK..S...", OFF], fill=[ROLL, "o..............."]),
    dict(R6_A, up=1, second="harmony")])

PODIUM = dict(speed=6, loop=1, ins=dict(lead="brass", second="brass", bass="synbass", pad="strings", arp="pluck"), sections=[
    dict(chords="G|C|D|G", lead="D5:2 G5:2 B5:2 D6:6 B5:4|E6:6 D6:2 C6:4 E6:4|F#6:4 E6:2 D6:2 A5:4 D6:4|G6:16", second="harmony", bass=["R.R.O.R.R.R.O.5."],
         arp=["0123432101234321"], pad="x-------x-------", kit=[FOUR, HATS], fill=["K.K.S.S.K.......", "C..............."]),
    dict(chords="G|C|Em|D", lead="B5:6 A5:2 G5:4 D5:4|E5:4 G5:4 C6:8|B5:6 G5:2 E5:8|F#5:4 A5:4 D6:8", second="echo", ins=dict(lead="flute", second="vibes"),
         bass=["R---5---O---5---"], arp=["0.2.4.2.3.4.3.2."], pad="x---------------", kit=["K.....K.S.......", "r...r...r...r..."])])
OVER = dict(speed=9, loop=1, ins=dict(lead="horn", second="horn", bass="roundbass", pad="strings", arp="musicbox"), sections=[
    dict(chords="Em|C|Am|B", lead="B5:3 A5:3 G5:2 E5:8|G5:3 E5:3 C5:2 G4:8|A4:4 C5:4 E5:8|D#5:16", second="harmony", bass=["R---------------"], arp=["0.2.4.2.0.2.4.2."], pad="x---------------", kit=["K.......L.......", NONE]),
    dict(chords="Em|C|Am|B", lead="E5:12 G5:4|E5:16|C5:8 E5:8|F#5:16", second="echo", ins=dict(lead="flute", second="musicbox"), bass=["R---------------"], arp=["0.2.4.2.0.2.4.2."], pad="x---------------", kit=[NONE, NONE])])

SONGS = dict(Title=TITLE, Garage=GARAGE, Race1=RACE1, Race2=RACE2, Race3=RACE3, Race4=RACE4, Race5=RACE5, Race6=RACE6, Podium=PODIUM, Over=OVER)
