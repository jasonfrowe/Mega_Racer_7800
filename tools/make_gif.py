#!/usr/bin/env python3
"""Films the game in the a7800 fork, headless, and cuts it into an animated GIF: docs/mega_racer.gif (10 s).

  .venv/bin/python tools/make_gif.py [OUT.gif]          needs ffmpeg

20 pictures a second, which is every third frame, so it plays at the game's speed. The AI drives, except into the wall.
"""
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tests"))
from race import symbols  # noqa: E402

# (track, or 0 for the title; who drives; the first picture and the last, 20 a second, from the countdown on)
CLIPS = [(0, "ai", 0, 44), (2, "ai", 44, 122), (3, "gas", 78, 126), (4, "ai", 214, 262), (5, "ai", 140, 200), (6, "ai", 146, 206)]
GARAGE = 24                                     # pictures of the garage, at the end
TOP, LINES = 8, 232                             # of the 243 lines: not the blank ones
STEP = 3


def film(clip, sym, tmp):
    track, driver, first, last = clip
    d = tmp / f"clip{track}"
    d.mkdir()
    s = [f"290 poke {sym['reached']:x} 06", f"290 poke {sym['ups']:x} 02 01 02 01"]
    start = 300
    if track:
        s += [f"290 poke {sym['ttrack']:x} {track - 1:02x}", "300 press P1 Button 1", "304 release P1 Button 1"]
        s.append(f"340 poke {sym['autopilot']:x} 01" if driver == "ai" else "420 press P1 Button 1")
        start = 360
    frames = range(start + first * STEP, start + last * STEP, STEP)
    s += [f"{f} snap" for f in frames] + [f"{frames[-1] + 2} exit"]
    (d / "script.txt").write_text("\n".join(s) + "\n")
    subprocess.run([str(ROOT / "tests/run.sh"), str(d / "script.txt"), str(d), str(frames[-1] // 60 + 5)], capture_output=True)
    pics = sorted((d / "a7800").glob("*.png"))
    assert len(pics) == len(frames), (track, len(pics), len(frames))
    return pics


def main():
    out = Path(sys.argv[1] if len(sys.argv) > 1 else ROOT / "docs/mega_racer.gif").resolve()
    tmp, sym = Path(tempfile.mkdtemp()), symbols()
    with ThreadPoolExecutor(6) as ex:
        pics = [p for clip in ex.map(lambda c: film(c, sym, tmp), CLIPS) for p in clip]
    pics += [ROOT / "docs/garage.png"] * GARAGE
    for i, p in enumerate(pics):
        im = Image.open(p).convert("RGB")
        im = im.resize((320, 243), Image.NEAREST).crop((0, TOP, 320, TOP + LINES)).resize((640, 2 * LINES), Image.NEAREST)
        im.save(tmp / f"{i:04d}.png")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-framerate", "20", "-i", str(tmp / "%04d.png"), "-filter_complex",
                    "split[a][b];[a]palettegen=stats_mode=full[p];[b][p]paletteuse=dither=none:diff_mode=rectangle", "-loop", "0", str(out)], check=True)
    im = Image.open(out)
    print(f"{out}: {im.n_frames} pictures, {len(pics) / 20:.1f} s, {im.size}, {out.stat().st_size / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
