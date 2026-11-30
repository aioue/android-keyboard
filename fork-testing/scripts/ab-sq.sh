#!/bin/bash
# usage: ab-sq.sh N "blocks"   old = two availableCommunicationDevices queries (ctl), new = one. Silent presses.
S=adb-43011JEKB15325-K0IkKu._adb-tls-connect._tcp; P=org.futo.inputmethod.latin.unstable; SP=$(dirname "$0")
a() { adb -s "$S" shell "$@" < /dev/null >/dev/null 2>&1; }
for blk in $2; do
  if [ "$blk" = off ]; then v=ctl; else v=new; fi
  adb -s "$S" shell "run-as $P sh -c 'echo $v > files/commmode'" < /dev/null >/dev/null 2>&1
  a "log -t PWBLOCK BLOCK_$blk"
  for i in $(seq 1 $1); do "$SP/press-one.sh"; done
done
a "log -t PWBLOCK DONE"
