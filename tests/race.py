#!/usr/bin/env python3
"""Race every track with the AI in all four cars, headless, and check the results.

    python3 tests/race.py [--out DIR] [--level N] [--round N] [--ups N] [--snaps] [TRACK...]

Reports each car's place, laps, time and best lap, crashes, and how many frames came late. A track passes if the leader
finishes, everybody does four laps or more, and at most one frame in fifty is late (with the AI in your car too, a race is heavier than in play).
"""
import argparse
import re
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LENGTH = [62, 94, 62, 94, 74, 98]


def symbols():
    text = (ROOT / "build/racer.sym").read_text()
    return {m[1]: int(m[2], 16) for m in re.finditer(r"^(\S+)\s+([0-9a-f]{4,})", text, re.M)}


def run(track, args, sym, out):
    a = lambda n: f"{sym[n]:x}"
    d = out / f"track{track}"
    d.mkdir(parents=True, exist_ok=True)
    s = [f"290 poke {a('ttrack')} {track - 1:02x}", f"290 poke {a('level')} {args.level:02x}", f"290 poke {a('round')} {args.round:02x}", f"290 poke {a('wins')} {6 * args.round:02x}",
         f"290 poke {a('ups')} " + " ".join([f"{args.ups:02x}"] * 4), "300 press P1 Button 1", "304 release P1 Button 1", f"340 poke {a('autopilot')} 01"]
    seconds = args.seconds or LENGTH[track - 1]
    end = 340 + seconds * 60
    for f in range(560, end, 20):
        s += [f"{f} peek {a(n)} {k}" for n, k in (("car_xh", 4), ("car_yh", 4), ("r_out", 4), ("r_progl", 8), ("r_fin", 4), ("clock", 4), ("lag_frames", 2))]
        if args.snaps and f % 400 == 0:
            s.append(f"{f} snap")
    s += [f"{end} peek {a(n)} {k}" for n, k in (("r_place", 4), ("r_done", 4), ("r_timel", 16), ("r_wp", 4))] + [f"{end + 2} exit"]
    (d / "script.txt").write_text("\n".join(s) + "\n")
    r = subprocess.run([str(ROOT / "tests/run.sh"), str(d / "script.txt"), str(d), str(seconds + 10)], capture_output=True, text=True)
    log = {}
    for line in (d / "log.txt").read_text().splitlines():
        w = line.split()
        if len(w) > 2 and re.fullmatch(r"[0-9a-fA-F]{4}", w[1]):
            log.setdefault(int(w[1], 16), []).append((int(w[0]), [int(x, 16) for x in w[2:]]))
    return log, r


def report(track, log, sym):
    last = lambda n: log[sym[n]][-1][1]
    place, done = last("r_place"), last("r_done")
    t = last("r_timel")
    fin = last("r_fin")
    name = ["you", "blue", "gold", "viper"]
    clock = last("clock")
    race = clock[0] + 256 * clock[1]
    lag = last("lag_frames")[0] + 256 * last("lag_frames")[1]
    outs = [sum(1 for (_, p), (_, q) in zip(log[sym["r_out"]], log[sym["r_out"]][1:]) if not p[c] and q[c]) for c in range(4)]
    print(f"track {track}: {race} frames raced, {lag} late")
    for c in sorted(range(4), key=lambda c: place[c]):
        tm, best = t[c] + 256 * t[4 + c], t[8 + c] + 256 * t[12 + c]
        print(f"   {place[c]} {name[c]:6} laps {done[c]} {'home in' if fin[c] else '-':8}{tm / 60:7.2f} best lap {best / 60:6.2f}  crashes {outs[c]}")
    ok = any(fin) and min(done) >= 4 and lag * 50 <= race and sorted(place) == [1, 2, 3, 4]
    print("   ok" if ok else "   FAILED")
    return ok


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("tracks", nargs="*", type=int)
    ap.add_argument("--out")
    ap.add_argument("--level", type=int, default=1)
    ap.add_argument("--round", type=int, default=0)
    ap.add_argument("--ups", type=int, default=0)
    ap.add_argument("--seconds", type=int, help="of racing; as long as the track needs, if not given")
    ap.add_argument("--snaps", action="store_true")
    args = ap.parse_args()
    out = Path(args.out or tempfile.mkdtemp())
    sym, tracks = symbols(), args.tracks or [1, 2, 3, 4, 5, 6]
    with ThreadPoolExecutor(6) as ex:
        logs = list(ex.map(lambda t: run(t, args, sym, out), tracks))
    good = [report(t, log, sym) for t, (log, _) in zip(tracks, logs)]
    sys.exit(0 if all(good) else 1)


if __name__ == "__main__":
    main()
