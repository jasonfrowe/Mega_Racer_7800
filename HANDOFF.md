# Handoff

2026-12-24. The game is complete, from the title to the high scores. Jason has played it on a real console and says it plays
very well. Since then: the race stays up after the flag until a button is pressed, a SaveKey, and a browser version.

## What has been checked, in the emulator

- `tests/race.py`: with the AI in all four cars, five laps on each of the six tracks. Everyone finishes. The limit is 2% late
  frames. Neon Cross is the heaviest: 1.1% on NORMAL, 1.2% on EXPERT (`--level 2`), 1.6% at the hardest
  (`--level 2 --round 2 --ups 4`). Caldera has had up to 1.5%, the others next to none. It depends on how the race goes: before the
  oil was moved apart, Neon Cross had up to 2.9%. In play your own car has no AI to run, so it should do a little better.
- `tests/oil.py`: 16 starts on each track. Slicks are 128 px apart or more, and each leaves a lane of 9 px or more for the middle
  of a car. (They used to land side by side and shut the road: `oil_clash` said yes when it meant no.)
- `tests/flow.py`: all six tracks to choose from, title, race, pause, home with the button held, results, garage, an upgrade, the next track, game over,
  initials, scores.
  And three races lost in a row: two hearts in reserve, one, none, game over.
- 20 minutes of the cars going round after the flag, on three tracks: the score, hearts, places and times stay as they were.
- The browser version, in Chrome: a race, and a save that's there after a reload.
- `tests/save.py`: a blank SaveKey, one that was written, one from a version with locked tracks, a damaged one, and that nothing else on it changes.
- The manual's facts, against the code, and its pages by eye.

## What hasn't

- The picture is 3 lines lower than in the version that was played on the console, because the browser cut off the top of the
  HUD. The last interrupt is at line 241 now.
- The SaveKey on a real console. The driver is the one Cosmic Arc II and Sheepdog 7800 use.
- Its address, `$7A40-$7A7F`, isn't reserved in AtariAge's list.
- PAL. The header says NTSC.

## Next

`docs/ROADMAP.md`.
