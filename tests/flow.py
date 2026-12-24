#!/usr/bin/env python3
"""Walk through every screen, headless, with a picture of each: tests/flow.py OUTDIR

A race won (the garage, an upgrade, the next track), and one lost with the last credit (initials, high scores, the title). The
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
    tap("P1 Right"); tap("P1 Up"); expect(TITLE)
    tap()
    do(40); expect(COUNT)
    do(200); expect(RACE)
    if won:
        tap("Pause"); do(30); expect(PAUSE)
        tap("Pause"); do(10); expect(RACE)
    # yours four laps done, or the others'; and with the last credit
    laps = (4, 0, 0, 0) if won else (0, 4, 4, 4)
    do(1, poke("autopilot", 1), poke("r_done", *laps), poke("r_lap", *laps), poke("r_progh", *(3 if x else 0 for x in laps)), poke("score", 0xD0, 7))
    if not won:
        do(60 * 14, poke("r_done", 4), poke("r_lap", 4), poke("credits", 1))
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


def main():
    out, sym = Path(sys.argv[1]), symbols()

    def go(won):
        d = out / ("won" if won else "lost")
        d.mkdir(parents=True, exist_ok=True)
        lines, want, end = script(sym, won)
        (d / "script.txt").write_text("\n".join(lines) + "\n")
        subprocess.run([str(ROOT / "tests/run.sh"), str(d / "script.txt"), str(d), str(end // 60 + 10)], capture_output=True)
        got = [int(w[2], 16) for w in map(str.split, (d / "log.txt").read_text().splitlines()) if len(w) == 3 and w[1] == f"{sym['state']:04x}"]
        return d.name, want, got

    with ThreadPoolExecutor(2) as ex:
        res = list(ex.map(go, (True, False)))
    for name, want, got in res:
        print(name, "ok" if want == got else f"FAILED: wanted {want}, got {got}")
    sys.exit(any(w != g for _, w, g in res))


if __name__ == "__main__":
    main()
