# Personal fork: what is changed here

This is a personal fork of FUTO Keyboard (branch `diag-log`, the default branch of `aioue/android-keyboard`). Everything changed compared with `futo-org/android-keyboard` master is listed below, each with why it was made and what data backs it. "Fork only" means it is not meant for upstream. "Upstream candidate" means a clean branch off master exists (`pr/...`). Raw logs, scripts and the test method are in [`fork-testing/`](fork-testing/README.md).

Upstream so far: [#2434](https://github.com/futo-org/android-keyboard/pull/2434), the earpiece change (branch `pr/voice-no-earpiece-route`).

## TODO

- **Choose a different model for single words and very short clips.** The padding, the speech-frame rule and the repeat guards below are heuristics around a model that is not built for one quick word. In testing "one" came back as "Mom." (4 of 6 presses under 1 s, and on master at 3.5 s too), a padded "one" once looped on "1" until the decoder limit, and a real word was skipped once in 6 by the speech-frame rule. A model made for short utterances would make most of that code unnecessary.

## Voice input

- **No earpiece routing for the built-in mic** (upstream candidate: `pr/voice-no-earpiece-route`, PR #2434).
  - Why: upstream sets the Android communication device to the earpiece on every voice press when no Bluetooth mic is used. That does nothing for recording but makes the audio system re-check its output devices while the recorder starts, which showed up as occasional slow presses (330 ms or more). Now `setCommunicationDevice` is only called for a Bluetooth mic, and a Bluetooth route is cleared if you switch back to the built-in mic in the listening view.
  - Data: with the EarFun Air Pro 3 connected and "Prefer Bluetooth Mic" off, 59 presses, tap to first audio read: median 318 ms before, 230 ms after; slow presses 11 of 29 before, 0 of 30 after. Plain master plus the fix, 30 presses: 291 vs 224 ms. No headset connected, 59 presses: 261 vs 228 ms, no slow presses in either arm. The built-in mic was still used in all of them; with "Prefer Bluetooth Mic" on the route is still the Bluetooth headset. Not tested: other phones or earbuds, music or call audio during voice input. Why it was set to the earpiece upstream is unknown.
- **Pre-warmed recorder** (setting, off by default; upstream candidate, parked: `pr/voice-recorder-prewarm`).
  - Why: the time between pressing the mic and the keyboard being ready to listen was too long. Timing marks showed building the recorder as a large part of it, so it is created while the keyboard is shown.
  - Data: 59 presses (setting switched off/on in 6 blocks of 10): tap to first audio read median 418 ms off, 218 ms on. In the fast presses alone (under 330 ms) 280 vs 214 ms, about 65 ms. Slow presses 18 of 30 off, 6 of 29 on; the earpiece change above explains part of that, and it was not re-measured with both together. Not measured: battery and memory use of holding the recorder, other apps recording while it is held.
  - Safeguards: released when the keyboard hides, built outside the lock so hiding does not stall, not prepared in password fields (checked in normal, password, visible-password and number-password fields), skipped when the system voice input is selected and when "Prefer Bluetooth Mic" is on (even with no headset connected). The branch `pr/voice-recorder-prewarm` does not have the stall fix or the password-field rule.
- **Bluetooth availability check** (upstream candidate: `pr/voice-bt-single-query`, and `-field` for the wording used in the PR text).
  - Why: tapping the mic asked Android for the audio device list twice, once to pick the mic and once to see if a Bluetooth mic exists (for the Bluetooth button), and the listening screen and start sound waited for the second.
  - Data: the removed query timed directly, 10 presses with Bluetooth not the active mic: 9-38 ms, median 29 ms. An end-to-end A/B of 12 presses was inconclusive (press-to-press spread of about 100 ms hides it). With Bluetooth active the second query never ran, so nothing is saved there.
- **Quick words are transcribed** (upstream candidate: `pr/voice-short-clips`).
  - Why: whisper.cpp returns nothing for input under 100 mel frames (16000 samples give 99), so a quick word was silently dropped. Clips under 1.1 s are padded to 1.1 s, but only when the voice detector heard at least 4 speech frames (first 150 ms ignored); padded near-silence makes Whisper invent text.
  - Data: "seven" in clips under 1 s: fork typed "7." in 5 of 5, master nothing in 0 of 5. "one" under 1 s: fork typed a word 6 of 6 (mostly the wrong word, "Mom."), master 0 of 6. Clips of 1.2 s or more behave the same on both. The word accuracy is the model's limit (see the TODO).
- **Silent recordings are not transcribed** (upstream candidate: `pr/voice-skip-no-speech`, not to be raised before about 600 presses of testing).
  - Why: Whisper makes up text for silence, and with text already in the field as context it repeats that (seen: "♪ ♪", repeated words, and the field text echoed back). A recording with fewer than 4 speech frames, of any length, is not sent to Whisper. The upstream branch uses a stricter test (no speech frames at all).
  - Data: 6 silent presses of about 4 s: fork typed nothing 6 of 6; master typed "♪ ♪" once (1 of 6). The cost: 1 of 6 real "seven" presses (clip about 4 s) was skipped with only 3 speech frames on the fork; master typed it. The strict upstream rule has not been run on speech.
- **Short-clip guards** (fork only; decoder cap is separate local branch `pr/voice-decoder-cap`, parked).
  - Why: a very quick "one" padded with silence made Whisper repeat "1" until the 256-step decoder limit (3.5 s run instead of 0.5 s, dozens of 1s). For clips under 2 s the decoder is limited to 32 steps, a word repeated three or more times is collapsed, and no live partial text is shown (so a loop is not typed and then undone).
  - Data: one observed case in use, then single duplicated "1" and "2" in later runs. From the whisper.cpp source the collapse should now be reached rarely; it logs a `VoiceTiming` mark when it changes a result, but how often it fires was not counted.
- **Empty voice result** (fork only): an empty result no longer overwrites text that is being composed.
  - Why: a silent tap was seen deleting the previous dictation. The cause was not reproduced; the guess is that `commitText("")` replaced a composing span the app still held. Skipping the call is harmless either way. No data.
- **Voice timing marks** (fork only): timing and result word count in the `VoiceTiming` log tag. Why: to measure the changes above. Labels and milliseconds only.
- **Hold the voice panel to pause silence auto-stop, haptic on hold, finish on finger lift** (fork only).
  - Why: a haptic is wanted when the finger holds the panel so recording will not stop at a pause, and recording should finish as soon as the finger lifts. No timing data; works by use.
- **Long dictation in chunks** (fork only, behind a setting): long recordings are transcribed in pieces at pauses while still recording.
  - Why: a 30-36 s dictation waited 8-10 s after finishing, and the wait grows with length (measured on earlier runs: 23 s of audio waited 3.9 s, 32 s waited 8.3 s). Finished stretches are transcribed while you talk, so only the last stretch is left.
  - Data: the expected wait of about 1-3 s is an estimate from those runs, not a measurement; no run is saved. The cut points were not checked for accuracy.
- **Hold volume up to dictate** (fork only): hold volume up with the keyboard shown to dictate, release to finish, keep holding for further dictation. A quick tap still changes the volume. Why: dictate without touching the screen. No data.
- **Volume down submits** (fork only): while holding volume up, volume down finishes dictation and presses Enter. In T3 Code it taps the green send button through an accessibility service (rather than the keyboard's Enter key) and reopens the keyboard. Why: submit the reply without touching the screen. No data.

Rejected after testing: a filter for the text "♪ ♪" (`pr/voice-blank-music-note`). Skipping silent recordings covers it and the other made-up text.

## Not voice

- **Diagnostic log** (fork only): an encrypted local log of swipe, autocorrect and backspace events, with toolbar actions to switch it on or off (the icon is red while it is on), view, export and clear. It is off by default; Settings > Misc has a switch that shows the same state as the red icon. It is encrypted to a public key built into the app; the private key stays on the Mac (`tools/diaglog`).
  - Why: autocorrects get undone with backspace a lot to undo autocorrects, and the candidates often lack the right word. The log records what is needed to tune swipe accuracy, dictionary choices and personal-dictionary words.
  - Data: the logs stay encrypted on the Mac and are not in the repo. The first analysis covered 20,504 events and 335 swipes.
- **Swipe language-model fix** (fork only): copies `scoring.json` next to the swipe models and reports the model under its old codename, so the scoring weight is not zero (upstream issue #2405). Also a one-shot personal dictionary import and extra swipe language-model details in the log.
  - Why: swipe candidates were missing the right words; the native scoring table has no row for the model's new codename, so its weight was zero. Data: the table was dumped to find this; the effect on swipe accuracy was not measured.
- **Autofill failure report button** (fork only): a life-buoy toolbar button that opens Bitwarden's "Report mobile autofill failure" form in the browser with device, Android version, Bitwarden version and autofill-service state prefilled, plus the app that had focus. In Brave or Chrome it also fills in the page address (query string and fragment dropped), read by a separate accessibility service, "FUTO diag: read browser URL", limited to those browsers and off until enabled in Accessibility settings. Google Forms restores an unsent draft over the prefill on pages 2 and 3, so submit the form or press Clear form rather than abandoning it. Bitwarden's fill assist (Map the Web) is browser-extension only, so this form is the only mobile route. All fork-added toolbar buttons are drawn yellow so they stand out.
  - Why: Bitwarden's autofill prompt fails to appear on the phone from time to time, and its report form asks for details that are tedious to fill in. No data; checked working by use.
- **No dev-build hatch background** (fork only): the dev theme's brown/grey diagonal hatch behind the keyboard is removed (solid keyboard surface instead); the other dev theme colours are unchanged. Why: it is a "this is a dev build" marker that is not wanted behind the keyboard. No data.

---

# FUTO Keyboard

The goal is to make a good modern keyboard that stays offline and doesn't spy on you. This keyboard is a fork of [LatinIME, The Android Open-Source Keyboard](https://android.googlesource.com/platform/packages/inputmethods/LatinIME), with significant changes made to it.

Check out the [FUTO Keyboard website](https://keyboard.futo.tech/) for downloads and more information.

The code is licensed under the [FUTO Source First License 1.1](LICENSE.md).

## Nightly builds

Usually, a build close to the current master is available at [https://dl.keyboard.futo.org/nightly.apk](https://dl.keyboard.futo.org/nightly.apk). Read more about it here: https://docs.keyboard.futo.tech/improvements/nightly

The "Check for updates manually" button in the nightly build will check against the latest nightly, allowing you to get updated this way. It's recommended to check it once immediately after first installation in case an older version got downloaded due to CDN cache.

## Issue tracking and contributing

Please check the GitHub repository to report issues: [https://github.com/futo-org/android-keyboard/](https://github.com/futo-org/android-keyboard/)

The source code is hosted on our [internal GitLab](https://gitlab.futo.org/keyboard/latinime) and mirrored to [GitHub](https://github.com/futo-org/android-keyboard/). As registration is closed on our internal GitLab, we use GitHub instead for issues and pull requests.

If you want to help translate the app, please do so via our Pontoon instance: https://i18n-keyboard.futo.org/

Due to custom license, pull requests to this repository require signing a [CLA](https://cla.futo.org/) which you can do after opening a PR. Contributions to the [layouts repo](https://github.com/futo-org/futo-keyboard-layouts) don't require CLA as they're Apache-2.0

Please do not submit AI-generated pull requests, as these tend to make the codebase more difficult to understand. Pull requests made with clear heavy use of AI may be closed without comment. Please also avoid using AI to write issues, and try to explain it in your own words instead.

## Layouts

If you want to contribute layouts, check out the [layouts repo](https://github.com/futo-org/futo-keyboard-layouts).

## Building

When cloning the repository, you must perform a recursive clone to fetch all dependencies:
```
git clone --recursive https://gitlab.futo.org/keyboard/latinime.git
```

If you forgot to specify recursive clone, use this to fetch submodules:
```
git submodule update --init --recursive
```

You can then open the project in Android Studio and build it that way, or use gradle commands:
```
./gradlew assembleUnstableDebug
./gradlew assembleStableRelease
```

## APK signing

For official FUTO Keyboard versions, you can verify the APK's signing key fingerprint for integrity.

```
Signing key fingerprint for all versions except Google Play:

MD5: 3A:BB:71:C6:BB:E4:92:27:B1:E3:5D:81:01:48:6A:B0
SHA1: 5D:15:B3:6E:C9:6A:96:28:41:09:DD:62:93:0D:9C:39:9F:5F:06:43
SHA-256: 74:3F:AD:58:64:AB:C4:26:50:0B:2D:C2:C4:7C:8A:D3:24:CB:CD:16:03:3F:80:16:99:48:41:35:63:74:F9:95

```
