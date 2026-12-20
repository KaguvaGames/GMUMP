// GMUMP_providers: the player's choice in the form each ad or analytics extension wants it. Optional: delete this script
// when you don't use it. Nothing here calls another extension: the functions only return values, and the examples show
// the line that hands them over. What every company reads by itself is in docs/GUIDE.md (checked 2026-12-19).
//
// Every struct has ready: false means that there is no answer yet. Don't start the provider then.
// The numbers are the companies' ids: IAB list (vendor-list.consensu.org/v3), Google's list ("provider id").
// They only count when you added the company to your message in AdMob > Privacy & messaging > "Review your ad partners".

#macro UMP_VENDOR_UNITY 1549
#macro UMP_VENDOR_OPERA 1135
#macro UMP_VENDOR_ADJUST 597
#macro UMP_VENDOR_GAMEANALYTICS 1267
#macro UMP_PROVIDER_UNITY 3234
#macro UMP_PROVIDER_IRONSOURCE 2878
#macro UMP_PROVIDER_META 89
#macro UMP_PROVIDER_ADJUST 2822
#macro UMP_PROVIDER_APPSFLYER 2577
#macro UMP_PROVIDER_APPLOVIN 1301
#macro UMP_PROVIDER_TENJIN 14034

/// @ignore
function __ump_ready(_choice) { return _choice.level != UmpAdLevel.Unknown; }

/// @desc GMEXT-AdMob. Google's ad SDK reads everything by itself: only wait for ready.
/// @returns {Struct} ready, level (UmpAdLevel), restricted_data (bool: the player opted out in a US state)
/// @example var _c = ump_for_admob(); if (_c.ready) admob_initialize(my_callback);
function ump_for_admob()
{
    var _c = ump_get_ad_choice();
    return { ready: ump_can_request_ads(), level: _c.level, restricted_data: _c.us_opted_out == UmpAnswer.Yes };
}

/// @desc GMEXT-LevelPlay and GMEXT-IronSource. The SDK (7.7.0 and later) reads the European answer by itself; the US
/// answer must be passed, before the start.
/// @returns {Struct} ready, consent (bool), do_not_sell (String "true" / "false")
/// @example var _c = ump_for_levelplay(); levelplay_set_metadata("do_not_sell", _c.do_not_sell); levelplay_init(...);
function ump_for_levelplay()
{
    var _c = ump_get_ad_choice(0, UMP_PROVIDER_IRONSOURCE);
    return { ready: __ump_ready(_c), consent: _c.gdpr_applies == UmpAnswer.Yes ? _c.personalised : _c.allowed, do_not_sell: (_c.us_opted_out == UmpAnswer.Yes) ? "true" : "false" };
}

/// @desc GMEXT-Facebook. Meta reads nothing by itself. Switch both options off in the extension's settings, and turn
/// them on with these values.
/// @returns {Struct} ready, auto_log_events (bool), advertiser_id (bool), data_processing_options (array), country, state
/// @example var _c = ump_for_facebook(); fb_set_data_processing_options(_c.data_processing_options, _c.country, _c.state);
///   fb_set_advertiser_id_collection_enabled(_c.advertiser_id); fb_set_auto_log_app_events_enabled(_c.auto_log_events);
function ump_for_facebook()
{
    var _c = ump_get_ad_choice(0, UMP_PROVIDER_META);
    var _opted_out = _c.us_opted_out == UmpAnswer.Yes;
    return {
        ready: __ump_ready(_c),
        auto_log_events: (_c.gdpr_applies == UmpAnswer.Yes) ? _c.personalised : _c.allowed,
        advertiser_id: _c.personalised,
        data_processing_options: _opted_out ? ["LDU"] : [], // Limited Data Use
        country: 0, // 0, 0: Meta finds the place by itself
        state: 0
    };
}

/// @desc GMEXT-Firebase (Analytics). Firebase reads the TCF string by itself, but never sets analytics_storage from it.
/// @returns {Struct} ready, ad_storage, analytics_storage, ad_user_data, ad_personalization (bool each)
/// @example var _c = ump_for_firebase();
///   FirebaseAnalytics_SetConsent(_c.ad_storage, _c.analytics_storage, _c.ad_user_data, _c.ad_personalization);
function ump_for_firebase()
{
    var _c = ump_get_ad_choice();
    var _r = { ready: __ump_ready(_c), ad_storage: false, analytics_storage: false, ad_user_data: false, ad_personalization: false };
    if (!_r.ready || __ump_state().under_age) return _r;
    if (_c.gdpr_applies == UmpAnswer.Yes)
    {
        // Google's table: purpose 1 -> ad_storage; 1 and 7 -> ad_user_data; 3 and 4 -> ad_personalization
        var _google = ump_has_vendor_consent(UMP_VENDOR_GOOGLE) == UmpAnswer.Yes;
        var _one = _google && ump_has_purpose_consent(1) == UmpAnswer.Yes;
        _r.ad_storage = _one;
        _r.analytics_storage = _one;
        _r.ad_user_data = _one && ump_vendor_may_use_purpose(UMP_VENDOR_GOOGLE, 7) == UmpAnswer.Yes;
        _r.ad_personalization = _google && ump_has_purpose_consent(3) == UmpAnswer.Yes && ump_has_purpose_consent(4) == UmpAnswer.Yes;
        return _r;
    }
    _r.ad_storage = true;
    _r.analytics_storage = true;
    _r.ad_user_data = _c.personalised;
    _r.ad_personalization = _c.personalised;
    return _r;
}

/// @desc GMEXT-OperaAds. Opera's SDK reads the saved strings by itself, but YoYo's extension (0.0.4) writes its own
/// values over them when it starts: give it the real ones first, or the player's answer is lost for every SDK.
/// @returns {Struct} ready, tc_string, gdpr_applies (bool), us_privacy (String)
/// @example var _c = ump_for_operaads(); opera_ads_set_gdpr(_c.tc_string, _c.gdpr_applies); opera_ads_set_us_privacy(_c.us_privacy);
///   opera_ads_init(my_callback);
function ump_for_operaads()
{
    var _c = ump_get_ad_choice(UMP_VENDOR_OPERA);
    var _usp = ump_get_us_privacy_string();
    if (_usp == "" && _c.us_opted_out != UmpAnswer.Unknown) _usp = (_c.us_opted_out == UmpAnswer.Yes) ? "1YYN" : "1YNN";
    return { ready: __ump_ready(_c), tc_string: ump_get_tc_string(), gdpr_applies: _c.gdpr_applies == UmpAnswer.Yes, us_privacy: _usp };
}

/// @desc GMAdjust. Adjust reads nothing by itself. Before adjust_init.
/// @returns {Struct} ready, eea, ad_personalization, ad_user_data, share_with_partners (bool each)
/// @example var _c = ump_for_adjust(); adjust_set_google_dma_consent(_c.eea, _c.ad_personalization, _c.ad_user_data);
function ump_for_adjust()
{
    var _f = ump_for_firebase(); // Google's own values: Adjust passes them to Google
    var _c = ump_get_ad_choice(UMP_VENDOR_ADJUST, UMP_PROVIDER_ADJUST);
    return {
        ready: _f.ready,
        eea: _c.gdpr_applies == UmpAnswer.Yes,
        ad_personalization: _f.ad_personalization,
        ad_user_data: _f.ad_user_data,
        share_with_partners: (_c.gdpr_applies == UmpAnswer.Yes) ? ump_has_google_provider_consent(UMP_PROVIDER_ADJUST) == UmpAnswer.Yes || ump_has_vendor_consent(UMP_VENDOR_ADJUST) == UmpAnswer.Yes
                                                                : _c.personalised
    };
}

/// @desc GMAppsFlyer. Before appsflyer_start, at every start of the game. (Or let it read the TCF string:
/// appsflyer_enable_tcf_data_collection(true). When both are used, these values win.)
/// @returns {Struct} ready, and 1 / 0 / -1 (yes / no / unknown: AppsFlyerConsentValue) in subject_to_gdpr, data_usage,
/// ads_personalization, ad_storage
/// @example var _c = ump_for_appsflyer(); appsflyer_set_consent(_c.subject_to_gdpr, _c.data_usage, _c.ads_personalization, _c.ad_storage);
function ump_for_appsflyer()
{
    var _f = ump_for_firebase();
    var _gdpr = ump_gdpr_applies();
    if (!_f.ready) return { ready: false, subject_to_gdpr: _gdpr, data_usage: UmpAnswer.Unknown, ads_personalization: UmpAnswer.Unknown, ad_storage: UmpAnswer.Unknown };
    return {
        ready: true,
        subject_to_gdpr: _gdpr,
        data_usage: _f.ad_user_data ? UmpAnswer.Yes : UmpAnswer.No,
        ads_personalization: _f.ad_personalization ? UmpAnswer.Yes : UmpAnswer.No,
        ad_storage: _f.ad_storage ? UmpAnswer.Yes : UmpAnswer.No
    };
}

/// @desc GMGameAnalytics. GameAnalytics reads nothing by itself. Before gameanalytics_initialize.
/// @returns {Struct} ready, event_submission (bool), advertising_id (bool)
/// @example var _c = ump_for_gameanalytics(); gameanalytics_set_enabled_advertising_id_tracking(_c.advertising_id);
///   gameanalytics_set_enabled_event_submission(_c.event_submission);
function ump_for_gameanalytics()
{
    var _c = ump_get_ad_choice(UMP_VENDOR_GAMEANALYTICS);
    var _events = _c.allowed;
    // It asks for consent to purposes 1, 3 and 5 in the IAB's list. Without a place on your message: no events in Europe
    if (_c.gdpr_applies == UmpAnswer.Yes) _events = ump_vendor_may_use_purpose(UMP_VENDOR_GAMEANALYTICS, 1) == UmpAnswer.Yes;
    if (__ump_state().under_age) _events = false;
    return { ready: __ump_ready(_c), event_submission: _events, advertising_id: _c.personalised };
}

/// @desc AppLovin MAX (no extension of ours or YoYo's yet). MAX reads the European answer by itself when the form was
/// closed before its start; the US answer must be passed.
/// @returns {Struct} ready, has_user_consent (bool), do_not_sell (bool)
function ump_for_applovin()
{
    var _c = ump_get_ad_choice(0, UMP_PROVIDER_APPLOVIN);
    return { ready: __ump_ready(_c), has_user_consent: (_c.gdpr_applies == UmpAnswer.Yes) ? _c.personalised : _c.allowed, do_not_sell: _c.us_opted_out == UmpAnswer.Yes };
}

/// @desc Tenjin (no extension yet). It reads the saved answer when the game calls its optInOutUsingCMP; with these
/// values the game can choose by itself.
/// @returns {Struct} ready, opt_in, ad_personalization, ad_user_data (bool each)
function ump_for_tenjin()
{
    var _f = ump_for_firebase();
    var _c = ump_get_ad_choice(0, UMP_PROVIDER_TENJIN);
    return { ready: __ump_ready(_c), opt_in: _c.allowed && _c.level > UmpAdLevel.Limited, ad_personalization: _f.ad_personalization, ad_user_data: _f.ad_user_data };
}
