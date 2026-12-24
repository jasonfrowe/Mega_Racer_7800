# Handoff

2026-12-24. The game is complete, from the title to the high scores. Jason has played it on a real console and says it plays
very well. Since then: the race stays up after the flag until a button is pressed, a SaveKey, and a browser version.

## What has been checked, in the emulator

- `tests/race.py`: with the AI in all four cars, five laps on each of the six tracks. Everyone finishes. Tracks 1-4 have no late
  frames; Neon Cross has 77 of 4277 (1.8%), Caldera 92 of 5717 (1.6%). The limit is 2%, so there's little room left on those.
- At the hardest (`--level 2 --round 2 --ups 4`): all pass but **Neon Cross, which fails** with 2.2% late (96 of 4276). Caldera
  has 0.9%; it was the one that failed before. On EXPERT in the first round
  (`--level 2`) Neon Cross has 2.9% (124 of 4276). In play your own car has no AI to run, so it should do a little better.
- `tests/flow.py`: title, race, pause, home with the button held, results, garage, an upgrade, the next track, game over,
  initials, scores.
- 20 minutes of the cars going round after the flag, on three tracks: the score, credits, places and times stay as they were.
- The browser version, in Chrome: a race, and a save that's there after a reload.
- `tests/save.py`: a blank SaveKey, one that was written, a damaged one, and that nothing else on it changes.
- The manual's facts, against the code, and its pages by eye.

## What hasn't

- The picture is 3 lines lower than in the version that was played on the console, because the browser cut off the top of the
  HUD. The last interrupt is at line 241 now.
- The SaveKey on a real console. The driver is the one Cosmic Arc II and Sheepdog 7800 use.
- Its address, `$7A40-$7A7F`, isn't reserved in AtariAge's list.
- PAL. The header says NTSC.

## Next

`docs/ROADMAP.md`.
