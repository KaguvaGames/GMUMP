# GMUMP guide

This is a technical guide, **not legal advice**. Which rules apply to your game, and what you must ask, is for you and
your lawyer. Facts about other companies were checked on **2026-12-19**; the sources are linked. Check them again before
a release: SDKs change.

1. [What you need from Google](#1-what-you-need-from-google)
2. [Set up the project](#2-set-up-the-project)
3. [The flow](#3-the-flow)
4. [Apple's tracking question](#4-apples-tracking-question)
5. [What the player chose](#5-what-the-player-chose)
6. [Ad and analytics providers](#6-ad-and-analytics-providers)
7. [In one game with GMEXT-AdMob](#7-in-one-game-with-gmext-admob)
8. [Testing](#8-testing)
9. [Pretend mode](#9-pretend-mode)
10. [All functions](#10-all-functions)

## 1. What you need from Google

The form is not inside this extension. Google's server sends it, and you write it on Google's website:

1. An **AdMob account** that Google approved. Google's
   [start page](https://developers.google.com/admob/android/privacy) asks for this.
2. Your game as an **app** in AdMob, one for Android and one for iOS. Each has an app ID: `ca-app-pub-…~…`.
3. A **published message** in AdMob > *Privacy & messaging*: "European regulations" (GDPR), and "US state regulations" if
   you want it. Without a published message there is no form, and the request may fail.
4. The companies your game uses, added to the message: *Privacy & messaging > European regulations > Review your ad
   partners*. Choose *custom ad partners*; up to 700 are possible
   ([Google's help](https://support.google.com/admob/answer/10113004)). A company that is not in your message gets no
   consent from it.

**May I use it without showing AdMob ads?** We found no Google page that allows it and none that forbids it. Google's
own description says that the SDK is for customers of AdMob and Google Ad Manager. So you need an AdMob account and a
published message, and it works technically with any provider. If your game shows no Google ads at all, **ask AdMob
support first**, or use the consent form of your ad network.

**Must I use it?** No. Google asks for *a* certified consent platform for personalised ads in the EEA, the UK and
Switzerland ([source](https://support.google.com/admob/answer/13554116)); UMP is Google's own one (number 300).

**Does the form cover other companies?** Yes, the ones you added: from the IAB's list (Global Vendor List) and from
Google's list (Ad Technology Providers). UMP only *saves* the answer on the device. It sends it to nobody. Each SDK reads
it by itself or must be told: see part 6.

## 2. Set up the project

1. Import the package, or copy `extensions/GMUMP`, `extensions/ExtensionCore` and these scripts: `ExtensionCore_api`,
   `GMUMP_API`, `GMUMP_functions`, `GMUMP_decoders`, `GMUMP_saved`. Optional: `GMUMP_providers` and `GMUMP_pretend`.
   `GMUMP_pretend` can stay out of a released game only if you also remove the calls to it in `GMUMP_functions`.
2. Open the extension `GMUMP` and fill the options:

| Option | Meaning |
|---|---|
| `AndroidAppId` | Your Android app ID. It starts as Google's public sample ID, for tests only |
| `iOSAppId` | Your iOS app ID. It starts as Google's public sample ID |
| `iOSWriteAppId` | On: this extension writes `GADApplicationIdentifier` into Info.plist. Turn it **off** when GMEXT-AdMob is in the project |

3. **Android:** minimum SDK 23 or later. Gradle downloads `com.google.android.ump:user-messaging-platform:4.0.0`.
4. **iOS:** version 15 or later, and CocoaPods on the Mac. It downloads `GoogleUserMessagingPlatform` 3.1.0.

Google says that it publishes new versions of its iOS SDKs to CocoaPods only until December 2026. Version 3.1.0 stays
there. GameMaker 2024.14 can't use Swift packages from an extension, so a later version needs a new way to fetch it.

## 3. The flow

Do this at **every** start of the game, before any ad or analytics SDK starts:

```gml
// Create event of the first object
consent_done = false;

ump_gather_consent(function(_result)
{
    // the form is closed, or was not needed, or something failed
    if (!_result.success) show_debug_message($"Consent: {_result.code_name}: {_result.message}");
    start_ads_once();
});

// The answer of an earlier day may already be enough: no need to wait for the network
if (ump_can_request_ads()) start_ads_once();

function start_ads_once()
{
    if (consent_done || !ump_can_request_ads()) return;
    consent_done = true;
    var _c = ump_for_admob();
    if (_c.ready) admob_initialize(function(_r) {});   // or your provider, see part 6
}
```

`ump_gather_consent` is `ump_request_update` and then `ump_load_and_show_form_if_required`, the order of Google's guide.
When it fails (no network, for example), still look at `ump_can_request_ads()`: an old answer counts.

**The settings button.** Where the rules ask for it, players must be able to change their mind at any time:

```gml
// Draw the button only when this is true
if (ump_is_privacy_options_required()) draw_my_privacy_button();

// When it is pressed
ump_show_privacy_options_form(function(_result)
{
    // the form is closed: hand the new choice to your providers again (part 6)
});
```

In US states this button is the **only** way to the form: the start never shows it there.

Right after the start the SDK may still be loading this form. The request then fails with `FormUnavailable` and the text
"is being loaded. Please try again later": let the player press again.

**Callbacks.** Each request calls its callback once, in a later frame, also when it fails. `result`:

| Field | Meaning |
|---|---|
| `success` | true or false |
| `code`, `code_name` | `UmpError` and its name |
| `sdk_code` | Google's own number |
| `message` | Google's text, or ours. For logs, not for players |

`success` after a form means "the form was closed without an error", not "the player said yes". A second request while
one is running gets `UmpError.Busy`.

**While a form is open** the game may keep running behind it: on iOS it does. Pause your game before you open one.

**Children.** `under_age: true` tells Google that the player is under the age of consent. `ump_get_ad_choice` then never
says personalised. Seen with Google's sample app on iOS (2026-12-19): for an under-age player in Europe, Google shows
no form, saves no strings, answers `Obtained` and lets you ask for ads. `ump_get_ad_choice()` then says `Limited`.

## 4. Apple's tracking question

Since iOS 14.5, an app must ask with Apple's own window (App Tracking Transparency, ATT) before it reads the advertising
id (IDFA). That is a separate question, and both may be needed. Two ways:

**A. Google's form asks it.** Publish an *IDFA explainer message* in AdMob > Privacy & messaging. UMP then shows your
explanation and Apple's window itself, in the right order ([source](https://support.google.com/admob/answer/10114020)).
Info.plist needs `NSUserTrackingUsageDescription`. Don't ask with another extension before it: once Apple's question is
answered, Google's explainer is no longer shown.

**B. You ask it,** with YoYo's extension GMEXT-AppTrackingTransparency. Publish **no** IDFA message, and ask after UMP:

```gml
ump_gather_consent(function(_result)
{
    if (os_type == os_ios && AppTrackingTransparency_available()
        && AppTrackingTransparency_status() == AppTrackingTransparencyStatus.NotDetermined)
        AppTrackingTransparency_request(function(_status) { start_ads_once(); });
    else start_ads_once();
});
```

"After UMP" in way B is our advice, not a rule we found at Google. It keeps Apple's window from coming before any
explanation. We have not tested B with that extension.

## 5. What the player chose

`ump_can_request_ads()` only says that the player was asked as needed. **It is also true when they refused everything.**
What they allowed:

```gml
var _c = ump_get_ad_choice();          // for Google
switch (_c.level)
{
    case UmpAdLevel.Unknown:          break; // no answer yet: show no ads
    case UmpAdLevel.None:             break; // this company may do nothing
    case UmpAdLevel.Limited:          break; // only limited ads: no storage on the device, no id
    case UmpAdLevel.NonPersonalised:  break; // ads, but not chosen for this player
    case UmpAdLevel.Personalised:     break; // everything
}
show_debug_message(_c.reason);
```

| Field | Meaning |
|---|---|
| `level`, `level_name` | see above; higher is more |
| `personalised`, `allowed` | two short answers: is it `Personalised`; is it above `None` |
| `gdpr_applies`, `us_opted_out` | `UmpAnswer`: Yes 1, No 0, Unknown -1 |
| `reason` | a sentence for your log |

For another company give its number in the IAB's list, or 0 and its number in Google's list:
`ump_get_ad_choice(UMP_VENDOR_UNITY)`, `ump_get_ad_choice(0, UMP_PROVIDER_META)`.

The rules come from [Google's table](https://support.google.com/admob/answer/9760862). Personalised ads need consent to
purposes 1, 3 and 4. Non-personalised ads need consent to purpose 1. Both also need 2, 7, 9 and 10, by consent or
"legitimate interest". In a US state, an opt-out makes it `NonPersonalised`. Other companies may use other purposes: the
struct is a good summary, not their contract.

The saved values keep the IAB's public names, such as `IABTCF_TCString`, for every SDK in the app to read. Read them with
`ump_get_iab_value(name)`, or use the decoders, which work on every platform and need no SDK: `ump_tcf_decode` (TCF v2 up
to 2.3), `ump_ac_decode` (versions 1 and 2), `ump_gpp_decode` (US sections; US National version 3 stays text) and
`ump_us_privacy_decode`.

## 6. Ad and analytics providers

`GMUMP_providers` turns the answer into what each extension takes. It calls none of them, so it works without them. Every
struct has `ready`: when it is false, there is no answer yet, so don't start that provider.

**Read by itself:** the SDK finds UMP's saved answer. **You pass:** what your game must hand over, before the start.

| Provider | Reads by itself | You pass | Source |
|---|---|---|---|
| AdMob (GMEXT-AdMob) | everything: TC, AC, GPP, US privacy | nothing: start it after the form | [AdMob](https://developers.google.com/admob/android/privacy) |
| Unity LevelPlay, ironSource (GMEXT-LevelPlay, GMEXT-IronSource) | Google's AC consent, from SDK 7.7.0 | US opt-out: `do_not_sell` | [Unity](https://docs.unity.com/en-us/grow/levelplay/sdk/android/regulation-advanced-settings) |
| Meta (GMEXT-Facebook) | nothing documented | event logging, advertiser id, Limited Data Use | [Meta](https://developers.facebook.com/docs/app-events/gdpr-compliance) |
| Firebase Analytics (GMEXT-Firebase) | TC string: the ad consents | `analytics_storage` | [Google](https://developers.google.com/tag-platform/security/guides/implement-TCF-strings) |
| Opera Ads (GMEXT-OperaAds) | TC string and US privacy, **but see below** | both, before its start | YoYo's extension 0.0.4, read by us |
| Adjust (GMAdjust) | nothing documented | Google's DMA consent, partner sharing | [Adjust](https://dev.adjust.com/en/sdk/android/features/privacy) |
| AppsFlyer (GMAppsFlyer) | TC string, only after you turn it on | the four consent values, or turn the reading on | [AppsFlyer](https://dev.appsflyer.com/hc/docs/android-send-consent-for-dma-compliance) |
| GameAnalytics (GMGameAnalytics) | nothing documented | event sending, advertising id | [GameAnalytics](https://docs.gameanalytics.com) |
| AppLovin MAX | TC string (SDK 11) and AC (SDK 12.1) | US opt-out: `setDoNotSell` | [AppLovin](https://support.applovin.com/en/max/android/overview/privacy) |
| Tenjin | purpose 1, when you call `optInOutUsingCMP` | that call, and Google's DMA values | [Tenjin](https://tenjin.com/docs/mmp-sdk-android/) |

**Companies in the IAB's list need their place in your message.** In Europe the TC string has one consent bit per
company (vendor), and a company only gets it when your message in AdMob lists it. GameAnalytics (vendor 1267, purposes 1,
3 and 5) is not in Google's sample message: with Google's sample app ID, `ump_for_gameanalytics()` answers no events
even when the player agreed to everything (seen on a Pixel 9). Add the company to your own message before you trust that
answer.

"Nothing documented" means that we found nothing about it in the company's documents. We did not test these companies'
servers. The function names in the examples below were read in the extensions' own code.

```gml
// Before each provider's start. Use only the ones in your game.
var _c = ump_for_levelplay();
levelplay_set_metadata("do_not_sell", _c.do_not_sell);

_c = ump_for_facebook();   // switch both options off in the extension first
fb_set_data_processing_options(_c.data_processing_options, _c.country, _c.state);
fb_set_advertiser_id_collection_enabled(_c.advertiser_id);
fb_set_auto_log_app_events_enabled(_c.auto_log_events);

_c = ump_for_firebase();
FirebaseAnalytics_SetConsent(_c.ad_storage, _c.analytics_storage, _c.ad_user_data, _c.ad_personalization);

_c = ump_for_operaads();
opera_ads_set_gdpr(_c.tc_string, _c.gdpr_applies);
opera_ads_set_us_privacy(_c.us_privacy);

_c = ump_for_adjust();
adjust_set_google_dma_consent(_c.eea, _c.ad_personalization, _c.ad_user_data);

_c = ump_for_appsflyer();
appsflyer_set_consent(_c.subject_to_gdpr, _c.data_usage, _c.ads_personalization, _c.ad_storage);

_c = ump_for_gameanalytics();
gameanalytics_set_enabled_advertising_id_tracking(_c.advertising_id);
gameanalytics_set_enabled_event_submission(_c.event_submission);
```

**Opera Ads can erase the player's answer.** YoYo's GMEXT-OperaAds for Android writes its own values over
`IABTCF_gdprApplies`, `IABTCF_TCString` and `IABUSPrivacy_String` when it starts. If you don't pass the real ones first,
every other SDK in the game then reads the wrong answer.

`ump_for_levelplay` and `ump_for_applovin` also have the consent as a bool, for SDK versions too old to read it.

## 7. In one game with GMEXT-AdMob

GMEXT-AdMob 2.0.2 has UMP inside, so a game with only AdMob doesn't need GMUMP. Both can be in one project:

- **Use only one of them for consent.** Both talk to the same SDK and the same saved answer. Don't mix
  `admob_consent_*` and `ump_*` calls.
- **iOS:** turn the option `iOSWriteAppId` of GMUMP **off**, because GMEXT-AdMob writes the same Info.plist key.
- **Android:** give both extensions the same app ID. Or empty `AndroidAppId` of GMUMP: it then uses the one in the
  manifest, which GMEXT-AdMob writes.
- A project has one `ExtensionCore`. Keep the newer one when GameMaker asks.

What we built and ran with both is in the [README](../README.md#beside-gmext-admob).

## 8. Testing

Google's sample app IDs show a real form ("Publisher Test Ads"), so you can try everything before you have an account. To
see the form outside Europe:

```gml
ump_gather_consent(callback, {
    debug_geography: UmpGeography.Eea,               // or RegulatedUsState, Other
    test_devices: [ump_get_test_device_id()]         // real phones; emulators and simulators need none
});
```

On iOS `ump_get_test_device_id()` gives the app's `identifierForVendor`, the form in which Google's SDK prints the id in
Xcode's console (checked on an iPhone 13: with it, Google showed the European form there). iOS gives a new one when every app of yours was removed, so the id changes then.
`ump_reset()` forgets the answer, so that the form comes again. Remove these options and `ump_reset` before a release.

**Android's backup brings the answer back.** With `allowBackup` on (GameMaker's Android option "Allow backup"), Android
saves the app's settings, Google's answer with them, and puts them back when the game is installed again or moved to a
new phone. For a player that is usually what you want: the answer stays valid for about a year. For tests it is not: a
fresh install can start with the last answer. Turn "Allow backup" off in test builds, or call `ump_reset()` first. On a
Pixel 9 we saw an old "no" come back after the app was removed and installed again.

**Changing `debug_geography` while the game runs:** Google's SDK loads the privacy options form in the background. Just after
an update iOS can answer `FormUnavailable`: try again after a moment. Android keeps the form it loaded before until it
was shown once, even after `ump_reset`. So close and start the game again to test another place.

On emulators Google uses one fixed id for all of them, so `ump_get_test_device_id()` is different there. On a real phone
it should be the id that Google prints in logcat; we have not checked that on a phone.

Options of `ump_request_update` and `ump_gather_consent`:

| Option | Meaning |
|---|---|
| `app_id` | Android: another app ID than the extension option |
| `under_age` | true: the player is under the age of consent |
| `debug_geography` | `UmpGeography`: where a test device pretends to be |
| `test_devices` | one id, or an array of ids |
| `force_testing` | Google's "force testing" switch. Never in a released game |
| `consent_sync_id` | shares the European answer between your apps: a UUID, or 22 to 150 allowed characters |

## 9. Pretend mode

Windows, macOS, Linux and HTML5 have no UMP. There, every request answers `UmpError.NotSupported`, `ump_can_request_ads()`
is false and `ump_get_ad_choice().level` is `Unknown`. To try your game's flow there, use the made-up form:

```gml
ump_pretend_start({ geography: UmpGeography.Eea });   // before the first request; false on phones
ump_pretend_draw();                                   // in a Draw GUI event, last
```

**It is not consent.** The form says so on its face. It asks no server, and its string has the platform number 0. It is a
tool for developers: never ship it. `fail_update` and `fail_form` in its options make a request fail, to try that too.

## 10. All functions

| Requests | |
|---|---|
| `ump_gather_consent(callback, [options])` | the whole start in one call; result also has `can_request_ads` and `step` |
| `ump_request_update(callback, [options])` | asks Google if this player needs a form |
| `ump_load_and_show_form_if_required(callback)` | shows the form if an answer is needed |
| `ump_load_form(callback)`, `ump_show_form(callback)` | the same in two steps; each loaded form can be shown once |
| `ump_show_privacy_options_form(callback)` | the form where players change their answer |

| State | |
|---|---|
| `ump_is_supported()` | Android, iOS, or the pretend mode is on |
| `ump_can_request_ads()` | the player was asked as needed. False until the first request of this run |
| `ump_get_consent_status()` | `UmpConsentStatus`: Unknown, NotRequired, Required, Obtained |
| `ump_get_privacy_options_status()`, `ump_is_privacy_options_required()` | must the game show the settings button? |
| `ump_is_form_available()` | is there a form to load? |
| `ump_reset()` | forgets the answer: tests only |
| `ump_get_version()`, `ump_get_sdk_version()`, `ump_get_test_device_id()` | texts |

| The saved answer | |
|---|---|
| `ump_get_ad_choice([vendor], [provider_id])` | the summary of part 5 |
| `ump_gdpr_applies()`, `ump_us_opted_out()` | `UmpAnswer` |
| `ump_has_purpose_consent(purpose)`, `ump_has_purpose_legitimate_interest(purpose)` | purposes 1 to 11 |
| `ump_has_vendor_consent(vendor)`, `ump_has_vendor_legitimate_interest(vendor)`, `ump_is_vendor_disclosed(vendor)` | a company of the IAB's list |
| `ump_vendor_may_use_purpose(vendor, purpose)` | consent, legitimate interest and your own limits together |
| `ump_has_google_provider_consent(provider_id)` | a company of Google's list |
| `ump_has_special_feature_consent(feature)` | 1 exact location, 2 telling devices apart by scanning |
| `ump_get_publisher_restriction(purpose, vendor)` | -1 none, 0 not allowed, 1 needs consent, 2 needs legitimate interest |
| `ump_get_tc_string()`, `ump_get_ac_string()`, `ump_get_gpp_string()`, `ump_get_us_privacy_string()` | the raw strings |
| `ump_get_iab_values()`, `ump_get_iab_value(name, [default])` | every saved value |

| Decoders (every platform) | |
|---|---|
| `ump_tcf_decode(text)`, `ump_ac_decode(text)`, `ump_gpp_decode(text)`, `ump_us_privacy_decode(text)` | a struct with `valid` and `error`. Fields: see the comments in `GMUMP_decoders` |

| Providers | |
|---|---|
| `ump_for_admob()`, `ump_for_levelplay()`, `ump_for_facebook()`, `ump_for_firebase()`, `ump_for_operaads()`, `ump_for_adjust()`, `ump_for_appsflyer()`, `ump_for_gameanalytics()`, `ump_for_applovin()`, `ump_for_tenjin()` | see part 6 |

| Pretend mode | |
|---|---|
| `ump_pretend_start([options])`, `ump_pretend_stop()`, `ump_pretend_draw()` | on, off, draw |
| `ump_pretend_is_form_open()`, `ump_pretend_answer(answer, [purposes])` | for your own automatic tests |

Names for logs: `ump_error_name`, `ump_consent_status_name`, `ump_privacy_options_name`, `ump_answer_name`,
`ump_ad_level_name`.

### Errors

| `UmpError` | Meaning |
|---|---|
| `None` 0 | it worked |
| `Internal` 1, `SdkError` -100 | an error at Google; read `message` |
| `Network` 2, `Timeout` 4 | no network, or too slow |
| `InvalidOperation` 3 | Android: wrong app ID, no published message, or a wrong order |
| `InvalidAppId` 5, `Misconfigured` 6, `FormAlreadyUsed` 7, `InvalidViewController` 9 | iOS |
| `FormUnavailable` 8 | there is no form: ask first with `ump_request_update` |
| `NotSupported` -2 | this platform has no UMP |
| `InvalidArgument` -3 | `message` says which one |
| `NoActivity` -5 | Android: the game is not on the screen |
| `Busy` -6 | another request is running |

**A wrong app ID, or no published message**, answers `InvalidOperation` on Android and `Misconfigured` on iOS, with
Google's explanation in `message`. On iOS Google's SDK may still say `ump_can_request_ads()` afterwards, although nobody
was asked. `ump_get_ad_choice()` stays `Unknown`, so decide with that one.
