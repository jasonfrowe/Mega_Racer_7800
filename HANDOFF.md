# Handoff

2026-12-24. The game is complete and can be played from the title to the high scores, in the a7800 fork. **It has not been run
on a real console.**

## What has been checked

- `tests/race.py`: with the AI in all four cars, five laps on each of the six tracks. Everyone finishes. Tracks 1-4 have no late
  frames; Neon Cross has 28 of 3926, Caldera 80 of 5214.
- The same at the hardest (`--level 2 --round 2 --ups 4`): tracks 1-5 pass, but **Caldera fails**, with 2.4% of its frames late.
  The limit is 2%. In play your own car has no AI to run, so it should do a little better.
- `tests/flow.py`: title, race, pause, results, garage, an upgrade, the next track, game over, initials, scores.
- The title music's notes, from a recording. Nobody has listened to the music or the effects.

## What hasn't

- How it feels to drive. The numbers are the original's, but only the AI and scripts have driven it. The steering eases over in
  five frames (`player_drive`), which is a guess.
- How hard the rivals are to beat.
- Real hardware: holey DMA with a 144K cart, the math unit at speed, and two-button joysticks. Button 1 is `INPT1`.
- PAL. The header says NTSC.

## Next

`docs/ROADMAP.md`. First, somebody should play it.
