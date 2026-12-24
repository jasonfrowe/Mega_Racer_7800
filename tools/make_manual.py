#!/usr/bin/env python3
"""Makes the manual's pictures and its PDF: docs/manual/. The text is docs/manual/manual.html, a 5 x 7 inch booklet.

  .venv/bin/python tools/make_manual.py          the pictures, from the game as built, and the PDF (25 s)
  .venv/bin/python tools/make_manual.py --pdf    only the PDF, after a change to manual.html

Needs the a7800 fork, and Google Chrome to print the PDF. Each scene is set up in RAM, and comes out the same every time.
"""
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
sys.path[:0] = [str(ROOT / "tests"), str(ROOT / "tools")]
import sprites  # noqa: E402
from race import symbols  # noqa: E402
from tracks import PAL  # noqa: E402

MAN = ROOT / "docs/manual"
IMG = MAN / "img"
PDF = MAN / "Mega_Racer_7800_Manual_5x7.pdf"
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
SYM = symbols()
PAD = (129, 291, 157, 315)                  # a boost pad on MEGA OVAL, seen from above
TOP, LINES = 9, 231                         # of a picture's 243 lines
THINGS, YOU, GOLD, BLUE, VIPER = (0x1A, 0x0F, 0), (0x43, 0x0F, 0), (0x19, 0x0F, 0), (0x86, 0x0F, 0), (0xC8, 0x0F, 0)


class Scene:
    """A script for tools/emu/play.lua, and the names of the pictures it takes"""
    def __init__(self, track=1):
        self.f, self.s, self.names = 290, [], []
        self.poke("reached", 6).poke("ttrack", track - 1)

    def do(self, cmd):
        self.s.append(f"{self.f} {cmd}")
        return self

    def poke(self, name, *v, at=0):
        return self.do(f"poke {SYM[name] + at:x} " + " ".join(f"{x & 255:02x}" for x in v))

    def wait(self, n):
        self.f += n
        return self

    def tap(self, name="P1 Button 1"):
        return self.wait(4).do(f"press {name}").wait(4).do(f"release {name}").wait(4)

    def shot(self, name):
        self.names.append(name)
        return self.do("snap").wait(1)

    def race(self):
        """To GO, 180 frames on from the start"""
        self.wait(10).tap().wait(20)
        return self

    def run(self):
        with tempfile.TemporaryDirectory() as tmp:
            d = Path(tmp)
            (d / "s.txt").write_text("\n".join(self.s + [f"{self.f + 2} exit"]) + "\n")
            subprocess.run([str(ROOT / "tests/run.sh"), str(d / "s.txt"), tmp, str(self.f // 60 + 5)], capture_output=True)
            pics = sorted((d / "a7800").glob("*.png"))
            assert len(pics) == len(self.names), (self.names, len(pics))
            for n, p in zip(self.names, pics):
                Image.open(p).convert("RGB").crop((0, TOP, 320, TOP + LINES)).save(IMG / f"{n}.png", optimize=True)


def career():
    """A race that's won, the results, the garage"""
    s = Scene().poke("ups", 1, 1, 1, 0).race().wait(20).shot("grid").poke("autopilot", 1).wait(480).shot("race")
    s.poke("wrenches", 7).poke("score", 0xE6, 0).poke("drs_charge", 240).wait(24).shot("hud")
    s.poke("r_skill", 200, 100, 108, 104).wait(60 * 50).poke("autopilot", 0).wait(20).tap()
    s.wait(20).shot("results").wait(30).tap().wait(20)
    return s.poke("wrenches", 9).poke("ups", 3, 1, 2, 0).tap("P1 Down").tap("P1 Down").wait(10).shot("garage")


def table():
    laps = [540, 868, 538, 886, 660, 896]
    s = Scene(2).poke("best_l", *[v & 255 for v in laps]).poke("best_h", *[v >> 8 for v in laps])
    return s.tap("P1 Right").tap("P1 Left").wait(110).shot("title").wait(60 * 26).shot("scores")


def crash():
    """Flat out, and straight on, at Dockside's first corner"""
    s = Scene(3).race().do("press P1 Button 1")
    s.f = 640
    return s.shot("crash").wait(51).shot("heli")


def gate():
    s = Scene(4).race().wait(200)
    for shut in (1, 0):
        s.poke("r_out", 1, 1, 1, at=1).poke("r_outl", 250, 250, 250, at=1).poke("r_cut", 2, 2, 2, at=1)
        s.poke("gate_open", 1 - shut).poke("gate_t", 200, 0).poke("r_wp", 80).poke("car_xh", 200).poke("car_yh", 103 if shut else 90)
        s.poke("car_hh", 0xC0).poke("car_hl", 0).wait(90).poke("car_xh", 200).poke("car_yh", 103 if shut else 94).poke("car_hh", 0xC0).wait(3)
        s.shot("gate_shut" if shut else "gate_open")
    return s


def pause():
    return Scene(5).race().poke("autopilot", 1).wait(480).poke("autopilot", 0).tap("Pause").wait(20).shot("pause")


def looks(n, when):
    return lambda: Scene(n).race().poke("autopilot", 1).wait(when).shot(f"race{n}")


def sprite(out, name, pal, frame=0):
    a = dict(sprites.FRAMES)[name]()[frame]
    im = np.zeros((*a.shape, 4), np.uint8)
    for k in (1, 2, 3):
        im[a == k] = (*PAL[pal[k - 1]], 255)
    im = Image.fromarray(im).resize((a.shape[1] * 2, a.shape[0]), 0)
    im = im.crop(im.getbbox())
    im.resize((im.width * 4, im.height * 4), 0).save(IMG / f"{out}.png", optimize=True)
    return im


def pictures():
    IMG.mkdir(parents=True, exist_ok=True)
    jobs = [career, table, crash, gate, pause] + [looks(n, w) for n, w in ((2, 390), (3, 480), (4, 760), (5, 520), (6, 520))]
    with ThreadPoolExecutor(6) as ex:
        list(ex.map(lambda j: j().run(), jobs))
    Image.open(IMG / "hud.png").crop((0, 0, 320, 20)).save(IMG / "hud.png")
    with tempfile.TemporaryDirectory() as tmp:      # the tracks from above
        subprocess.run([sys.executable, str(ROOT / "tools/tracks.py"), "--png", tmp], check=True, stdout=subprocess.DEVNULL)
        for n in range(1, 7):
            Image.open(Path(tmp) / f"track{n}.png").convert("RGB").save(IMG / f"track{n}.png", optimize=True)
    for name in ("OIL", "WRENCH", "COIN", "CAN", "TORNADO"):
        sprite(f"spr_{name.lower()}", name, THINGS)
    for name, pal in (("you", YOU), ("blue", BLUE), ("gold", GOLD), ("viper", VIPER)):
        sprite(f"car_{name}", "CAR", pal)
    Image.open(IMG / "track1.png").crop(PAD).resize((112, 96), 0).save(IMG / "spr_pad.png", optimize=True)
    mega, racer = sprite("spr_oil_", "MEGA", THINGS), sprite("spr_oil_", "RACER", YOU)
    (IMG / "spr_oil_.png").unlink()
    logo = Image.new("RGBA", (racer.width + 44, 72))
    logo.paste(mega, (0, 0), mega)
    logo.paste(racer, (44, 38), racer)
    logo = logo.crop(logo.getbbox())
    logo.resize((logo.width * 4, logo.height * 4), 0).save(IMG / "logo.png", optimize=True)


def pdf():
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--no-pdf-header-footer", "--virtual-time-budget=4000",
                    f"--print-to-pdf={PDF}", (MAN / "manual.html").as_uri()], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    pages = PDF.read_bytes().count(b"/Type /Page\n") or "?"
    print(f"{PDF.relative_to(ROOT)}: {pages} pages, {PDF.stat().st_size:,} bytes")


if __name__ == "__main__":
    if "--pdf" not in sys.argv:
        pictures()
    if (MAN / "manual.html").exists():
        pdf()
