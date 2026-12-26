#!/usr/bin/env python3
"""Draws the sprites and the font: src/gen/sprites.bin (4K at $C000), src/gen/font.bin (2K at $7000), src/gen/sprites.asm.

  .venv/bin/python tools/sprites.py [--png FILE]

A sprite is 160A: 4 pixels a byte, twice as wide as tall, in strips of 16 lines. Colours are 1-3 of its palette:
the cars' palettes are (body, white, black), the things' (yellow, white, black). Drawn at 8 x 8 a square pixel, then sampled.
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
S = 8
FONT = "/System/Library/Fonts/Supplemental/Impact.ttf"
CLEAR, A, WHITE, BLACK = 0, 1, 2, 3


class Pic:
    """A picture in square pixels, w a multiple of 8 and h of 16; its colours are 0-3"""
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.im = Image.new("P", (w * S, h * S))
        self.d = ImageDraw.Draw(self.im)

    def disc(self, x, y, r, c, ry=None):
        ry = r if ry is None else ry
        self.d.ellipse([(x - r) * S, (y - ry) * S, (x + r) * S, (y + ry) * S], fill=c)
        return self

    def poly(self, pts, c):
        self.d.polygon([(x * S, y * S) for x, y in pts], fill=c)
        return self

    def rect(self, x0, y0, x1, y1, c):
        self.d.rectangle([x0 * S, y0 * S, x1 * S - 1, y1 * S - 1], fill=c)
        return self

    def done(self, turn=0, centre=None):
        """160A pixels: for each, the colour with the most of it, black and white favoured a little less than nothing"""
        a = np.asarray(self.im)
        yy, xx = np.mgrid[0:self.h * S, 0:self.w * S]
        if turn:
            cx, cy = centre or (self.w * S / 2, self.h * S / 2)
            c, s = math.cos(turn), math.sin(turn)
            u, v = xx + .5 - cx, yy + .5 - cy
            sx, sy = np.floor(cx + u * c + v * s).astype(int), np.floor(cy - u * s + v * c).astype(int)
            ok = (sx >= 0) & (sy >= 0) & (sx < self.w * S) & (sy < self.h * S)
            a = np.where(ok, a[sy.clip(0, self.h * S - 1), sx.clip(0, self.w * S - 1)], 0)
        n = np.stack([(a == k).reshape(self.h, S, self.w // 2, 2 * S).mean((1, 3)) for k in range(4)], -1)
        solid = n[..., 1:].sum(-1) >= 0.5
        return np.where(solid, n[..., 1:].argmax(-1) + 1, 0)


# ---------------------------------------------------------------- the cars, nose to the right at angle 0

def car():
    p = Pic(16, 16)                           # 16 long, 11 wide
    for x0, x1 in ((2, 6), (10, 13.6)):       # wheels
        p.rect(x0, 2, x1, 5, BLACK).rect(x0, 11, x1, 14, BLACK)
    p.rect(0.6, 3, 2.8, 13, WHITE)            # wings
    p.rect(13.6, 4, 15.6, 12, WHITE)
    p.poly([(2, 5), (9, 5), (15, 7), (15, 9), (9, 11), (2, 11)], A)
    p.rect(6.4, 6.4, 9.2, 9.6, WHITE)
    return p


def cars():
    p = car()
    return [p.done(2 * math.pi * k / 32) for k in range(32)]


def oil():
    p = Pic(24, 16)
    for x, y, r, ry in ((11, 8, 9, 5.5), (17, 9, 5.5, 4), (6, 10, 4.5, 3.5), (13, 4.6, 5, 3)):
        p.disc(x, y, r, BLACK, ry)
    return p.rect(8, 6, 12, 7, WHITE).rect(16, 8, 18, 9, WHITE).done()


def rimmed(a):
    s = np.pad(a > 0, 1)
    rim = (s[:-2, 1:-1] | s[2:, 1:-1] | s[1:-1, :-2] | s[1:-1, 2:]) & (a == 0)
    return np.where(rim, BLACK, a)


def text_art(rows):
    a = np.array([[".AWB".index(c) for c in r.ljust(8, ".")] for r in rows.strip("\n").split("\n")])
    return np.vstack([a, np.zeros((16 - len(a), 8), int)])


WRENCH = """
.BB..BB.
BWWBBWWB
BWB..BWB
BWWBBWWB
BWWWWWWB
.BWWWWB.
..BWWB..
..BWWB..
..BWWB..
..BWWB..
..BWWB..
.BWWWWB.
BWWBBWWB
BWB..BWB
BWWBBWWB
.BB..BB."""
CAN = """
...BB...
..BWWB..
.BBBBBB.
.BAAAAB.
.BAWWAB.
.BAAWAB.
.BAWAAB.
.BWWWWB.
.BAAWAB.
.BAWAAB.
.BAWAAB.
.BAAAAB.
.BAAAAB.
.BBBBBB."""


YOU = """
.....BB.....
....BAAB....
...BAAAAB...
..BAAAAAAB..
..BBBAABBB..
....BAAB....
....BBBB....
BBBBBBBBBBBB
WBWBWWWBWBWB
WBWBWBWBWBWB
WBWBWBWBWBWB
BWBBWBWBWBWB
BWBBWBWBWBWB
BWBBWWWBWWWB
BBBBBBBBBBBB
............"""


def you():
    """Points up at the player's car on the grid"""
    return np.array([[".AWB".index(c) for c in r] for r in YOU.strip("\n").split("\n")])


def coin(w):
    p = Pic(16, 16).disc(8, 8, w, A, 6)
    if w > 3:
        p.rect(7, 4.6, 9, 11.4, WHITE)
    return rimmed(p.done())


def smoke(k):
    return Pic(8, 16).disc(4, 8, (2.4, 3.6, 2.8)[k], WHITE).done()


def spark(k):
    n = (4, 2.4)[k]
    return Pic(8, 16).poly([(4, 8 - n), (4 + n, 8), (4, 8 + n), (4 - n, 8)], A).disc(4, 8, 1.2, WHITE).done()


def boom(k):
    p, r = Pic(32, 32), np.random.default_rng(9)
    big = (9, 14, 15)[k]
    for c, share in ((BLACK, 1), (A, 0.8), (WHITE, 0.45)):
        if k == 2 and c == WHITE:
            continue
        for i in range(9):
            t, q = i * 0.7 + k * 0.4, big * 0.52 * r.uniform(0.7, 1.1)
            p.disc(16 + q * math.cos(t), 16 + q * math.sin(t), big * 0.42 * share + 0.6, c)
        if k < 2:
            p.disc(16, 16, big * 0.7 * share, c)
    a = p.done()
    if k == 2:
        a[np.add.outer(np.arange(32), np.arange(16)) % 2 == 0] = 0
    return a


def tornado(k):
    p = Pic(16, 32)
    for i in range(13):
        y, w = 5 + i * 1.9, 7.4 - i * 0.5
        p.disc(8 + 1.3 * math.sin(i * 0.9 + k * 2.1), y, w, (WHITE, A, BLACK)[(i + k) % 3], 1.3)
    return p.done()


def heli(k):
    p = Pic(32, 32).rect(15, 16, 17, 30, A).rect(10, 27, 22, 30, BLACK)
    p.disc(16, 13, 6, BLACK, 9).disc(16, 13, 5, A, 8).disc(16, 9, 3.6, WHITE, 3)
    t = (0.35, 0.35 + math.pi / 4)[k]
    for q in range(2):
        c, s = math.cos(t + q * math.pi / 2), math.sin(t + q * math.pi / 2)
        p.poly([(16 + 15 * c - s, 13 + 15 * s + c), (16 + 15 * c + s, 13 + 15 * s - c), (16 - 15 * c + s, 13 - 15 * s - c), (16 - 15 * c - s, 13 - 15 * s + c)], BLACK)
    return p.done()


def gate():
    p = Pic(32, 16).rect(0, 4, 32, 12, BLACK)
    for i in range(-1, 5):
        p.poly([(i * 8, 11), (i * 8 + 4, 11), (i * 8 + 8, 5), (i * 8 + 4, 5)], A)
    return p.done()


def word(text, w, h, slant=0, tall=None):
    """Big letters, lit across the middle, with a rim"""
    f = ImageFont.truetype(FONT, 400)
    m = Image.new("L", (2400, 700))
    ImageDraw.Draw(m).text((40, 20), text, font=f, fill=255)
    m = m.crop(m.getbbox()).resize(((w - 6 - slant) * S, (h - 4) * S))
    full = Image.new("L", (w * S, h * S))
    full.paste(m, (3 * S, 2 * S))
    if slant:
        full = full.transform(full.size, Image.Transform.AFFINE, (1, slant / h, -slant * S, 0, 1, 0))
    k = np.asarray(full).reshape(h, S, w // 2, 2 * S).mean((1, 3)) > 127
    a = np.where(k, A, 0)
    a[int(h * .42):int(h * .55)][k[int(h * .42):int(h * .55)]] = WHITE
    a = rimmed(a)
    return a


# 3 x 7 letters: seven rows of three bits, as octal
LETTERS = {
    "0": "7555557", "1": "2622227", "2": "7117447", "3": "7113117", "4": "5557111", "5": "7447117", "6": "7447557", "7": "7111222",
    "8": "7557557", "9": "7557117", "A": "2557555", "B": "6556556", "C": "3444443", "D": "6555556", "E": "7446447", "F": "7446444",
    "G": "3445553", "H": "5557555", "I": "7222227", "J": "1111152", "K": "5566655", "L": "4444447", "M": "5777555", "N": "6555555",
    "O": "2555552", "P": "6556444", "Q": "2555573", "R": "6556555", "S": "3443116", "T": "7222222", "U": "5555557", "V": "5555552",
    "W": "5557775", "X": "5522255", "Y": "5552222", "Z": "7112447", "!": "2222202", "?": "7113202", ".": "0000002", ",": "0000024",
    ":": "0020020", "-": "0007000", "/": "1112444", "'": "2200000", "+": "0027200", "(": "1222221", ")": "4222224", "*": "0525250",
    ">": "4212400", "<": "1246421", "=": "0070700", "&": "5577275", "#": "0777770", "@": "0070000",
}
# & a wrench; # a full pip; @ an empty one

# two cells each: $% a heart (a try in reserve), [] one that's used
HEARTS = {"$%": (".#.#.", "#####", "#####", "#####", ".###.", "..#.."), "[]": (".#.#.", "#.#.#", "#...#", "#...#", ".#.#.", "..#..")}


def font():
    """Code c: ASCII 32-95 in colour 1; 64 more in colour 2; 128 more in colour 3. A page a line, the bottom one first"""
    f = np.zeros((8, 256), np.uint8)
    for ink in range(3):
        for i in range(64):
            rows = LETTERS.get(chr(32 + i), "0000000")
            for y, r in enumerate(rows):
                b = sum(((int(r) >> (2 - x)) & 1) * (ink + 1) << (6 - 2 * x) for x in range(3))
                f[7 - y, ink * 64 + i] = b
        for pair, rows in HEARTS.items():
            for y, r in enumerate(rows):
                for c, half in zip(pair, (r[:4], r[4:])):
                    f[7 - y, ink * 64 + ord(c) - 32] = sum((ink + 1) << (6 - 2 * x) for x, q in enumerate(half) if q == "#")
    # 192-196: the DRS bar, 0-4 pixels of colour 2 over colour 3's line; 197: solid colour 3
    for k in range(5):
        for y in range(1, 6):
            f[7 - y, 192 + k] = sum((2 if x < k else (3 if y in (1, 5) else 0)) << (6 - 2 * x) for x in range(4))
    return f.tobytes()


FRAMES = [("CAR", cars), ("OIL", lambda: [oil()]), ("WRENCH", lambda: [text_art(WRENCH)]), ("COIN", lambda: [coin(w) for w in (6, 4.4, 2)]),
          ("CAN", lambda: [text_art(CAN)]), ("YOU", lambda: [you()]), ("SMOKE", lambda: [smoke(k) for k in range(3)]), ("SPARK", lambda: [spark(k) for k in range(2)]),
          ("DOT", lambda: [Pic(8, 16).rect(2, 6, 6, 10, A).done()]), ("BOOM", lambda: [boom(k) for k in range(3)]), ("TORNADO", lambda: [tornado(k) for k in range(2)]), ("HELI", lambda: [heli(k) for k in range(2)]),
          ("GATE", lambda: [gate()]), ("N1", lambda: [word("1", 16, 32)]), ("N2", lambda: [word("2", 24, 32)]), ("N3", lambda: [word("3", 24, 32)]),
          ("GO", lambda: [word("GO!", 48, 32)]), ("MEGA", lambda: [word("MEGA", 104, 32, 8)]), ("RACER", lambda: [word("RACER", 128, 32, 8)])]

TALL = ("BOOM", "TORNADO", "HELI")                              # of those in the world, two strips high


def main():
    bank, at, asm = np.zeros((16, 256), np.uint8), 0, ["; Generated by tools/sprites.py. Do not edit.", ""]
    lo, wid, strips, shown, seen, top, end = [], [], [], [], {}, [], []
    for name, make in FRAMES:
        asm.append(f"IMG_{name} = {len(lo)}")
        pics = make()
        if name in TALL:                                # the tops, then the bottoms: draw_tall
            assert all(a.shape[0] == 32 for a in pics), name
            pics = [a[:16] for a in pics] + [a[16:] for a in pics]
        for a in pics:
            h, w = a.shape
            assert h % 16 == 0 and w % 4 == 0 and w // 4 <= 31, name
            b = (a[:, ::4] << 6 | a[:, 1::4] << 4 | a[:, 2::4] << 2 | a[:, 3::4]).astype(np.uint8)
            key = b.tobytes() + bytes([w // 4])
            if key not in seen:
                seen[key] = at
                for s in range(h // 16):
                    if at + w // 4 > 256:
                        sys.exit(f"{name}: no room for the sprites")
                    bank[:, at:at + w // 4] = b[s * 16:s * 16 + 16][::-1]
                    at += w // 4
            used = np.flatnonzero(a.any(1))             # one strip: the lines with anything in them
            top.append(int(used[0]) if h == 16 else 0); end.append(int(used[-1]) if h == 16 else 15)
            lo.append(seen[key]); wid.append(w // 4); strips.append(h // 16)
            shown.append((name, a))
    row = lambda n, v: asm.extend([n] + ["    .byte " + ",".join(str(int(q)) for q in v[i:i + 16]) for i in range(0, len(v), 16)])
    first = next(i for i, (n, _) in enumerate(shown) if n == "N1")
    assert all(n == 1 for n in strips[:first]), "a picture in the world is too tall for draw_img"
    row("img_lo", lo)
    row("img_half", [2 * w for w in wid])               # half its width, pixels
    row("img_pw", [-w & 31 for w in wid])
    row("img_n", strips)
    row("img_lift", [32 - 8 * n for n in strips])
    row("img_top", top)                                 # its first line with anything in it, and its last
    row("img_end", end)
    (ROOT / "src/gen/sprites.bin").write_bytes(bank.tobytes())
    (ROOT / "src/gen/font.bin").write_bytes(font())
    (ROOT / "src/gen/sprites.asm").write_text("\n".join(asm) + "\n")
    print(f"sprites: {len(lo)} frames, {at} of 256 columns")
    if "--png" in sys.argv:
        cols = {A: (220, 40, 40), WHITE: (240, 240, 240), BLACK: (10, 10, 10)}
        im, x, y = Image.new("RGB", (320, 300), (92, 92, 92)), 2, 2
        for name, a in shown:
            if x + a.shape[1] * 2 > 318:
                x, y = 2, y + 34
            for (yy, xx), v in np.ndenumerate(a):
                if v:
                    c = cols[v] if name in ("CAR", "RACER") or v != A else (240, 200, 60)
                    im.putpixel((x + xx * 2, y + yy), c); im.putpixel((x + xx * 2 + 1, y + yy), c)
            x += a.shape[1] * 2 + 3
        im.resize((960, 900), 0).save(sys.argv[sys.argv.index("--png") + 1])


if __name__ == "__main__":
    main()
