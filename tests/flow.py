#!/usr/bin/env python3
"""Walk through every screen, headless, with a picture of each: tests/flow.py OUTDIR

A race won (the garage, an upgrade, the next track), and one lost with none in reserve (initials, high scores, the title); and a
career of nothing but lost races, to count the tries. The
races are cut short by moving the cars on to their last lap. Checks the state at each stop."""
import re
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tests"))
from race import symbols  # noqa: E402

TITLE, COUNT, RACE, FIN, PAUSE, RESULT, SHOP, OVER, SCORES = range(9)

# the title's track, after each press
CHOSEN = [5, 4, 3, 2, 1, 0, 1, 2, 3, 4, 5, 0]
# points in tens, and wrenches left, after each press
CASHED = [(0, 0)] * 3 + [(20, 0)] * 3 + [(120, 2), (160, 0), (160, 0)]


def script(sym, won):
    f, out, want = 300, [], []

    def do(wait, *cmds):
        nonlocal f
        f += wait
        out.extend(f"{f} {c}" for c in cmds)

    def tap(name="P1 Button 1"):
        do(10, f"press {name}")
        do(6, f"release {name}")

    def expect(state):
        do(1, f"peek {sym['state']:x}", "snap")
        want.append(state)

    poke = lambda n, *v: f"poke {sym[n]:x} " + " ".join(f"{x:02x}" for x in v)
    expect(TITLE)
    # every track is there to choose from the start, both ways round
    for way in ["P1 Left"] * 6 + ["P1 Right"] * 6:
        tap(way); do(2, f"peek {sym['ttrack']:x}")
    tap("P1 Up"); expect(TITLE)
    tap()
    do(40); expect(COUNT)
    do(200); expect(RACE)
    if won:
        tap("Pause"); do(30); expect(PAUSE)
        tap("Pause"); do(10); expect(RACE)
    # yours four laps done, or the others'; and with no tries in reserve
    laps = (4, 0, 0, 0) if won else (0, 4, 4, 4)
    do(1, poke("autopilot", 1), poke("r_done", *laps), poke("r_lap", *laps), poke("r_progh", *(3 if x else 0 for x in laps)), poke("score", 0xD0, 7))
    if not won:
        do(60 * 14, poke("r_done", 4), poke("r_lap", 4), poke("credits", 0))
    # home with the button held: the race stays up, however long, until it's let go and pressed again
    do(60 * 8, "press P1 Button 1")
    do(60 * (6 if won else 9), poke("autopilot", 0))
    do(60 * 6); expect(FIN)
    do(1, "release P1 Button 1")
    do(60 * 2); expect(FIN)
    tap(); do(20); expect(RESULT)
    do(20)
    tap()
    if won:
        # cash in: nothing for no wrenches, then five and the two that are left, at 200 points (score is in tens)
        do(20); expect(SHOP)
        tap("P1 Up"); tap("P1 Up")
        do(5, poke("score", 0, 1))
        for have in (0, 1, 7):
            do(5, poke("wrenches", have))
            for _ in range(3):
                tap(); do(5, f"peek {sym['score']:x} 2", f"peek {sym['wrenches']:x}")
        tap("P1 Down"); tap("P1 Down")
        do(20, poke("wrenches", 30)); expect(SHOP)
        for _ in range(2):
            tap("P1 Down")
        tap(); do(10); expect(SHOP)
        for _ in range(3):
            tap("P1 Down")
        tap(); do(60); expect(COUNT)
        do(260); expect(RACE)
        tap("Reset"); do(30); expect(TITLE)
    else:
        do(30); expect(OVER)
        tap("P1 Up"); tap(); tap("P1 Down"); tap(); do(5); expect(OVER)
        tap(); do(20); expect(SCORES)
        tap(); do(30); expect(TITLE)
    do(5, "exit")
    return out, want, f


def career(sym):
    """Lose every race: two hearts in reserve, so three tries"""
    p = lambda n, v: f"poke {sym[n]:x} {v:02x}"
    f, out = 300, ["300 press P1 Button 1", "304 release P1 Button 1"]
    for _ in range(3):
        f += 280
        out += [f"{f} peek {sym['credits']:x}", f"{f} snap"]
        out += [f"{f + 2} {c}" for c in (p("autopilot", 1), p("r_done", 5), p("r_place", 4), p("r_fin", 1))] + [f"{f + 4} {p('autopilot', 0)}"]
        for at in (80, 160):                    # on from the race, and from the results
            out += [f"{f + at} press P1 Button 1", f"{f + at + 6} release P1 Button 1"]
        f += 240
        out += [f"{f} peek {sym['state']:x}", f"{f} snap", f"{f + 1} {p('cursor', 5)}", f"{f + 10} press P1 Button 1", f"{f + 16} release P1 Button 1"]
    return out + [f"{f + 20} exit"], [2, SHOP, 1, SHOP, 0, OVER], f


def main():
    out, sym = Path(sys.argv[1]), symbols()

    def go(won):
        d = out / ("won" if won else "lost")
        d.mkdir(parents=True, exist_ok=True)
        lines, want, end = script(sym, won)
        (d / "script.txt").write_text("\n".join(lines) + "\n")
        subprocess.run([str(ROOT / "tests/run.sh"), str(d / "script.txt"), str(d), str(end // 60 + 10)], capture_output=True)
        got = [int(w[2], 16) for w in map(str.split, (d / "log.txt").read_text().splitlines()) if len(w) == 3 and w[1] == f"{sym['state']:04x}"]
        chosen = [int(w[2], 16) for w in map(str.split, (d / "log.txt").read_text().splitlines()) if len(w) == 3 and w[1] == f"{sym['ttrack']:04x}"]
        want, got = want + CHOSEN, got + chosen
        if won:
            log = [w[1:] for w in map(str.split, (d / "log.txt").read_text().splitlines())]
            score = [int(w[2] + w[1], 16) - 256 for w in log if len(w) == 3 and w[0] == f"{sym['score']:04x}"]
            left = [int(w[1], 16) for w in log if len(w) == 2 and w[0] == f"{sym['wrenches']:04x}"]
            want, got = want + CASHED, got + list(zip(score, left))
        return d.name, want, got

    def lose():
        d = out / "career"
        d.mkdir(parents=True, exist_ok=True)
        lines, want, end = career(sym)
        (d / "script.txt").write_text("\n".join(lines) + "\n")
        subprocess.run([str(ROOT / "tests/run.sh"), str(d / "script.txt"), str(d), str(end // 60 + 10)], capture_output=True)
        return "career", want, [int(w[2], 16) for w in map(str.split, (d / "log.txt").read_text().splitlines()) if len(w) == 3 and w[1] in (f"{sym['credits']:04x}", f"{sym['state']:04x}")]

    with ThreadPoolExecutor(3) as ex:
        last = ex.submit(lose)
        res = [*ex.map(go, (True, False)), last.result()]
    for name, want, got in res:
        print(name, "ok" if want == got else f"FAILED: wanted {want}, got {got}")
    sys.exit(any(w != g for _, w, g in res))


if __name__ == "__main__":
    main()
