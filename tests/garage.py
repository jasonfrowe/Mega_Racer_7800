#!/usr/bin/env python3
"""What each step of each upgrade does, measured in play, headless: tests/garage.py

Holds the gas down on Mega Oval, with 0 to 4 steps of one part, and reads the car. Fails if a step makes no difference.
Then starts races with more and more fitted, and after more wins, and checks how far on the rivals are."""
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tests"))
from race import symbols  # noqa: E402

PARTS = ("engine", "gearbox", "tyres", "turbo")


def run(sym, out, part, n):
    d = out / f"{PARTS[part]}{n}"
    d.mkdir()
    a = lambda s: f"{sym[s]:x}"
    ups = ["00"] * 4
    ups[part] = f"{n:02x}"
    s = ["300 press P1 Button 1", "304 release P1 Button 1", f"320 poke {a('ups')} {' '.join(ups)}", "330 press P1 Button 1"]
    if part == 2:           # at speed, the wheel hard over
        s += ["560 press P1 Right"]
    if part == 3:           # a full bar, opened
        s += [f"560 poke {a('drs_charge')} f0", "562 press P1 Up", "568 release P1 Up"]
    for f in range(480, 900, 2):
        s += [f"{f} peek {a(v)} {k}" for v, k in (("clock", 2), ("car_spl", 1), ("car_sph", 1), ("car_accl", 1), ("car_hh", 1), ("car_hl", 1), ("drs_timer", 1), ("drs_charge", 1))]
    (d / "s.txt").write_text("\n".join(s + ["901 exit"]) + "\n")
    subprocess.run([str(ROOT / "tests/run.sh"), str(d / "s.txt"), str(d), "20"], capture_output=True)
    log = {}
    name = {f"{sym[v]:04x}": v for v in ("clock", "car_spl", "car_sph", "car_accl", "car_hh", "car_hl", "drs_timer", "drs_charge")}
    for line in (d / "log.txt").read_text().splitlines():
        w = line.split()
        if len(w) > 2 and w[1] in name:
            log.setdefault(name[w[1]], {})[int(w[0])] = [int(x, 16) for x in w[2:]]
    clock = {f: v[0] + 256 * v[1] for f, v in log["clock"].items()}
    speed = {f: log["car_spl"][f][0] + 256 * (log["car_sph"][f][0] - (256 if log["car_sph"][f][0] > 127 else 0)) for f in clock}
    at = lambda t: min(f for f in clock if clock[f] >= t)
    if part == 0:
        return [log["car_accl"][at(20)][0]]
    if part == 1:
        return [speed[at(20)], speed[at(40)]]
    if part == 2:
        h = lambda f: log["car_hl"][f][0] + 256 * log["car_hh"][f][0]
        return [((h(582) - h(572)) & 0xFFFF) * 360 / 65536 / 10]
    timer = [v[0] for v in log["drs_timer"].values()]
    fill = [log["drs_charge"][f][0] for f in sorted(clock) if f > 570 and log["drs_timer"][f][0] == 0]
    rate = max((b - a) for a, b in zip(fill, fill[20:])) / 40 if len(fill) > 20 else -1
    return [max(timer), max(v[0] for v in log["car_accl"].values()), rate]


def rivals(sym, out, level, wins, ups):
    """The three rivals' power on the grid."""
    d = out / f"rivals{level}-{wins}-{sum(ups)}"
    d.mkdir()
    a = lambda s: f"{sym[s]:x}"
    s = [f"290 poke {a('level')} {level:02x}", f"290 poke {a('wins')} {wins:02x}", f"290 poke {a('ups')} " + " ".join(f"{u:02x}" for u in ups),
         "300 press P1 Button 1", "304 release P1 Button 1", f"340 peek {a('r_skill')} 4", "342 exit"]
    (d / "s.txt").write_text("\n".join(s) + "\n")
    subprocess.run([str(ROOT / "tests/run.sh"), str(d / "s.txt"), str(d), "10"], capture_output=True)
    for line in (d / "log.txt").read_text().splitlines():
        w = line.split()
        if len(w) > 2 and w[1] == f"{sym['r_skill']:04x}":
            return [int(x, 16) for x in w[3:6]]


def main():
    sym, out = symbols(), Path(tempfile.mkdtemp())
    jobs = [(p, n) for p in range(4) for n in range(5)]
    with ThreadPoolExecutor(8) as ex:
        got = dict(zip(jobs, ex.map(lambda j: run(sym, out, *j), jobs)))
    good = True
    for p, what in enumerate(("more power than 256", "speed after 20 and 40 frames", "degrees a frame, flat out", "frames open, more power, fill a frame")):
        rows = [got[p, n] for n in range(5)]
        ok = all(b[0] > a[0] for a, b in zip(rows, rows[1:]))
        good &= ok
        print(f"{'ok    ' if ok else 'FAILED'} {PARTS[p]:8} {what}: " + "  ".join("/".join(f"{x:.4g}" for x in r) for r in rows))
    # steps ahead of a new career's rivals: one for each of yours (EASY: half), or 9 for every six wins, if that's more
    fitted = ((0, 0, 0, 0), (1, 0, 0, 0), (1, 1, 1, 1), (4, 2, 1, 3), (4, 4, 4, 4))
    jobs = [(lv, won, u) for lv in (0, 1, 2) for won in (0, 5, 6, 12, 20) for u in fitted]
    with ThreadPoolExecutor(8) as ex:
        got = dict(zip(jobs, ex.map(lambda j: rivals(sym, out, *j), jobs)))
    for lv, name in enumerate(("EASY", "NORMAL", "EXPERT")):
        ok = all([p - q for p, q in zip(got[lv, won, u], got[lv, 0, fitted[0]])] == [2 * max(9 * min(won // 6, 2), sum(u) if lv else sum(u) // 2)] * 3
                 for won in (0, 5, 6, 12, 20) for u in fitted)
        good &= ok
        print(f"{'ok    ' if ok else 'FAILED'} rivals on {name}: power with {', '.join(str(sum(u)) for u in fitted)} steps fitted: "
              + "  ".join("/".join(map(str, got[lv, 0, u])) for u in fitted))
    sys.exit(not good)


if __name__ == "__main__":
    main()
