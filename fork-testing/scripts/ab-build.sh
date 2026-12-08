#!/bin/bash
# usage: ab-build.sh N "F M M F"   F = installed fork APK, M = master-with-marks APK in master mode. 1 unlogged warm-up press per block.
S=adb-43011JEKB15325-K0IkKu._adb-tls-connect._tcp; P=org.futo.inputmethod.latin.unstable; SP=$(dirname "$0")
a() { adb -s "$S" shell "$@" < /dev/null >/dev/null 2>&1; }
for blk in $2; do
  if [ "$blk" = M ]; then apk=BRX2.apk; mic=1020; else apk=FINAL.apk; mic=910; fi
  adb -s $S install -r $SP/$apk >/dev/null 2>&1
  adb -s $S shell "run-as $P sh -c 'echo ctl > files/commmode'" </dev/null >/dev/null 2>&1
  a "ime set $P/org.futo.inputmethod.latin.LatinIME"
  MICX=$mic $SP/press-one.sh
  a "log -t PWBLOCK BLOCK_$blk"
  for i in $(seq 1 $1); do MICX=$mic $SP/press-one.sh; done
done
a "log -t PWBLOCK DONE"
