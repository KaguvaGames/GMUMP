# GMUMP: for the next person who works on it

## How it is built

- **A thin native layer.** `source/spec.gmidl` has 13 private functions `__ump_sdk_*`. Android: `AndroidSource/Java/GMUMP.java`.
  iOS: `source/src/ios/GMUMP_ios.mm`. They pass Google's answers on as two numbers and a text.
- **Everything else is GML:** the public functions, checks, names, decoders, the pretend mode. So there is no library for
  Windows, macOS, Linux and HTML5: `__ump_native()` is false there.
- Change `spec.gmidl`, run extgen (`extgen --config config.json` in `extensions/GMUMP/source`), then
  `python tools/make_ext_yy.py`, which writes GMUMP.yy (options, Gradle line, Podfile line, Info.plist).
- After a change of the iOS code: `tools/mac/fetch_ump_ios.sh` (Google's headers), then `tools/mac/build_xcframework.sh`.
  Commit the new `iOSSourceFromMac/GMUMP.zip`. Google's library is not inside it: CocoaPods links it.

## Tests

| What | How |
|---|---|
| Windows PC | `tools/windows/on_windowspc.sh` |
| Mac | `tools/mac/ump_run_mac.sh` |
| Web | `tools/web/run_web.sh` |
| iOS simulator | `tools/mac/ump_ios_build.sh sim`, then `PRESS="Consent;Manage options\|Confirm choices;..." tools/mac/ump_ios_sim.sh` |
| Android | `tools/android/build_android.ps1 -Config Autotest`, or `tools/android/on_windowspc.sh` |
| Beside GMEXT-AdMob | `tests/make_beside_admob.py`, then build that project with the same scripts |

The configuration `Autotest` starts the self-test by itself; `-autotest`, `GMUMP_AUTOTEST=1` and `?autotest=1` do too.
Tests are marked: `[read]` known strings, `[pretend]` the made-up form, `[google]` Google's real SDK and server.

## Traps

- **GML uses a parameter's default when the caller passes `undefined`.** That is why "not in this list" is 0 in
  `ump_get_ad_choice(vendor, provider_id)`.
- In a struct literal, `{ t: self }` gives the *new* struct. Use a local variable first.
- A script may not have the extension's name (`GMUMP`): hence `GMUMP_functions`.
- iOS: just after an update, the privacy options form can answer `FormUnavailable`, "is being loaded. Please try again
  later". Try again after a moment.
- iOS: the SDK keeps a loaded form in a hidden web view. A script that presses buttons must look only at a presented one.
- Igor leaves `Fw/` empty when it runs on the Mac itself: `ump_ios_build.sh` unpacks the framework.
- iOS simulator: Xcode's debug builds put the game in `GMUMP.debug.dylib`, and then GameMaker's own memory functions are
  used by the system too: a crash in Apple's shader compiler ("pointer being freed was not allocated"), seen
  once in several runs. The script builds with `ENABLE_DEBUG_DYLIB=NO`, and it has not come back.
- Android emulator: it keeps "wifi off" for the next run. `ump_emu.sh` switches the network on and pings before each run;
  without network most `[google]` checks still pass, because an error with a reason is a correct answer. So look for
  "pressed"/"tap" lines and `Europe: the saved answer is read` before you trust a result.
- Web test: `tools/web/run_web.sh <folder>` builds and runs here; `tools/web/remote_run.sh <site> <output>` runs a built
  site in Edge on the Windows PC. A browser without a graphics card draws a few frames a second, so a self-test step
  fails only after its seconds and 90 frames.
- Android build: start Igor and Gradle through `cmd` with the log written there. PowerShell's own `*>` waits forever for
  Gradle's background process.
- Google's Android SDK keeps a loaded privacy options form until it was shown once, also after a reset and an update for
  another place. The self-test shows the old one first (form 3), then the US one (form 4).
- The Android SDK copy on `D:` (exFAT) makes Gradle extremely slow. Build on an NTFS disk.
- Apps linked with the iOS 27 SDK need UIKit scenes, which GameMaker 2024.14 lacks. The script marks test apps as iOS 18.

## Open points

- Google stops publishing its iOS SDKs to CocoaPods in December 2026. 3.1.0 stays. A later version needs Swift Package
  Manager, which GameMaker 2024.14 does not offer to extensions, or the library inside the package, which Google's
  licence does not clearly allow.
- No page of Google says if UMP may be used in a game without Google ads.
- US National GPP version 3 (November 2026) has other fields: it is kept as text. TCF 2.4 is announced.
- The company numbers and "reads by itself" table in the guide were checked on 2026-12-19.

## Real-phone hand test (2026-12-23)
- Build configuration `Hand` (macro `DEMO_HAND`): the demo starts with Europe chosen, forgets old answers, and writes
  every answer to `gmump_hand_log.txt` (one line at a time, the file is closed after each) and to the log
  (`[GMUMP hand]`); `done RESULT=HAND` follows the answer to the privacy options form. Google's sample app ID and debug
  place only; no AdMob account. Build the APK with `build_android.ps1 -Config Hand -Debuggable`: on the Pixel 9 the log
  had no line of this app in any run (other apps logged; not explained), so the log file is copied with `adb run-as`.
- Pixel 9 result: consent "yes" and "no" both decoded for every provider; the privacy options form opens and returns.
  GameAnalytics (IAB vendor 1267) gets "no events": Google's sample message does not list it. The hand log now also
  prints the vendor consent bits of Google (755) and GameAnalytics (1267).
- The demo project's Android option "Allow backup" is off since then: with it on, a reinstall brought back an old "no".
- iOS `ump_get_test_device_id()` returns identifierForVendor as it is: on the iPhone 13 Google's console asked for an id
  of that form (a first try with its MD5 left the iPhone outside Europe); with it the iPhone run passed (Consent, then Do not consent). The Hand demo also takes an id from the
  environment variable `GMUMP_TEST_DEVICE`, and logs only the first four letters of the id.
