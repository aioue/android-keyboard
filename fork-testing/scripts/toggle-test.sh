#!/bin/bash
# usage: toggle-test.sh   One press: mic -> probe -> in-view Bluetooth toggle -> probe -> speak -> finish.
# Reports the communication device and AudioFlinger input device before and after the toggle.
S=adb-43011JEKB15325-K0IkKu._adb-tls-connect._tcp
SP=$(dirname "$0")
a() { adb -s "$S" shell "$@" < /dev/null >/dev/null 2>&1; }
probe() {
  echo "  [$1] $(adb -s $S shell 'dumpsys audio 2>/dev/null | grep -E "Active communication device|Computed Preferred communication" | cut -c1-95 | tr "\n" ";"' < /dev/null)"
  echo "  [$1] input: $(adb -s $S shell 'dumpsys media.audio_flinger 2>/dev/null | grep -E "Input device: 0x" | sort | uniq -c | tr "\n" ";"' < /dev/null)"
}
a "input keyevent KEYCODE_HOME"; sleep 0.4
a "am start -a android.settings.APP_SEARCH_SETTINGS"; sleep 1.0
a "input tap 600 206"; sleep 0.3; a "input tap 869 206"; sleep 0.3; a "input tap 600 206"; sleep 1.5
adb -s $S logcat -c
a "input tap 910 1576"; sleep 2.5
probe "before toggle"
a "input tap 970 2156"; sleep 2.5
probe "after toggle"
sleep "${EXTRA:-0}"
ffmpeg -loglevel quiet -i "$SP/stim/sentence.aiff" -af "volume=1" -f audiotoolbox -audio_device_index 3 - < /dev/null &
sleep 4.5
a "input tap 540 1892"; sleep 5.0
words=$(adb -s $S logcat -d -s VoiceTiming < /dev/null | grep -E 'transcription done' | sed -E 's/.*done: ([0-9]+) words.*/\1/' | head -1)
fp=$(adb -s $S logcat -d -s VoiceTiming < /dev/null | grep -E 'final pass' | sed 's/.*final pass: //' | cut -c1-110 | head -1)
echo "  result: words=$words | $fp"
a "input keyevent KEYCODE_HOME"
