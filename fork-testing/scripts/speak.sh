#!/bin/bash
# usage: speak.sh <stim|none> <gain> <speak-seconds>   one voice press with the Mac mini speaker playing the stimulus.
# env: PROBE=1 prints the communication device and AudioFlinger input device while recording; MICX = keyboard mic x.
# prints: text typed into the search field | final-pass log line
S=adb-43011JEKB15325-K0IkKu._adb-tls-connect._tcp
SP=$(dirname "$0")
a() { adb -s "$S" shell "$@" < /dev/null >/dev/null 2>&1; }
a "input keyevent KEYCODE_HOME"; sleep 0.4
a "am start -a android.settings.APP_SEARCH_SETTINGS"; sleep 1.0
a "input tap 600 206"; sleep 0.3; a "input tap 869 206"; sleep 0.3; a "input tap 600 206"; sleep 1.5
adb -s $S logcat -c
a "input tap ${MICX:-910} 1576"; sleep ${PRE:-1.0}
if [ "$1" != none ]; then
  ffmpeg -loglevel quiet -i "$SP/stim/$1.aiff" -af "volume=$2" -f audiotoolbox -audio_device_index 3 - < /dev/null &
fi
sleep "$3"
if [ -n "$PROBE" ]; then
  adb -s $S shell 'dumpsys audio 2>/dev/null | grep -E "Active communication device" | cut -c1-110' < /dev/null
  adb -s $S shell 'dumpsys media.audio_flinger 2>/dev/null | grep -E "Input device: 0x" | sort | uniq -c' < /dev/null
fi
a "input tap 540 1892"; sleep 5.0
adb -s $S shell 'uiautomator dump /sdcard/ui.xml >/dev/null 2>&1; cat /sdcard/ui.xml' < /dev/null > "$SP/last-ui.xml"
txt=$(python3 -I "$SP/readtext.py" < "$SP/last-ui.xml")
fp=$(adb -s $S logcat -d -s VoiceTiming < /dev/null | grep -E 'final pass' | sed 's/.*final pass: //' | head -1)
words=$(adb -s $S logcat -d -s VoiceTiming < /dev/null | grep -E 'transcription done' | sed -E 's/.*done: ([0-9]+) words.*/\1/' | head -1)
echo "text=[$txt] words=$words | $fp"
a "input keyevent KEYCODE_HOME"
