#!/bin/bash
# One mic press with no speech: HOME -> settings search -> open keyboard -> mic -> wait -> finish.
S=adb-43011JEKB15325-K0IkKu._adb-tls-connect._tcp
a() { adb -s "$S" shell "$@" < /dev/null >/dev/null 2>&1; }
a "input keyevent KEYCODE_HOME"; sleep 0.4
a "am start -a android.settings.APP_SEARCH_SETTINGS"; sleep 1.0
a "input tap 600 206"; sleep 0.3; a "input tap 869 206"; sleep 0.3; a "input tap 600 206"; sleep 1.5
a "input tap ${MICX:-910} 1576"; sleep ${WAIT:-1.2}
a "input tap 540 1892"; sleep 1.0
a "input keyevent KEYCODE_HOME"
