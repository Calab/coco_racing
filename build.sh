#!/bin/bash
set -e
cd "$(dirname "$0")"
python3 tools/gen.py build/data.inc
lwasm -f decb $LWOPTS -l -o build/race.bin src/race.asm > build/race.lst
rm -f build/race.dsk
decb dskini build/race.dsk
decb copy -2 -b build/race.bin build/race.dsk,RACE.BIN
decb dir build/race.dsk
