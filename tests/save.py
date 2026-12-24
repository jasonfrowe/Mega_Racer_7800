#!/usr/bin/env python3
"""Scores, records and progress on a SaveKey, with the power off between runs: tests/save.py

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
WATCH = (("hs_score", 36), ("best_l", 12), ("level", 1))
FRESH = {"level": "01", "best_l": " ".join(["00"] * 12)}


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
    out = Path(tempfile.mkdtemp())
    (out / "nv").mkdir()
    poke = lambda f, n, *v: f"{f} poke {sym[n]:x} " + " ".join(f"{x:02x}" for x in v)
    ok = True

    def check(what, good):
        nonlocal ok
        ok &= bool(good)
        print(f"{'ok    ' if good else 'FAILED'} {what}")

    a = run(out, "blank", *peeks(280), "281 exit")
    check("a blank key gives the scores the game comes with", all(a[k] == v for k, v in FRESH.items()))
    # Up on the title for EXPERT; a race, won at once; on past the results, which saves
    b = run(out, "win", "290 press P1 Up", "296 release P1 Up", "310 press P1 Button 1", "314 release P1 Button 1", poke(560, "autopilot", 1), poke(560, "r_bestl", 0x2C),
            poke(560, "r_besth", 1), poke(560, "r_done", 5), poke(560, "r_place", 1), poke(560, "r_fin", 1), poke(562, "autopilot", 0),
            "640 press P1 Button 1", "646 release P1 Button 1", "720 press P1 Button 1", "726 release P1 Button 1", *peeks(800), "801 exit")
    check("a win on EXPERT, with a lap record", b["level"] == "02" and b["best_l"].startswith("2c") and b["best_l"].split()[6] == "01")
    key = out / "nv/a7800/joy2_savekey"
    data = bytearray(key.read_bytes())
    check("it's on the key, and nothing else is", data[AT:AT + 2] == b"MR" and set(data[:AT] + data[AT + LEN:]) == {255})
    c = run(out, "again", *peeks(280), "281 exit")
    check("all of it is there after the power's been off", c == b)
    data[AT + 50] = 2       # the tracks reached, as versions with locked tracks kept them
    data[AT + 52] = sum(data[AT:AT + 52]) & 255 ^ 0xA5
    key.write_bytes(data)
    e = run(out, "older", *peeks(280), "281 exit")
    check("a save from an older version is good", e == b)
    data[AT + 20] ^= 0x55
    key.write_bytes(data)
    d = run(out, "broken", *peeks(280), "281 exit")
    check("a damaged save isn't used", d == a)
    sys.exit(not ok)


if __name__ == "__main__":
    main()
