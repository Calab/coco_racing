#!/bin/bash
set -e
cd "$(dirname "$0")"
python3 tools/gen.py build/data.inc
lwasm -f decb $LWOPTS -l -o build/RACER.BIN src/race.asm > build/racer.lst
rm -f build/RACER.DSK
decb dskini build/RACER.DSK
decb copy -2 -b build/RACER.BIN build/RACER.DSK,RACER.BIN
decb dir build/RACER.DSK
