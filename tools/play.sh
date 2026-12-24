#!/bin/sh
# Build if need be, and run in the a7800 emulator fork, with a SaveKey in port 2 (A7800: its program)
set -e
ROOT=$(cd "$(dirname "$0")/.." && pwd)
EMU="${A7800:-$HOME/Software/a7800/mame64}"
ROM="$ROOT/build/Mega_Racer_7800.a78"
[ -f "$ROM" ] || python3 "$ROOT/tools/build.py"
cd "$(dirname "$EMU")"
exec "$EMU" a7800 -cart "$ROM" -joy2 savekey -nomouse "$@"
