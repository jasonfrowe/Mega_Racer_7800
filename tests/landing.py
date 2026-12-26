#!/usr/bin/env python3
"""The helicopter puts your car down where it was flying to, headless: tests/landing.py

Lifts the car off MEGA OVAL twice, the second time with a rival standing where it's to land, and fails if the car jumps."""
import math
import re
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tests"))
from race import symbols  # noqa: E402

UP, FRAMES = 700, 60


def fly(sym, blocked):
    """Where the car is, in px, each frame. blocked: the high bytes of a rival's place"""
    d = Path(tempfile.mkdtemp())
    a = lambda n, k=0: f"{sym[n] + k:x}"
    s = [f"290 poke {a('ttrack')} 00", "300 press P1 Button 1", "304 release P1 Button 1", f"{UP} poke {a('r_out')} 01", f"{UP} poke {a('r_outl')} 05"]
    for f in range(UP, UP + FRAMES):
        if blocked and f > UP + 15:
            s += [f"{f} poke {a('car_xh', 1)} {blocked[0]:02x}", f"{f} poke {a('car_yh', 1)} {blocked[1]:02x}"]
        s += [f"{f} peek {a(n)} 1" for n in ("car_xl", "car_xh", "car_yl", "car_yh", "r_out")]
    (d / "script.txt").write_text("\n".join(s + [f"{UP + FRAMES + 2} exit"]) + "\n")
    subprocess.run([str(ROOT / "tests/run.sh"), str(d / "script.txt"), str(d), "20"], capture_output=True)
    log = (d / "log.txt").read_text()
    get = lambda n: [int(x, 16) for x in re.findall(rf"^\d+ {sym[n]:04x} (\w\w)", log, re.M | re.I)]
    xl, xh, yl, yh, out = map(get, ("car_xl", "car_xh", "car_yl", "car_yh", "r_out"))
    return [((h + l / 256) * 2, (v + w / 256) * 2) for l, h, w, v in zip(xl, xh, yl, yh)], out


def main():
    sym, good = symbols(), True
    free, out = fly(sym, None)
    down = next((i for i in range(1, len(out)) if out[i - 1] == 2 and out[i] == 0), None)
    if len(free) != FRAMES or not down:
        sys.exit("FAILED the car wasn't lifted and put down")
    land = [int(v / 2) for v in free[down]]
    for name, path in ("clear", free), ("a rival in the way", fly(sym, land)[0]):
        jump = max(math.dist(p, q) for p, q in zip(path[:down + 1], path[1:down + 1]))
        good &= jump < 6
        print(f"{'ok    ' if jump < 6 else 'FAILED'} landing, {name}: {jump:.1f} px at most in a frame")
    sys.exit(not good)


if __name__ == "__main__":
    main()
