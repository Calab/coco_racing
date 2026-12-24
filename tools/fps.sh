#!/bin/bash
# unsynced frame rate (render cost) - 3 samples
cd "$(dirname "$0")/.."
LWOPTS="-DNOVS=1 -DAUTOSTART=1 $EXTRA" ./build.sh >/dev/null
for i in 1 2 3; do pkill -9 xroar; sleep 1; (timeout 60 python3 tools/shot.py private/shots/s.png 12 > /tmp/claude-1000/s/425164215499/scratchpad/o.txt 2>&1; true); grep fps /tmp/claude-1000/s/425164215499/scratchpad/o.txt; done
pkill -9 xroar
