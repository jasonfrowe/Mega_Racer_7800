#!/usr/bin/env python3
"""Start races on every track, headless, and see that the oil leaves a way past: tests/oil.py [STARTS]

Reads where the slicks lie, and fails if two are close together or one leaves too narrow a lane. STARTS a track, 8 if not given."""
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

REACH = 11      # px from a slick's middle, across or down, that a car's middle slides at
LANE = 9        # px of room for a car's middle that must be left beside it


def start(sym, track, k, out):
    d = out / f"{track}-{k}"
    d.mkdir()
    f = 300 + 7 * k
    a = lambda n: f"{sym[n]:x}"
    lines = [f"290 poke {a('ttrack')} {track - 1:02x}", f"290 poke {a('round')} 02", f"{f} press P1 Button 1", f"{f + 4} release P1 Button 1"]
    lines += [f"{f + 90} peek {a('oils')} 7", f"{f + 92} exit"]
    (d / "script.txt").write_text("\n".join(lines) + "\n")
    subprocess.run([str(ROOT / "tests/run.sh"), str(d / "script.txt"), str(d), "20"], capture_output=True)
    v = [int(x, 16) for x in re.search(rf"^\d+ {sym['oils']:04x} (.*)$", (d / "log.txt").read_text(), re.M | re.I)[1].split()]
    return [(v[1 + i] * 2 + 1, v[4 + i] * 2 + 1) for i in range(v[0])]


def lane(track, slick):
    """The widest way past, at the worst point of the road that it's on."""
    b = (ROOT / f"src/gen/track{track}.bin").read_bytes()
    at = lambda page, i: b[page * 256 - 0x8000 + i]
    n, worst = b[0x3820], 99
    pts = [((at(0x9C, i) + 256 * at(0x9D, i)) / 128, (at(0x9E, i) + 256 * at(0x9F, i)) / 128) for i in range(n)]
    for i, (x, y) in enumerate(pts):
        if math.dist((x, y), slick) > 75:
            continue
        ang = at(0xB0, i) * math.pi / 128
        run = best = 0
        for q in range(-at(0xB1, i), at(0xB2, i) + 1):
            hit = abs(x - math.sin(ang) * q - slick[0]) < REACH and abs(y + math.cos(ang) * q - slick[1]) < REACH
            run = 0 if hit else run + 1
            best = max(best, run)
        worst = min(worst, best)
    return worst


def main():
    starts, sym, good = int(sys.argv[1]) if len(sys.argv) > 1 else 8, symbols(), True
    out = Path(tempfile.mkdtemp())
    jobs = [(t, k) for t in range(1, 7) for k in range(starts)]
    with ThreadPoolExecutor(8) as ex:
        got = dict(zip(jobs, ex.map(lambda j: start(sym, *j, out), jobs)))
    for t in range(1, 7):
        races = [got[t, k] for k in range(starts)]
        apart = min((max(abs(a[0] - b[0]), abs(a[1] - b[1])) for r in races for i, a in enumerate(r) for b in r[:i]), default=0)
        room = min(lane(t, s) for r in races for s in r)
        ok = apart >= 128 and room >= LANE
        good &= ok
        print(f"track {t}: {len({tuple(r) for r in races})} different, slicks {sorted(len(r) for r in races)}, "
              f"nearest two {apart} px, narrowest lane {room} px  {'ok' if ok else 'FAILED'}")
    sys.exit(0 if good else 1)


if __name__ == "__main__":
    main()
