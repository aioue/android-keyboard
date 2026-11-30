#!/bin/bash
# Interleaved: blocks of N presses, routing skip file toggled between blocks. Names: off=control, on=skip.
S=adb-43011JEKB15325-K0IkKu._adb-tls-connect._tcp; P=org.futo.inputmethod.latin.unstable; SP=$(dirname "$0")
a() { adb -s "$S" shell "$@" < /dev/null >/dev/null 2>&1; }
N=$1
for blk in $2; do
  if [ "$blk" = on ]; then v=skip; else v=ctl; fi
  adb -s "$S" shell "run-as $P sh -c 'echo $v > files/commmode'" < /dev/null >/dev/null 2>&1
  a "log -t PWBLOCK BLOCK_$blk"
  for i in $(seq 1 $N); do "$SP/press-speak.sh"; done
done
a "log -t PWBLOCK DONE"
