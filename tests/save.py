#!/usr/bin/env python3
"""Scores and records on a SaveKey, with the power off between runs: tests/save.py [OUTDIR]

A blank key; one that was written; one from an older version; one with a byte changed, which must count as blank. And that the rest of the key is left alone."""
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tests"))
from race import symbols  # noqa: E402

AT, LEN = 0x7A40, 53
sym = symbols()
WATCH = (("hs_score", 36), ("rec_l", 12), ("level", 1))
FRESH = {"level": "01", "rec_l": " ".join(["00"] * 12)}


def run(out, name, *script):
    d = out / name
    d.mkdir()
    (d / "s.txt").write_text("\n".join(script) + "\n")
    subprocess.run(["env", f"NVRAM={out / 'nv'}", str(ROOT / "tests/run.sh"), str(d / "s.txt"), str(d), "40"], capture_output=True)
    got = {}
    for line in (d / "log.txt").read_text().splitlines():
        w = line.split()
        got.update({n: " ".join(w[2:]) for n, _ in WATCH if w[1] == f"{sym[n]:04x}"})
    return got


def peeks(f):
    return [f"{f} peek {sym[n]:x} {k}" for n, k in WATCH]


def main():
    out = Path(tempfile.mkdtemp(dir=sys.argv[1] if len(sys.argv) > 1 else None))
    (out / "nv").mkdir()
    poke = lambda f, n, *v: f"{f} poke {sym[n]:x} " + " ".join(f"{x:02x}" for x in v)
    ok = True

    def check(what, good):
        nonlocal ok
        ok &= bool(good)
        print(f"{'ok    ' if good else 'FAILED'} {what}")

    a = run(out, "blank", *peeks(280), "281 exit")
    check("a blank key gives the scores the game comes with", all(a[k] == v for k, v in FRESH.items()))
    # Up on the title for EXPERT; a race, over at once; on past the results, which saves
    def race(place, frames):
        return ["290 press P1 Up", "296 release P1 Up", "310 press P1 Button 1", "314 release P1 Button 1", poke(560, "autopilot", 1), poke(560, "r_done", 5),
                poke(560, "r_timel", frames & 255), poke(560, "r_timeh", frames >> 8), poke(560, "r_place", place), poke(560, "r_fin", 1), poke(562, "autopilot", 0),
                "640 press P1 Button 1", "646 release P1 Button 1", "700 snap", "720 press P1 Button 1", "726 release P1 Button 1", *peeks(800), "801 exit"]

    b = run(out, "win", *race(1, 2500))
    rec = lambda got: [int(x, 16) + 256 * int(y, 16) for x, y in zip(got["rec_l"].split(), got["rec_l"].split()[6:])]
    check("a win on EXPERT, with a track record", b["level"] == "02" and rec(b) == [2500, 0, 0, 0, 0, 0])
    key = out / "nv/a7800/joy2_savekey"
    data = bytearray(key.read_bytes())
    check("it's on the key, and nothing else is", data[AT:AT + 2] == b"M2" and set(data[:AT] + data[AT + LEN:]) == {255})
    c = run(out, "again", *peeks(280), "281 exit")
    check("all of it is there after the power's been off", c == b)
    f = run(out, "second", *race(2, 2000))
    check("second place sets no record, however quick", rec(f) == rec(b))
    g = run(out, "slower", *race(1, 2600))
    check("nor does a slower win", rec(g) == rec(b))
    h = run(out, "quicker", *race(1, 2400))
    check("a quicker one does", rec(h)[0] == 2400)
    # button 2 on the title for the scores, and again to clear: first no, then yes
    tap = lambda f, n: [f"{f} press P1 {n}", f"{f + 5} release P1 {n}"]
    no = run(out, "no", *tap(290, "Button 2"), "320 snap", *tap(330, "Button 2"), "350 snap", *tap(360, "Button 1"), "380 snap", *tap(390, "Up"), *peeks(420), "421 exit")
    check("asked whether to clear them, fire is no", rec(no)[0] == 2400)
    yes = run(out, "yes", *tap(290, "Button 2"), *tap(330, "Button 2"), *tap(360, "Up"), "400 snap", *peeks(420), "421 exit")
    left = run(out, "cleared", *peeks(280), "281 exit")
    check("up is yes, and they stay cleared", rec(yes) == rec(left) == [0] * 6)
    check("the scores and the level aren't", yes["hs_score"] == b["hs_score"] == left["hs_score"] and left["level"] == "02")
    # a save from before races were what's kept
    data[AT + 1] = ord("R")
    data[AT + 52] = sum(data[AT:AT + 52]) & 255 ^ 0xA5
    key.write_bytes(data)
    e = run(out, "older", *peeks(280), "281 exit")
    check("an older save is good, but for its lap records", e["hs_score"] == b["hs_score"] and e["level"] == "02" and rec(e) == [0] * 6)
    data[AT + 20] ^= 0x55
    key.write_bytes(data)
    d = run(out, "broken", *peeks(280), "281 exit")
    check("a damaged save isn't used", d == a)
    sys.exit(not ok)


if __name__ == "__main__":
    main()
