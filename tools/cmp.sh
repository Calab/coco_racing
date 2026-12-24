#!/bin/bash
# compare old vs new road renderer on fixed scenes (stationary car)
cd "$(dirname "$0")/.."
run() { # name, opts
  LWOPTS="$2" ./build.sh >/dev/null
  rm -f private/dump_$1.bin
  for try in 1 2 3 4; do
    pkill -9 xroar; sleep 1
    DUMP=private/dump_$1.bin timeout 100 python3 -u tools/shot.py private/shots/cmp_$1.png 12 >/dev/null 2>&1
    pkill -9 xroar
    [ -s private/dump_$1.bin ] && break
  done
}
i=0
for cfg in "100 0 0" "96 1500 -2500" "250 -3000 5000" "40 800 -9000"; do
  set -- $cfg
  base="-DTEST=1 -DTLINE=$1 -DTHEAD=$2 -DTPX=$3 -DTSPEED=0"
  run old$i "$base -DOLDROW=1"
  run new$i "$base"
  if cmp -s private/dump_old$i.bin private/dump_new$i.bin; then echo "scene $i: IDENTICAL"; else echo "scene $i: DIFFERENT ($(cmp -l private/dump_old$i.bin private/dump_new$i.bin | wc -l) bytes)"; fi
  i=$((i+1))
done
