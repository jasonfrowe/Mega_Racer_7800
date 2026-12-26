#!/usr/bin/env python3
"""Turns tools/track_specs.py into the six track banks: src/gen/trackN.bin (16K each, at $8000).

  .venv/bin/python tools/tracks.py [--png DIR] [N ...]

A world is 512 x 384 square pixels: 256 x 384 of MARIA's 160A pixels, 24 rows of 64 cells (a byte, 16 lines).
The road is the background colour, so it costs MARIA nothing. The rest is runs of cells, each a direct-mode object.

The bank (docs/ENGINE.md; src/track.asm has the same addresses):
  $8000 graphics       $A000 graphics         (a cell's line n, from the top, is at page +15-n)
  $9000 the distance field, 48 rows of 64: signed quarter px to the nearest wall at each 8 px
  $9C00 path x lo, x hi, y lo, y hi (1/128 px)
  $B000 path heading, room left, room right, speed
  $B400 objects: x, lo, palette|width, hi; $B800 first object of each row; $B820 the info block; $B900 256 - each object's width
"""
import argparse
import json
import math
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import racing_line as rl  # noqa: E402
from track_specs import THEMES, TRACKS  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
# Where the 7800 wants other colours than the original's
THEMES["park"].update(road=(92, 92, 92))
THEMES["desert"].update(road=(103, 103, 103))
THEMES["snow"].update(ground=(240, 240, 240), road=(150, 185, 235), barrier=((30, 70, 190), (240, 90, 60)))
THEMES["neon"].update(ground=(48, 22, 92), road=(34, 34, 40), barrier=((240, 50, 170), (60, 210, 250)))
THEMES["lava"].update(ground=(96, 30, 16), road=(70, 70, 70), barrier=((250, 140, 30), (180, 40, 20)))
W, H = 512, 384
BARRIER = 7
YY, XX = np.mgrid[0:H, 0:W].astype(float)
YY += .5; XX += .5
PAL = np.array(json.loads((ROOT / "tools/a7800_ntsc_palette.json").read_text())["rgb"], float)


def colour(rgb):
    """The nearest 7800 colour"""
    rgb = np.array(rgb, float)
    d = ((PAL - rgb) ** 2 * (0.3, 0.5, 0.2)).sum(1)
    if np.ptp(rgb) > 24:                      # a colour, not a grey
        d[:16] += 1e6
    return int(d.argmin())


def blur(a, sigma):
    r = int(sigma * 3) + 1
    k = np.exp(-np.arange(-r, r + 1) ** 2 / (2 * sigma ** 2))
    k /= k.sum()
    for ax in (0, 1):
        a = np.apply_along_axis(lambda v: np.convolve(np.pad(v, r, mode="edge"), k, "valid"), ax, a)
    return a


def spline(pts, closed=True, step=2.0):
    p = np.array(pts, float)
    n, out = len(p), []
    for i in range(n if closed else n - 1):
        a, b, c, d = (p[(i + k) % n] if closed else p[min(max(i + k, 0), n - 1)] for k in (-1, 0, 1, 2))
        m = max(2, int(np.linalg.norm(c - b) / step))
        t = np.linspace(0, 1, m, endpoint=False)[:, None]
        out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    if not closed:
        out.append(p[-1:])
    return np.concatenate(out)


def near(pts):
    best = np.full((H, W), 1e9)
    for i in range(0, len(pts), 32):
        q = pts[i:i + 32]
        best = np.minimum(best, ((XX[..., None] - q[:, 0]) ** 2 + (YY[..., None] - q[:, 1]) ** 2).min(-1))
    return np.sqrt(best)


def shape(spec):
    """(px inside the road's edge, a guide for the racing line). There's no verge: the barrier is the edge."""
    if "layout" in spec:
        from trackdata import Track
        t = Track(ROOT / "tracks" / spec["layout"])
        guide = np.array(json.loads((t.folder / "waypoints.json").read_text()), float)
        free, seen = rl.distance_field(t.walls()) > 3, np.zeros((H, W), bool)
        stack = [(int(guide[0][1]), int(guide[0][0]))]
        while stack:
            y, x = stack.pop()
            if 0 <= y < H and 0 <= x < W and free[y, x] and not seen[y, x]:
                seen[y, x] = True
                stack += [(y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)]
        seen = (rl.distance_field(seen) <= 3) & ~t.walls()
        road = blur(rl.distance_field(~seen) - rl.distance_field(seen), 5)
    else:
        guide = spline(spec["line"])
        road = spec.get("width", 54) / 2 + spec.get("verge", 0) / 2 - near(guide)
    if "gate" in spec:
        road = np.maximum(road, 15 - near(spline(spec["gate"]["lane"], closed=False)))
    return road, guide


# ---------------------------------------------------------------- the picture
# What a pixel is; ROAD is the background colour. A cell has one palette, so three of the rest:
ROAD, GROUND, BAR, LIGHT, DARK, LEAF, WHITE, BLACK, PAD = range(9)
PALETTES = [(GROUND, BAR, LIGHT), (GROUND, DARK, LEAF), (WHITE, BLACK, PAD)]

TREES = dict(
    oak="""
..####..
.######.
###oo###
##oooo##
##ooooo#
#oooooo#
##ooo#o#
##oooo##
#o#ooo##
##oo#o##
###oo###
.######.
.######.
..####..
...##...
........""",
    pine="""
...##...
..#oo#..
..####..
.#o##o#.
.######.
#o#oo#o#
########
#o#oo#o#
##o##o##
########
.#o##o#.
.######.
..#oo#..
...##...
........
........""",
    palm="""
........
.o#..#o.
#oo##oo#
.#ooooo.
..#oo#..
#ooooo##
oo#oo#oo
o#.##.#o
..#oo#..
.#o##oo.
.o#..#o.
..#...#.
........
........
........
........""",
    crate="""
########
#oooooo#
#o#oo#o#
#o#oo#o#
#o#oo#o#
#oooooo#
########
#oooooo#
#o#oo#o#
#o#oo#o#
#o#oo#o#
#oooooo#
########
.#######
........
........""",
    tower="""
oooooooo
o######o
o#o##o#o
o######o
o#o##o#o
o######o
o####o#o
o######o
o#o##o#o
o######o
o#o####o
o######o
oooooooo
........
........
........""",
    rock="""
........
...###..
..#oo##.
.#oooo##
.#ooo###
#ooo####
#oo#####
.#######
.######.
..####..
........
........
........
........
........
........""")


def paint(n, spec, road, path):
    """The class of each 160A pixel, 384 x 256"""
    c = np.full((H, W), ROAD)
    out = -road
    c[out > 0] = GROUND
    # The stripes are whole cells, so that an edge's shapes repeat: along the walls that run across the screen
    # two cells of each, and a row of each down the others.
    stripe = ((XX // 16 + YY // 16) % 2 == 0)
    wall = (out > 0) & (out <= BARRIER)
    c[wall & stripe], c[wall & ~stripe] = BAR, LIGHT
    c = c[:, ::2].copy()                      # 160A pixels
    r2 = np.maximum(road[:, ::2], road[:, 1::2])
    x2, y2 = XX[:, ::2] + .5, YY[:, ::2]

    # the start: squares across the road, and the grid's boxes
    x0, y0, h0 = path["x"][0], path["y"][0], round(path["h"][0] / 64) * math.pi / 2
    fx, fy = -math.sin(h0), -math.cos(h0)
    u, v = (x2 - x0) * fx + (y2 - y0) * fy, (x2 - x0) * -fy + (y2 - y0) * fx
    here = (np.abs(v) < 60) & (r2 > 0) & (np.hypot(x2 - x0, y2 - y0) < 60)
    line = here & (u >= -4) & (u < 4)
    c[line] = WHITE
    c[line & ((np.floor(u / 4) + np.floor(v / 4)) % 2 == 0)] = BLACK
    for slot in range(4):
        back, side = 24 + 24 * (slot >> 1), 10 if slot & 1 else -10
        front = (np.abs(v - side) < 7) & (np.abs(u + back - 11) < 1.01)
        c[front & (r2 > 1) & (c == ROAD)] = WHITE

    for i, lane in path["pads"]:              # chevrons that point the way
        h = path["h"][i] * 2 * math.pi / 256
        fx, fy = -math.sin(h), -math.cos(h)
        cx, cy = path["x"][i] - fy * lane, path["y"][i] + fx * lane
        a, b = (x2 - cx) * fx + (y2 - cy) * fy, (x2 - cx) * -fy + (y2 - cy) * fx
        pad = (np.abs(a) < 12) & (np.abs(b) < 10)
        c[pad] = np.where(((a + np.abs(b) * 0.8 + 40) % 8) < 4, PAD, BLACK)[pad]

    # scenery, on whole cells so that it repeats
    tree = np.array([[".#o".index(ch) for ch in row] for row in TREES[THEMES[spec["theme"]]["prop"]].strip().split("\n")])
    rng = np.random.default_rng(n)
    free = (out[:, ::2] > BARRIER + 1).reshape(24, 16, 64, 4).all((1, 3))
    dense = 0.34
    for r in range(24):
        x = r & 1
        while x < 62:
            if free[r, x:x + 2].all() and rng.random() < dense:
                cell = c[r * 16:r * 16 + 16, x * 4:x * 4 + 8]
                cell[tree == 1], cell[tree == 2] = DARK, LEAF
                x += 1
            x += 2
    return c


LEVEL = 8       # px of a cell's 64 that may change to make it level, on a track with too many shapes


def cells_of(c, rgb, level_off=False):
    """Each cell's palette (None: any, it's plain ground; -1: empty) and 16 bytes, bottom line first"""
    pal, data = {}, {}
    dist = ((rgb[:, None] - rgb[None]) ** 2).sum(-1)
    for r in range(24):
        for x in range(64):
            px = c[r * 16:r * 16 + 16, x * 4:x * 4 + 4]
            used = np.unique(px)
            if (used == ROAD).all():
                pal[r, x], data[r, x] = -1, bytes(16)
                continue
            best = None
            for p, cols in enumerate(PALETTES):
                have = np.array((ROAD,) + cols)
                d = dist[px][:, :, have]
                e = d.min(-1).sum()
                if best is None or e < best[0]:
                    best = (e, p, d.argmin(-1))
            _, p, v = best
            if p != 2:                        # slivers of a pixel or two aren't worth a shape of their own
                for solid in (0, 1):
                    if (v != solid).sum() < 7:
                        v = np.full((16, 4), solid)
                        used = {ROAD, GROUND}
            if p == 0 and level_off:                        # nearly level: level. One that slopes a line, drawn over and over, makes a saw
                level = np.array([np.bincount(line).argmax() for line in v])[:, None].repeat(4, 1)
                if (v != level).sum() <= LEVEL:
                    v = level
            b = v[:, 0] << 6 | v[:, 1] << 4 | v[:, 2] << 2 | v[:, 3]
            pal[r, x] = None if set(used) <= {ROAD, GROUND} else p
            data[r, x] = bytes(b[::-1].astype(np.uint8))
            if not any(data[r, x]):
                pal[r, x] = -1
    return pal, data


def spans_of(pal, data, gap=2):
    """Stretches of a row that one palette can draw, with holes of at most gap empty cells: (row, first, palette, cells)"""
    out = []
    for r in range(24):
        run = None
        for x in range(65):
            p = pal[r, x] if x < 64 else -1
            if run and (x == 64 or (p == -1 and all(pal.get((r, x + k), -1) == -1 for k in range(gap + 1)))
                        or (p not in (None, -1) and run[2] is not None and p != run[2])):
                while run[3][-1] == bytes(16):
                    run[3].pop()
                out.append(run)
                run = None
            if x == 64 or (run is None and p == -1):
                continue
            if run is None:
                run = [r, x, None, []]
            if p not in (None, -1):
                run[2] = p
            run[3].append(data[r, x])
    for o in out:
        o[2] = o[2] or 0
    return out


def merge(pal, data, k):
    """Draws k of the edge's cells as others that look much the same, the likest first"""
    keys = [q for q in pal if pal[q] == 0]
    u = sorted({data[q] for q in keys})
    a = np.frombuffer(b"".join(u), np.uint8).reshape(len(u), 16)
    v = np.stack([a >> 6, a >> 4 & 3, a >> 2 & 3, a & 3], -1).reshape(len(u), 64)
    a, b = v[:, None], v[None]
    # a kerb's stripe out of place shows much less than a bit of kerb in the grass, or a notch in the road's edge
    d = (a != b).sum(-1) + 3. * ((a < 2) != (b < 2)).sum(-1) + 3. * ((a == 0) != (b == 0)).sum(-1)
    np.fill_diagonal(d, np.inf)
    to, worst = np.arange(len(u)), 0
    for _ in range(k):
        i, j = divmod(int(d.argmin()), len(u))
        worst = d[i, j]
        d[j], d[:, j] = np.inf, np.inf        # j is drawn as i, which stays as it is
        to[j] = i
    for j in range(len(u)):
        while to[to[j]] != to[j]:
            to[j] = to[to[j]]
    sub = {u[j]: u[to[j]] for j in range(len(u))}
    return {q: sub.get(data[q], data[q]) if pal[q] == 0 else data[q] for q in data}, int(worst)


def pack(spans, extra, price):
    """Cuts the spans into objects and lays their cells out in two blocks of 256 columns. An object costs as much
    as price new columns. Returns ({block: columns}, [(row, first, palette, length, block, column)], where the extras are)"""
    ids = {}
    enc = lambda cells: "".join(chr(1 + ids.setdefault(c, len(ids))) for c in cells)
    text = {0x80: "", 0xA0: ""}

    def place(q, only=None):
        for b, t in text.items():
            if only not in (None, b):
                continue
            i = t.find(q)
            if i >= 0:
                return b, i
        best = None
        for b, t in text.items():
            if only not in (None, b):
                continue
            k = next((k for k in range(min(len(q), len(t)), 0, -1) if t.endswith(q[:k])), 0)
            if len(t) + len(q) - k <= 256 and (best is None or k > best[1]):
                best = b, k
        if best is None:
            return None
        b, k = best
        i = len(text[b]) - k
        text[b] += q[k:]
        return b, i

    ex = [place(enc(e), 0xA0) for e in extra]
    objs = []
    for r, x, p, cells in sorted(spans, key=lambda o: (o[2] != 1, -len(o[3]))):
        q = enc(cells)
        cost, cut = [0] + [1e9] * len(q), [0] * (len(q) + 1)
        for j in range(1, len(q) + 1):
            for i in range(max(0, j - 31), j):
                w = q[i:j]
                new = 0 if any(w in t for t in text.values()) else len(w)
                if cost[i] + price + new + 0.02 * (j - i) < cost[j]:
                    cost[j], cut[j] = cost[i] + price + new + 0.02 * (j - i), i
        j, parts = len(q), []
        while j:
            parts.append((cut[j], j))
            j = cut[j]
        for i, j in reversed(parts):
            at = place(q[i:j])
            if at is None:
                return None
            objs.append((r, x + i, p, j - i, *at))
    cell = {chr(1 + v): k for k, v in ids.items()}
    objs.sort(key=lambda o: o[:2])
    return {b: [cell[ch] for ch in t] for b, t in text.items()}, objs, ex


def minimap(road, ink):
    """32 x 48 lines of 160A: 8 cells wide, 3 strips; ink 1 white, 2 black"""
    m = (road > 2).reshape(48, 8, 32, 16).mean((1, 3)) > 0.45
    v = np.where(m, ink, 0)
    b = (v[:, ::4] << 6 | v[:, 1::4] << 4 | v[:, 2::4] << 2 | v[:, 3::4]).astype(np.uint8)
    return [[bytes(b[s * 16:s * 16 + 16, x][::-1]) for x in range(8)] for s in range(3)]


def build(n, png=None):
    spec = TRACKS[n - 1]
    theme = THEMES[spec["theme"]]
    road, guide = shape(spec)
    walls = road < 0.5
    gate = spec.get("gate")
    shut = walls.copy()
    if gate:
        x, y, w, h = gate["rect"]
        shut[y:y + h, x:x + w] = True
        shut |= (near(spline(gate["lane"], closed=False)) < 15) & (spec.get("width", 54) / 2 - near(guide) < 0)
    path = rl.racing_line(guide, shut, spec)
    P = path["n"]
    path["pads"] = [(int(f * P) % P, lane) for f, lane in spec.get("pads", ())]

    # 7800 colours. The ground's darker and lighter shades are for the scenery.
    prop = dict(oak=((20, 84, 28), (96, 180, 64)), palm=((120, 84, 40), (84, 150, 50)), crate=((60, 60, 70), (226, 160, 40)),
                pine=((14, 70, 60), (60, 140, 110)), tower=((20, 90, 130), (250, 220, 90)), rock=((50, 16, 10), (170, 90, 60)))[theme["prop"]]
    rgb = {ROAD: theme["road"], GROUND: theme["ground"], BAR: theme["barrier"][0], LIGHT: theme["barrier"][1],
           DARK: prop[0], LEAF: prop[1], WHITE: (236, 236, 236), BLACK: (20, 20, 24), PAD: theme.get("pad", (60, 220, 255))}
    code = {k: colour(v) for k, v in rgb.items()}
    real = np.array([PAL[code[k]] for k in range(9)])

    c = paint(n, spec, road, path)
    pal, data = cells_of(c, real)
    mini = minimap(road, 2 if spec["theme"] == TRACKS[3]["theme"] else 1)      # black on the snow
    best = None
    for merged in range(0, 400, 10):               # as few cells changed as it takes, for objects of a fair length
        if merged == 10:
            pal, data = cells_of(c, real, True)
        less, worst_px = merge(pal, data, merged) if merged else (data, 0)
        spans = spans_of(pal, less)
        for price in (12, 9, 7, 5, 4, 3):
            best = pack(spans, mini, price)
            if best:
                break
        if best:
            break
    if not best or len(best[1]) > 255:
        sys.exit(f"track {n}: too many shapes ({len(best[1]) if best else 'columns'})")
    cols, runs, ex = best

    # the most display list bytes that a view needs, for the buffers in RAM
    rowobj = [[(o[1] * 4, o[3] * 4) for o in runs if o[0] == r] for r in range(24)]
    seen = lambda r, cam: sum(1 for x, w in rowobj[r] if x < cam + 160 and x + w > cam) if r < 24 else 0
    worst = max(sum(seen(r + k, cam) for k in range(14)) for r in range(11) for cam in range(0, 97, 2))
    zone = max(seen(r, cam) for r in range(24) for cam in range(97))

    bank = bytearray(0x4000)
    for b, block in cols.items():
        for i, col in enumerate(block):
            for ln in range(16):
                bank[(b - 0x80 + ln) * 256 + i] = col[ln]
    put = lambda at, v: bank.__setitem__(slice(at - 0x8000, at - 0x8000 + len(v)), bytes(v))

    d = rl.distance_field(walls) - rl.distance_field(~walls)
    d = np.where(d > 0, d - .5, d + .5)
    near_in = np.clip(np.round(d[::8, ::8] * 4), -120, 120).astype(int)
    put(0x9000, (near_in & 255).astype(np.uint8).tobytes())
    px, py = path["x"] * 128, path["y"] * 128
    ang = (-64 - path["h"]) & 255             # the math unit's: 0 right, 64 down
    for at, v in ((0x9C00, px & 255), (0x9D00, px >> 8), (0x9E00, py & 255), (0x9F00, py >> 8),
                  (0xB000, ang), (0xB100, path["l"]), (0xB200, path["r"]), (0xB300, path["v"])):
        put(at, [int(q) for q in v])
    first = [next((i for i, o in enumerate(runs) if o[0] >= r), len(runs)) for r in range(25)]
    put(0xB400, [o[1] * 4 for o in runs])
    put(0xB500, [o[5] for o in runs])
    put(0xB600, [o[2] << 5 | (-o[3] & 31) for o in runs])
    put(0xB700, [o[4] for o in runs])
    put(0xB800, first)
    pads = (path["pads"] + [(255, 0)] * 4)[:4]
    if gate:
        pt = lambda p: int(np.argmin(np.hypot(path["x"] - p[0], path["y"] - p[1])))
        g = [gate["rect"][0] // 2, gate["rect"][1] // 2, pt(gate["lane"][0]), pt(gate["lane"][-1])]
    else:
        g = [0, 0, 0, 0]
    info = [P] + [v & 255 for p in pads for v in p] + g
    info += [theme.get("grip", 72), spec.get("oil", 2), spec.get("tornado", 0), spec.get("laps", 5)]
    info += [code[ROAD]] + [code[k] for p in PALETTES for k in p]
    info += [v for e in ex for v in e]        # the small map: block, column
    put(0xB820, info)
    put(0xB900, [256 - o[3] * 4 for o in runs])
    put(0xB850, spec["name"].center(20).encode())
    (ROOT / f"src/gen/track{n}.bin").write_bytes(bank)

    if png:
        im = np.zeros((H, 256, 3))
        im[:] = real[ROAD]
        for o in runs:
            for k, col in enumerate(cols[o[4]][o[5]:o[5] + o[3]]):
                for ln in range(16):
                    b = col[15 - ln]
                    for q in range(4):
                        v = b >> (6 - 2 * q) & 3
                        if v:
                            im[o[0] * 16 + ln, o[1] * 4 + k * 4 + q] = real[PALETTES[o[2]][v - 1]]
        Image.fromarray(im.astype(np.uint8)).resize((W, H), 0).save(Path(png) / f"track{n}.png")
    used = sum(len(v) for v in cols.values())
    return (f"track {n} {spec['name']}: {len(runs)} objects, {used} of 512 columns, at {price} an object, {merged} cells merged (by {worst_px}: a pixel 1, a notch 7); at most {worst} in view, {zone} in a zone; "
            f"{P} points, slowest {path['v'].min() / 64:.2f}, room {min(path['l'].min(), path['r'].min())}", worst, zone)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("tracks", nargs="*", type=int)
    ap.add_argument("--png")
    a = ap.parse_args()
    if a.png:
        Path(a.png).mkdir(parents=True, exist_ok=True)
    which = a.tracks or range(1, 7)
    with ProcessPoolExecutor(6) as pool:
        for line, worst, zone in pool.map(build, which, [a.png] * len(which)):
            print(line, flush=True)


if __name__ == "__main__":
    main()
