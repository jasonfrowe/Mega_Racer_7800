#!/usr/bin/env python3
"""Where the CPU's time goes, by routine, from the a7800 fork's cycle profiler: tools/pcprof.py PROFILE [-n ROWS]

Run the game with A7800_PROFILE=<file>, and A7800_PROFILE_WAIT=1 to start it paused for "prof on" and "prof off" in a
script (tests/run.sh). A routine is a label without a dot in build/racer.sym."""
import argparse
import bisect
import re
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("profile")
    ap.add_argument("-n", type=int, default=30)
    a = ap.parse_args()
    # labels defined at the start of a line in the source, so constants don't count
    code = set()
    for f in (ROOT / "src").rglob("*.asm"):
        code |= set(re.findall(r"^([A-Za-z_]\w*)\s*(?:;.*|\.byte.*)?$", f.read_text(), re.M))
    labels = sorted((int(m[2], 16), m[1]) for m in re.finditer(r"^(\S+)\s+([0-9a-f]{4})\s", (ROOT / "build/racer.sym").read_text(), re.M)
                    if m[1] in code and int(m[2], 16) >= 0x4000)
    at = [x for x, _ in labels]
    head, by = {}, defaultdict(int)
    for line in open(a.profile):
        p = line.split()
        if not p or p[0] == "#":
            continue
        if len(p) == 2:
            head[p[0]] = int(p[1], 16) if p[0] == "minsp" else int(p[1])
        else:
            pc = int(p[1], 16)
            i = bisect.bisect_right(at, pc) - 1
            by[labels[i][1] if i >= 0 else f"${pc:04x}"] += int(p[2])
    n = max(head.get("frames", 1), 1)
    total, dma = head["cycles"] / n, head.get("dma", 0) / n
    print(f"{n} frames of {total:.0f} cycles: DMA {dma:.0f}, CPU {total - dma:.0f}; lowest SP ${head.get('minsp', 255):02x}")
    for name, c in sorted(by.items(), key=lambda kv: -kv[1])[:a.n]:
        print(f"  {name:20} {c / n:7.0f}  {100 * c / n / (total - dma):5.1f}%")


if __name__ == "__main__":
    main()
