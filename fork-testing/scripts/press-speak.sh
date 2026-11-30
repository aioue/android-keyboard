#!/bin/bash
# One press on the master-based test build: mic, play the sentence on the Mac mini speaker, finish.
# Timing marks come from the temporary VoiceTiming logs in the test build (tap -> first audio read).
S=adb-43011JEKB15325-K0IkKu._adb-tls-connect._tcp; SP=$(dirname "$0")
a() { adb -s "$S" shell "$@" < /dev/null >/dev/null 2>&1; }
a "input keyevent KEYCODE_HOME"; sleep 0.4
a "am start -a android.settings.APP_SEARCH_SETTINGS"; sleep 1.0
a "input tap 600 206"; sleep 0.3; a "input tap 869 206"; sleep 0.3; a "input tap 600 206"; sleep 1.5
a "input tap ${MICX:-1020} 1576"; sleep 1.0
ffmpeg -loglevel quiet -i "$SP/stim/sentence.aiff" -f audiotoolbox -audio_device_index 3 - < /dev/null &
sleep 3.8
a "input tap 540 1892"; sleep 1.2
a "input keyevent KEYCODE_HOME"
