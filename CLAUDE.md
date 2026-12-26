# Mega Racer 7800

A port of RP Mega Racer (`~/Software/rp6502/RPMegaRacer`, C for the RP6502) to the Atari 7800 with the AstroCart. It's all
6502 assembly, for dasm; Python tools make the data. Start with `HANDOFF.md` for where things stand, and `docs/ENGINE.md`
before you change the display, the physics or the memory map.

## Commands

```
python3 tools/build.py                          assemble: build/Mega_Racer_7800.a78
.venv/bin/python tools/build.py --assets        make src/gen again first (tracks, sprites, music)
python3 tools/fixbranches.py                    when dasm says a branch is out of range
tools/play.sh                                   play it
python3 tests/race.py                           AI races on all six tracks, headless (30 s)
python3 tests/flow.py OUT                       every screen, headless, with pictures in OUT (12 s)
python3 tests/oil.py                            race starts: the oil always leaves a way past (20 s)
python3 tests/garage.py                         what each step of each upgrade does to the car, and to the rivals (25 s)
python3 tests/landing.py                        the helicopter puts the car down where it was going (3 s)
python3 tests/save.py                           the SaveKey, over a dozen runs of the emulator (25 s)
.venv/bin/python tools/make_gif.py               film docs/mega_racer.gif, for the README and the forums (10 s)
.venv/bin/python tools/make_manual.py            the manual's pictures and PDF (25 s); --pdf after a change to its text only
tests/run.sh SCRIPT OUT [SECONDS]               any script for tools/emu/play.lua, headless
```

Run all six tests after a change to the code, and look at the pictures: `race.py --out DIR --snaps` takes some too. They need
the a7800 fork in `~/Software/a7800` (`EMU` to change that). macOS has no `timeout`, and a command that reads the
terminal hangs: give the emulator `< /dev/null`.

## Where things are

| | |
|---|---|
| `src/main.asm` | the memory map, start, main loop, NMI |
| `src/engine.asm` | display lists: the track, sprites, camera, the small map |
| `src/physics.asm` | the cars, walls and contacts, on the math unit |
| `src/ai.asm` | the rivals |
| `src/race.asm` | the rules: grid, laps, places, DRS, crashes, the shortcut |
| `src/items.asm` | pickups, oil, pads, gate, tornado, effects, and drawing the cars |
| `src/hud.asm` | text and the HUD |
| `src/screens.asm` | the title and the race's states |
| `src/text.asm` | results, garage, game over, scores: in the switched bank, so they can't see a track |
| `src/save.asm` | what's kept on a SaveKey |
| `src/sound.asm` | the music player (from Super Mega Pinball 7800) and effects |
| `src/gen/` | made by the tools, and committed so that a build needs no numpy |
| `docs/manual/manual.html` | the manual. When the game's rules change, change it too |
| `web/game.json` | the browser version's page (js7800_astrocart's `player/README.md`); a push to main puts it on GitHub Pages |
| `tools/track_specs.py` | the tracks and their looks, as in the original |

## Rules

- **The NMI must never touch the math unit.** The main program would find its answers changed.
- **Switch banks only on a black screen** (`blank`, then `show`): MARIA reads the track from `$8000`, and so does the music.
- Holey DMA makes `$9000`, `$B000`, `$D000` and `$F000` read as nothing. Pictures go in `$8000`, `$A000` and `$C000` only.
- A game step and a picture together must fit in about 18,000 cycles. `race.py` counts late frames; profile with
  `A7800_PROFILE` and `tools/pcprof.py`.
- `t0`-`t7` are anybody's: check what a routine uses before you call it with something in them.
- A picture in the world is one strip of 16 lines, or two with `draw_tall`. `tools/sprites.py` checks.
- The physics' numbers are the original's in other units (`docs/ENGINE.md`). If the driving feels wrong, compare with its
  `src/car.c`.
- Call `save_store` only between screens: it takes 2 or 3 frames. If what's saved changes shape, change the "M2" too.
- In public files, link the cartridge as https://github.com/jasonfrowe/Atari_AstroCart_v4.
