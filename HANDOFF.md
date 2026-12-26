# Handoff

2026-12-25. The game is complete, from the title to the high scores. Jason has played it on a real console and says it plays
very well. Since then: the race stays up after the flag until a button is pressed, a SaveKey, and a browser version.

## What has been checked, in the emulator

- `tests/race.py`: with the AI in all four cars, five laps on each of the six tracks. Everyone finishes. The limit is 2% late
  frames. It depends on how the race goes, and Neon Cross is the heaviest: over 8 starts on NORMAL with four slicks it had 1.4% on
  average. **At the hardest it has failed** (`--level 2 --round 2 --ups 4`, four slicks): 2.2% on average over 16 starts, 5% in the
  worst. That was before the rivals kept up with the garage; one race since then had 1.1%, and passed. Caldera has 1.6% there. In play your own car has no AI to run, so it should do a little better.
- The balance, on NORMAL, is set by Jason's races with nothing from the garage (they're in the manual). Neon Cross and Caldera felt
  right to them, and there their time was 97% of the winner's in `race.py`. The other four were too easy, at 88 to 95%: `more` in
  `src/race.asm` brings those to about 97%, on NORMAL and EXPERT but not on EASY.
- The rivals keep up with the garage (`rival_keep` in `src/race.asm`), because Jason found the races too easy with upgrades. The size
  was measured with the AI in your car, given the power and grip of 0, 8 and 16 steps: on five tracks it stays about as far
  behind the winner with all 16 as with none. DRS, the gearbox and the tyres' tighter
  turns weren't in that. Jason's best times with a full car are in the manual: Oval, Dust Devil, Dockside and Neon Cross feel good to them
  (Neon Cross the hardest, and the most fun), Frostbite was by far the easiest, and Caldera easy too.
- On those two, rivals crawled through the shortcut, at half speed whatever their tuning, and slowed for the bend it misses. Now they take it at
  `CUT_HINT` (`src/ai.asm`) by their own pace, and nearly every time the gate allows. They also keep up with the garage more there:
  a quarter on Caldera, three quarters on Frostbite.
  Jason played it with a quarter on both: much better, but Frostbite still the easiest (1:00.18). With three quarters the best
  rival should do about 1:00 there with a full garage; that hasn't been played yet. The Picocomputer version has the same slow shortcut (`CUT_SPEED` in its `ai.c`).
- `tests/garage.py`: every step of every upgrade makes a difference, and the rivals gain what they should. The numbers aren't the original's any more: Jason found the
  turbo too good (it's half what it was) and hardly noticed the others.
- `tests/oil.py`: 8 starts on each track after 12 wins. Slicks are 128 px apart or more, and each leaves a lane of 9 px or more for
  the middle of a car. A slick more for every six wins, four at most: a fifth made more late frames.
- `tests/flow.py`: all six tracks to choose from, title, race, pause, home with the button held, results, garage, an upgrade, the next track, game over,
  initials, scores.
  And three races lost in a row: two hearts in reserve, one, none, game over.
- 20 minutes of the cars going round after the flag, on three tracks: the score, hearts, places and times stay as they were.
- The browser version, in Chrome: a race, and a save that's there after a reload.
- `tests/landing.py`: the helicopter lands where it was flying to. It used to work the place out again, and the picture jumped if a car had come by.
- From the feedback on the Picocomputer version: an arrow marked YOU is under your car on the grid until GO! goes. And
  the barriers of Frostbite and Caldera had teeth like a saw, because there are more shapes than fit; `tools/tracks.py` now draws the
  nearly level cells level first, on the tracks that need it.
- `tests/save.py`: a blank SaveKey, one that was written, one from a version that kept laps, a damaged one, records set, not set and cleared, and that nothing else on it changes.
- The manual's facts, against the code, and its pages by eye.

## What hasn't

- The picture is 3 lines lower than in the version that was played on the console, because the browser cut off the top of the
  HUD. The last interrupt is at line 241 now.
- The SaveKey on a real console. The driver is the one Cosmic Arc II and Sheepdog 7800 use.
- Its address, `$7A40-$7A7F`, isn't reserved in AtariAge's list.
- PAL. The header says NTSC.

## Next

`docs/ROADMAP.md`.
