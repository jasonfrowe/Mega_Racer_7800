# Mega Racer 7800

A top-down racer for the **Atari 7800**: six tracks, three rivals, a garage. It's a port of
[RP Mega Racer](https://github.com/jasonfrowe/RPMegaRacer) from the RP6502 Picocomputer, built for the
**[AstroCart](https://github.com/jasonfrowe/Atari_AstroCart_v4)**: its math unit does the driving, and two POKEYs play the
music.

[![Mega Racer 7800: click to play it in your browser](docs/mega_racer.gif)](https://jasonfrowe.github.io/Mega_Racer_7800/)

**[Play it in your browser](https://jasonfrowe.github.io/Mega_Racer_7800/)** &middot; **[Read the manual](docs/manual/Mega_Racer_7800_Manual_5x7.pdf)** (16 pages, 5 x 7 inches)

| | | |
|---|---|---|
| ![Dust Devil](docs/dust_devil.png) | ![Dockside](docs/dockside.png) | ![Frostbite](docs/frostbite.png) |
| ![Neon Cross](docs/neon_cross.png) | ![Caldera](docs/caldera.png) | ![The garage](docs/garage.png) |

## Playing

| | |
|---|---|
| Left / Right | steer |
| Button 1 | gas |
| Button 2 | brake, then reverse |
| Up | DRS, when it says READY! |
| Down, held | call the helicopter, if you're stuck |
| Pause | pause |
| Reset | back to the title |

On the title, Left and Right choose the track, any of the six, and Up and Down the level.

- **Win to go on.** Each race is five laps. The winner goes on to the next track; anyone else tries again. The two hearts are your
  tries in reserve: each one you use leaves an outline, and with none left, this race is your last.
  After the sixth track they come round again, and the rivals are faster by then even if your car isn't. Every six wins put
  one more oil slick on each track, up to four.
- **DRS** is extra power for a few seconds. It charges behind the leader, and much faster close behind another car.
- **Pickups**: wrenches to spend in the garage, coins for 500 points, canisters that fill your DRS.
- **The garage**: spend wrenches on the engine (top speed), gearbox (a quicker start), tyres (tighter turns) and turbo (more
  DRS), or cash them in for points. Your rivals keep up: each step you fit makes them a little faster too.
- **Boost pads** push any car that crosses one. **Oil** spins it. So does the **tornado** on Dust Devil and Caldera, which goes the
  wrong way round.
- **The gate** on Frostbite and Caldera opens and shuts across a shortcut, worth 250 points. Rivals take it too.
- **Walls** are safe to scrape along. Hit one head on at speed and the car blows up; a helicopter puts you back on the road.
- **EASY** pays half the points for a finish, **EXPERT** double.

After the flag the cars keep going round. Press a button for the results.

A track's record is the quickest race you've won there. Button 2 on the title shows the scores and records, and button 2 again
clears the records, if you say so.

High scores, track records and the level are kept on a **SaveKey** or AtariVox in the second port. Without
one, they last until the console is switched off.

## What it needs

An AstroCart, or an emulator that has its math unit and both POKEYs (`$0440` and `$0450`): the ROM won't do anything useful
without them. It's a 144K SuperGame image, NTSC, for a two-button joystick.

It has been played on a real console, though the SaveKey hasn't been tried on one yet.

## How it works

- **The math unit** turns each car's velocity into the car's own frame and back with its CORDIC, so grip and drift are two
  multiplications. It finds the way out of a wall from a map of distances, sorts out cars that touch, steers the rivals and
  measures how far everyone has gone. Four cars are driven like this 60 times a second.
- **The road** is the background colour, which costs MARIA nothing. Everything else is drawn over it from up to 512 columns
  of graphics a track, scrolling both ways.
- **The display lists** are kept from frame to frame, and only what has moved is written again.

[docs/ENGINE.md](docs/ENGINE.md) has the details.

## Building

You need Python 3 and [wasmtime](https://wasmtime.dev). The assembler, dasm, is in `tools/`.

```
python3 tools/build.py      # makes build/Mega_Racer_7800.a78
tools/play.sh               # runs it in the emulator
```

The tracks, sprites and music in `src/gen/` are made by tools too. To change them:

```
python3 -m venv .venv && .venv/bin/pip install -r requirements.txt
.venv/bin/python tools/build.py --assets
```

## Credits

Game, original and port: Jason F. Rowe. It was inspired by Super Sprint and Micro Machines. dasm and 7800sign come with
[7800basic](https://github.com/7800-devtools/7800basic); their licences are beside them. The
SaveKey's driver, `src/i2c7800.inc`, is Alex Herbert's, from 7800basic, with Mike Saarna's changes for the 7800.

GNU General Public License v3: see [LICENSE](LICENSE).
