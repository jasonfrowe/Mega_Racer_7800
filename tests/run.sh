#!/bin/sh
# Run the ROM headless with a script for tools/emu/play.lua: tests/run.sh SCRIPT OUTDIR [SECONDS]
# NVRAM=DIR plugs in a SaveKey that's kept there. Pictures and logs go to OUTDIR. EMU: the a7800 fork's folder.
EMU=${EMU:-$HOME/Software/a7800}
R=$(cd "$(dirname "$0")/.." && pwd)
rm -rf "${2:?}/a7800"; mkdir -p "$2"; O=$(cd "$2" && pwd); P=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
cd "$EMU" && PLAY_SCRIPT="$P" PLAY_OUT="$O/log.txt" ./mame64 a7800 -cart "$R/build/Mega_Racer_7800.a78" -video none -sound none -nothrottle \
    ${NVRAM:+-joy2 savekey} \
    -seconds_to_run "${3:-60}" -snapshot_directory "$O" -cfg_directory "$O/cfg" -nvram_directory "${NVRAM:-$O/nvram}" -autoboot_script "$R/tools/emu/play.lua" -skip_gameinfo -nomouse 2>&1 < /dev/null
