# GMUMP

Google's **User Messaging Platform** (UMP) for GameMaker, as an extension of its own: the privacy consent form for
players in Europe and in US states, for **any** ad or analytics provider, not only AdMob.

- Every part of Google's SDK: ask if a form is needed, load it, show it, privacy options, test places, under-age tag.
- Easy answers: one struct says if this player gets personalised, non-personalised, limited or no ads.
- Reads the saved IAB strings (TCF v2, Google's Additional Consent, GPP, US Privacy) in pure GML, on every platform.
- Ready values for AdMob, LevelPlay, ironSource, Facebook, Firebase, Opera Ads, Adjust, AppsFlyer, GameAnalytics,
  AppLovin MAX and Tenjin. None of them is needed.
- A clearly marked pretend form on desktop and web, to try your game's flow without a phone.

It is not legal advice, and not made or endorsed by Google. You need an AdMob account with a published message: see
[the guide](docs/GUIDE.md#1-what-you-need-from-google).

```gml
ump_gather_consent(function(_result)                // at every start of the game
{
    if (!ump_can_request_ads()) return;             // no ads yet
    var _c = ump_get_ad_choice();
    show_debug_message($"Ads: {_c.level_name}, because {_c.reason}");
    // now start your ad and analytics SDKs: docs/GUIDE.md, part 6
});

// in the settings menu: show this button only when ump_is_privacy_options_required()
ump_show_privacy_options_form(function(_result) { });
```

**[Guide](docs/GUIDE.md)**: setup, the flow, Apple's tracking question, every provider, every function, errors.

## Platforms

| Platform | What works |
|---|---|
| Android (6.0, API 23 or later) | Google's form, UMP 4.0.0, downloaded by Gradle |
| iOS (15 or later) | Google's form, UMP 3.1.0, downloaded by CocoaPods |
| Windows, macOS, Linux, HTML5 | Google has no UMP there. Requests answer `NotSupported`; the decoders and the pretend form work |

Google's SDK is **not** in this repository: your build downloads it from Google.

![Google's European form on iOS](docs/pictures/ios_google_europe.png)

## Test results (2026-12-19)

The self-test has three kinds of checks: known strings, the pretend form, and Google's real SDK and server with
Google's public sample app IDs.

| Where | Checks | What ran |
|---|---|---|
| Windows | 377 passed | known strings, pretend form |
| macOS | 377 passed | the same |
| Linux (Ubuntu 24.04) | 377 passed | the same, before the last small change (the answer for players under the age of consent) |
| HTML5 (Edge) | 377 passed | the same |
| iOS simulator | 353 passed | known strings, Google's real European and US forms, opened and answered |
| iOS simulator, no network | 346 passed | every request answers once, with a reason |
| iOS simulator, wrong app ID | 346 passed | the same |
| Android 15 emulator | 357 passed | as on iOS |
| Android emulator, no network | 348 passed | every request answers once, with a reason |

**Not tried:** a real Android phone or a real iPhone. A real AdMob account, app ID or published message. Apple's
tracking window together with Google's form. The handing over to each provider's own SDK: only the values are tested, not
that the provider's server gets them.

## Beside GMEXT-AdMob

One project with GMUMP and YoYo's GMEXT-AdMob 2.0.2, built with both possible copies of `ExtensionCore` (ours, theirs):

| | Result |
|---|---|
| iOS | builds; one `GoogleUserMessagingPlatform` 3.1.0 pod, one copy of its classes; in the simulator 356 checks passed, then AdMob started and loaded Google's test ad |
| iOS, both write the app ID | builds too, but turn our option `iOSWriteAppId` off anyway |
| Android | builds; none of the 18,544 classes is there twice, one copy of UMP; in the emulator 360 checks passed with each `ExtensionCore`, then AdMob started and loaded Google's test ad |


## The demo

`source/GMUMP_gml` is one screen: the test place, the whole start, a settings button for the privacy options, what the
player allowed, and what each provider would get. On desktop and web it uses the pretend form.

## Files

| Folder | |
|---|---|
| `source/GMUMP_gml/extensions/GMUMP` | the extension: `source/spec.gmidl`, Java, Objective-C++ |
| `source/GMUMP_gml/scripts/GMUMP_*` | the GML side: functions, saved answer, decoders, providers, pretend mode |
| `tests` | the test strings' generator, the project with GMEXT-AdMob, the button presser for the iOS simulator |
| `tools` | build and test scripts |

Licence: [LICENSE](LICENSE), [LICENSE-THIRD-PARTY.txt](LICENSE-THIRD-PARTY.txt).

## Support

GMUMP is free, also in games that you sell (see the licence). If it helps your game, you can support Kaguva Games
on Ko-fi: https://ko-fi.com/kaguva. Tips pay for new extensions and test devices. They are never required.
