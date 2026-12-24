#!/usr/bin/env python3
"""Build Mega Racer 7800: assemble, put the banks together, sign, and add the .a78 header.

    python3 tools/build.py            assemble what's in src/
    python3 tools/build.py --assets   first make src/gen again (tracks and sprites need numpy and Pillow)

The cart is 144K: 16K fixed at $4000, seven 16K banks at $8000 (six tracks and a spare), 16K fixed at $C000.
"""
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
B = ROOT / "build"
TITLE = "Mega Racer 7800"
SONG_AT = [(0xBA00, 0xC000), (0xB864, 0xB900)]     # as tools/music.py


def wasm(cwd, *args):
    return subprocess.run(["wasmtime", "run", "--dir=.", *args], cwd=cwd, capture_output=True, text=True)


def header(size):
    h = bytearray(128)
    h[0] = 4
    h[1:10] = b"ATARI7800"
    h[17:17 + len(TITLE)] = TITLE.encode()
    h[49:53] = size.to_bytes(4, "big")
    h[53:55] = (0x044A).to_bytes(2, "big")      # SuperGame, ROM at $4000, POKEYs at $0440 and $0450
    h[55] = h[56] = 1                           # joysticks
    h[58] = 2                                   # a SaveKey in port 2
    h[59:62] = b"ACM"                           # the AstroCart's math unit
    h[67] = 3                                   # and for emulators that read v4: POKEYs
    h[100:128] = b"ACTUAL CART DATA STARTS HERE"
    return bytes(h)


def main():
    B.mkdir(exist_ok=True)
    if "--assets" in sys.argv:
        for t in ("tracks", "sprites", "music"):
            subprocess.run([sys.executable, str(ROOT / "tools" / f"{t}.py")], check=True)
    out = B / "racer.bin"
    out.unlink(missing_ok=True)
    r = wasm(ROOT, "tools/dasm/dasm.wasm", "src/main.asm", "-Isrc", "-f3", "-obuild/racer.bin", "-lbuild/racer.lst", "-sbuild/racer.sym")
    log = r.stdout + r.stderr
    (B / "dasm.log").write_text(log)
    if not out.exists() or re.search(r"error|unresolved|not found|overflow", log, re.I):
        sys.exit("\n".join([x for x in log.splitlines() if x.strip()][-40:]) + "\nASSEMBLY FAILED")
    main48 = out.read_bytes()
    if len(main48) != 0xC000:
        sys.exit(f"the main part is {len(main48)} bytes, not 48K")
    tracks = []
    for n in range(1, 7):
        t = bytearray((ROOT / f"src/gen/track{n}.bin").read_bytes())
        song = (ROOT / f"src/gen/song{n}.bin").read_bytes()
        for a, e in SONG_AT:
            assert not any(t[a - 0x8000:e - 0x8000]), "the track and its song overlap"
            t[a - 0x8000:e - 0x8000], song = song[:e - a], song[e - a:]
        assert len(t) == 0x4000 and not song
        tracks.append(bytes(t))
    rom = main48[:0x4000] + b"".join(tracks) + main48[0x4000:]
    out.write_bytes(rom)
    r = wasm(B, str(ROOT / "tools/dasm/7800sign.wasm"), "-w", "racer.bin")
    if r.returncode:
        sys.exit("signing failed: " + r.stdout + r.stderr)
    rom = out.read_bytes()
    (B / "Mega_Racer_7800.a78").write_bytes(header(len(rom)) + rom)
    sym = {m[1]: int(m[2], 16) for m in re.finditer(r"^(\S+)\s+([0-9a-f]{4,})", (B / "racer.sym").read_text(), re.M)}
    ends = [("code $4000", "END_4000", 0x7000), ("tables $7800", "END_7800", 0x8000), ("spare bank", "END_8000", 0xC000), ("code $D000", "END_D000", 0xFF7A),
            ("zero page", "ZP_END", 0xB0), ("vars", "VARS_END", 0x2040), ("vars2", "VARS2_END", 0x2800), ("vars3", "VARS3_END", 0x2140)]
    print("free: " + ", ".join(f"{n} {top - sym[e]}" for n, e, top in ends if e in sym))
    print("built build/Mega_Racer_7800.a78")


if __name__ == "__main__":
    main()
