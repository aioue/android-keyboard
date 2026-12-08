# Fork testing: method, results, raw data

What was measured for the voice-input changes in this fork, and how. The README at the top of the repo lists each change with its motivation; this folder holds the numbers behind it. All runs: Pixel 8a (Android 17) next to a Mac mini, package `org.futo.inputmethod.latin.unstable`, driven over wireless adb.

## Method

- **Press loop** (`scripts/press-one.sh`, `press-speak.sh`, `speak.sh`): open Settings search, tap the field so the keyboard shows, tap the mic, wait, tap finish. Mic button is at x=910 on the fork build and x=1020 on master (different toolbar).
- **Speech** (`scripts/speak.sh`): `say` renders a word to `scripts/*.aiff`; `ffmpeg -f audiotoolbox -audio_device_index N` plays it on the Mac mini speakers about 0.05-1 s after the mic tap. N changes when other audio devices come and go (list them with `ffmpeg -f lavfi -i anullsrc -t 0.1 -f audiotoolbox -list_devices true -`). The text that was typed is read from the Settings search field with `uiautomator dump` (`readtext.py`).
- **Timing metric**: the `VoiceTiming` log tag. Time zero is "mic tapped"; the figure quoted is "first audio read returned +N ms". Master has no timing marks, so the master-based builds carry temporary ones. Logs hold labels and milliseconds only, never audio or text.
- **A/B**: a throwaway build reads `files/commmode` in the app's data folder on each press, so old and new behaviour alternate in blocks of 5-10 presses (`ab3-run.sh`, `ab-sq.sh`), which spreads drift (thermal state, Bluetooth, background work) over both. `ab-analyse.py` and `sq-analyse.py` report median, inclusive quartiles and the values.
- **"Slow" press**: first audio read later than 330 ms.
- Always checked after a run: that "Prefer Bluetooth Mic" was back where it started (a Bluetooth route that fails flips the stored preference), and which input device AudioFlinger held (`dumpsys media.audio_flinger`, `AUDIO_DEVICE_IN_BUILTIN_MIC` or `..._BLUETOOTH_SCO_HEADSET`).
- Pre-warm is skipped when "Prefer Bluetooth Mic" is on, so pre-warm tests run with it off.

## Results

| Change | Result | Data |
|---|---|---|
| Pre-warmed recorder | 59 presses, 6 blocks of 10: median 418 ms off, 218 ms on. Fast presses only: 280 vs 214 ms. Slow presses 18/30 off, 6/29 on. | `data/prewarm-ab.log` |
| No earpiece routing, EarFun connected, fork build | 59 presses: median 318 ms before, 230 ms after; slow 11/29 before, 0/30 after. | `data/earpiece-fork-earfun-ab.log` |
| No earpiece routing, no headset connected, temporary build | 59 presses: 261 vs 228 ms; no slow presses in either arm. | `data/earpiece-fork-no-headset-ab.log` |
| No earpiece routing, plain master + fix | 30 presses (15 each): 291 vs 224 ms (quartiles 275-310 vs 211-232). Built-in mic still used. | `data/earpiece-master-earfun-ab.log` |
| No earpiece routing, Bluetooth path | With "Prefer Bluetooth Mic" on and the headset connected the input is still the Bluetooth headset (`AUDIO_DEVICE_IN_BLUETOOTH_SCO_HEADSET`), and 9 of 9 test words were transcribed on that path (outcome only, no log kept). Switching back to the built-in mic in the listening view clears the Bluetooth route. | `scripts/toggle-test.sh` |
| One device-list query instead of two | Cost of the removed second `availableCommunicationDevices` query, timed directly, 10 presses with Bluetooth not the active mic: 9-38 ms, median 29 ms. With "Prefer Bluetooth Mic" on and the headset connected the second query never runs, so there is no saving there. | `data/single-query-second-query-cost.log` |
| One device-list query, end to end | 12 presses, 6 per arm: inconclusive. Press-to-press spread (about 100 ms) hides a 20-30 ms effect; medians for the listening screen were 168 ms old, 153 ms new. | `data/single-query-endtoend-ab.log` |

### Speech tests (fork `diag-log` against master + the earpiece fix)

Typed text read back from the field. No log files: these are the recorded outcomes.

| Case | Fork | Master |
|---|---|---|
| Silence, about 4 s, 6 presses | 0 of 6 typed anything (0 speech frames each, model not run) | 5 of 6 nothing, 1 of 6 typed "♪ ♪" |
| "seven", clip under 1 s (11.5-15k samples), 5 presses | 5 of 5 typed "7." | 0 of 5 typed anything |
| "one", clip under 1 s (8.3-11.8k samples), 6 presses | 6 of 6 typed a word: "Mom." x4, "Joce.", "Cho-" | 0 of 6 typed anything |
| "one", clip 1.2-1.4 s, 6 presses | 6 of 6 typed a word ("Mom." x3, "Blum.", "Lam.", "Long.") | 6 of 6 typed a word ("Mom." x4, "Blah.", "Wong.") |
| "one", clip about 3.5 s | typed "Mom." or "Blah." | typed "Mom." (6 of 6) |
| "seven", clip about 4 s, 6 presses | 5 of 6 typed a word; 1 of 6 skipped as silence (only 3 speech frames, threshold is 4) | 6 of 6 typed a word ("7." x5, "seven, seven," x1) |

Reading these:

- Under 1 s, the padding is what produces any text at all; master returns nothing there.
- The words are often wrong. The Mac speaker plus Whisper hears "one" as "Mom." even on a 3.5 s clip on master, so accuracy on single words is the model's limit, not the padding's (see the TODO in the README).
- The silent-recording filter removed made-up text in 1 of 6 silent presses on master and skipped 1 of 6 real words on the fork. The fork's rule (under 4 speech frames) is looser than the upstream branch's (no speech frames at all); the upstream branch is untested on speech. About 600 presses are needed before this is worth upstreaming.

### Not measured

Battery and memory use of the held pre-warmed recorder; other apps recording while it is held; other phones and earbuds; chunked dictation on a real 30 s recording; swipe accuracy after the language-model fix.

## Bluetooth mic start-up (EarFun Air Pro 3, "Prefer Bluetooth Mic" on)

Looked at with `logcat -b all` on the phone (16 presses, 8 with the start sound on, 8 off, interleaved; the raw system log is not kept because it holds other apps' lines).

- Tap to first audio read, median: 793 ms with "Indication sounds" on (7 presses), 947 ms with it off (8 presses). No benefit from turning the sound off.
- The keyboard asks for the Bluetooth route 64-241 ms after the tap. The phone's Bluetooth stack then opens the call-audio (eSCO) link: from "opening" to "open" it takes 70-856 ms, median 614 ms (the stack reports mSBC wideband, `esco_codec: 2`). The link is open 201-1072 ms after the tap, median 723 ms. First audio follows within about 100 ms of that.
- "First audio read returned" can come early: in one press it returned at 208 ms, 420 ms before the link was open, so in Bluetooth mode it is not a reliable measure of when real audio starts. The better mark is the stack's SCO `OPENING_ST>OPEN_ST` change.
- Nothing in the keyboard's own code adds to this. The slow part is the headset's end of the link (the phone also logs "Unable to set link into sniff mode" and "Unable to set link policy active", so waking the headset link may be part of it; not isolated).
- LE Audio would avoid this link, but the EarFun Air Pro 3 on this phone reports only classic Bluetooth profiles (A2DP, AVRCP, HFP, headset), so it is not available with this headset.

### Runs not used

Earlier logs from the same sessions are not kept: pre-warm runs with "Prefer Bluetooth Mic" on (pre-warm skipped, so no effect), and two master runs invalidated by a test-build bug that flipped the stored Bluetooth preference.
