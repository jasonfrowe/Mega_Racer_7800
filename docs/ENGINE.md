# How it works

## The cartridge

144K, SuperGame, with ROM at `$4000`: header type `$044A`, "ACM" for the math unit.

| | |
|---|---|
| `$0420-$043F` | the math unit |
| `$0440`, `$0450` | two POKEYs |
| `$4000-$6FFF` | code |
| `$7000-$7FFF` | the font, tables |
| `$8000-$BFFF` | switched: six tracks (0-5), and the text screens' code (6) |
| `$C000-$CFFF` | sprites |
| `$D000-$FFFF` | code, music, the NMI |

A track's bank has its graphics in `$8000` and `$A000`, its distance map in `$9000`, its racing line in `$9C00-$B3FF`, the
list of what to draw from `$B400`, and its song in what's left. `tools/tracks.py` lists it all.

RAM: `$1800-$1CFF` and `$2200-$26FF` are the two sets of display lists (the text screens use them for their own),
`$1D00-$203F`, `$2100-$213F` and `$2700-$27FF` are variables, and `$2140-$2196`, below the stack, is the sound's. The build
prints what's free.

## The picture

160A, over 243 lines: 11 blank, two rows of HUD, 2 blank, 209 of playfield, 5 blank. The browser's emulator
doesn't show the first ten or so, and nor do some TVs.

The world is 512 x 384 pixels: 24 rows of 16 lines. The playfield is 14 zones over rows of the world. Zone 1 is short, and so
shows the bottom of its row; zone 14 shows the top of its row, so its pictures point some pages further on.

The road is the background colour. The rest is cells of 4 x 16 pixels, each with one of three palettes, joined into objects.
`tools/tracks.py` fits a track in 512 columns, first by sharing cells and then by letting a few stand in for others that look
much the same. Frostbite and Caldera need about 230 of those, which is why their edges are a little rough.

**Lists that last.** Two sets of lists take turns. In a set, a row of the world keeps its list for as long as it's in view: row
*r* is in slot *r* mod 14. Each list knows for which camera positions it holds everything it should, so in a frame it's one of:

- left alone, if the camera hasn't moved sideways;
- given new x positions;
- made afresh, when something comes into view.

Sprites go on the end of the lists each frame. A sprite is in one or two zones; lines it doesn't use are left out.

**Three interrupts** a frame: the end of the HUD (background and palette 7), the end of the playfield (the black border), and
the bottom (the next lists, palettes, sound). A display list interrupt comes as its zone *begins*, and the last must come
before line 243.

**The main loop** does a step of the game, then waits for the last picture to be shown, then draws. So the step is done early,
and one heavy frame needn't be late. If the game does fall behind, it does a step without a picture: it gets less smooth, but
no slower. `lag_frames` counts those.

## Driving

| | |
|---|---|
| position | 1/128 pixel in 16 bits: the high byte is an x in 160A, or two lines |
| velocity | 1/2048 pixel a frame |
| angle | 65536 a turn, 0 right, clockwise |

The math unit turns a vector by an angle in one go, and gives a vector's length and direction. A frame of a car:

1. Steer: the turn depends on the speed, and in your car on its tyres: 85% of the rivals' at first, 116% with all four sets.
2. Turn the velocity into the car's frame: forward and sideways. The tyres take a share of the sideways part. That share is
   the car's grip; on oil it's next to nothing. The engine adds to the forward part.
3. Turn it back and move.
4. Look up the distance to a wall. The bank has it for every 8 pixels, and it's worked out between those. The slope of that
   is the way out of the wall, so no feelers are needed and walls may lie at any angle.
5. If it's in a wall, turn the velocity to the wall's direction, take off what goes into it, and turn it back. Too hard, and it's
   a crash.

Cars that touch are pushed apart along the line between them, and share their speed along it.

To save time, the rivals look for walls every other frame, each pair of cars is checked every other frame, and one car's AI
runs a frame.

## The rivals

`tools/racing_line.py` works out a line round each track and the speed to take it at. A rival aims at a point a little way
along the line, in its own lane. It slows for the slowest point on the way there, goes round what's in front of it, and backs
out if it's stuck. Their engines get up to about a tenth more or less, by how far you're behind or ahead.

They also keep up with your garage. Each step you fit gives them 2/256 more power, 3/256 more corner speed and a little grip
(on EASY, every other step). Every six wins count as 9 steps, 18 at most. The larger of the two is used, not both. On the two tracks with a
shortcut they gain more: a quarter on Caldera, three quarters on Frostbite.
