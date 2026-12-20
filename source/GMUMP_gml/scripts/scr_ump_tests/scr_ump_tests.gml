// The self-test: every check of GMUMP that a program can do. new UmpTests() runs the checks that need no waiting, then
// step() once per frame until it returns true. list holds { name, pass, detail }, info holds lines of text.
// Three kinds, marked in each name:
//   [read]    readers of strings and made-up saved values: the same on every platform
//   [pretend] the flow with the pretend form (Windows, macOS, Linux, HTML5)
//   [google]  Google's real SDK (Android, iOS). What Google answers depends on its servers and on the app id, so these
//             checks want one answer per request, with a known code; the info lines say what the answer was.

/// @desc Google's public sample app: the self-test of the phones asks Google with it
function ump_sample_app_id()
{
    return (os_type == os_ios) ? "ca-app-pub-3940256099942544~1458002511" : "ca-app-pub-3940256099942544~3347511713";
}

/// @ignore Google's sample app, on a device that pretends to be somewhere else
function __ump_test_options(_geography)
{
    var _o = { debug_geography: _geography, force_testing: true };
    if (os_type == os_android) _o.app_id = ump_sample_app_id();
    return _o;
}

function UmpTests() constructor
{
    list = [];
    info = [];
    done = false;
    steps = [];       // the checks that wait: { name, seconds, run, after }
    index = -1;
    started = 0;
    frames = 0;
    ending = -1;
    waiting = false;
    calls = {};       // callback name -> how many times it was called
    in_request = false;
    last = undefined; // the result that arrived

    static check = function(_name, _pass, _detail = "")
    {
        array_push(list, { name: _name, pass: bool(_pass), detail: string(_detail) });
        return _pass;
    };
    static equal = function(_name, _got, _want)
    {
        var _a = string(_got);
        var _b = string(_want);
        return check(_name, _a == _b, (_a == _b) ? string_copy(_a, 1, 60) : $"got {string_copy(_a, 1, 200)}, want {string_copy(_b, 1, 200)}");
    };
    static note = function(_text) { array_push(info, _text); };
    static ids_text = function(_a)
    {
        var _s = "";
        for (var _i = 0; _i < array_length(_a); _i++) _s += string(_a[_i]) + " ";
        return _s;
    };

    static called = function(_name) { calls[$ _name] = calls[$ _name] + 1; }; // not ++: it breaks on HTML5

    /// A callback that counts its calls and finishes the step
    static callback = function(_name)
    {
        calls[$ _name] = 0;
        var _t = self; // inside { } self is the new struct
        return method({ t: _t, n: _name }, function(_result)
        {
            t.called(n);
            if (t.in_request) t.check($"{n}: not inside the call itself", false);
            t.last = _result;
            t.waiting = false;
        });
    };
    static add = function(_name, _seconds, _run, _after) { array_push(steps, { name: _name, seconds: _seconds, run: _run, after: _after }); };

    // ------------------------------------------------------------------------------------------------ [read] decoders

    static ones = function(_bits)
    {
        var _a = [];
        for (var _i = 1; _i <= string_length(_bits); _i++) if (string_char_at(_bits, _i) == "1") array_push(_a, _i);
        return _a;
    };
    static same_list = function(_want, _name, _bits)
    {
        var _ids = ones(_bits);
        if (!is_undefined(_want[$ _name])) return ids_text(_ids) == ids_text(_want[$ _name]);
        var _sum = 0;
        for (var _i = 0; _i < array_length(_ids); _i++) _sum += _ids[_i];
        return array_length(_ids) == _want[$ _name + "_n"] && _sum == _want[$ _name + "_sum"];
    };
    static decoders_tcf = function()
    {
        var _v = ump_test_vectors_tcf();
        for (var _i = 0; _i < array_length(_v); _i++)
        {
            var _w = json_parse(_v[_i]);
            var _d = ump_tcf_decode(_w.s);
            var _n = $"[read] TC string {_i + 1} ({_w.kind})";
            if (!check(_n + " is read", _d.valid, _d.error)) continue;
            equal(_n + ": numbers", $"{round(_d.created * 10)} {_d.cmp_id} {_d.cmp_version} {_d.consent_screen} {_d.vendor_list_version} {_d.policy_version}",
                $"{round(_w.created * 10)} {_w.cmp} {_w.cmpv} {_w.screen} {_w.vl} {_w.pol}");
            equal(_n + ": language and country", _d.consent_language + _d.publisher_country, _w.lang + _w.cc);
            check(_n + ": purposes", same_list(_w, "pc", _d.purpose_consents) && same_list(_w, "pli", _d.purpose_legitimate_interests) && same_list(_w, "sf", _d.special_features)
                && _d.purpose_one_treatment == bool(_w.p1t));
            check(_n + ": companies", same_list(_w, "vc", _d.vendor_consents) && same_list(_w, "vli", _d.vendor_legitimate_interests));
            check(_n + ": disclosed companies", same_list(_w, "dv", _d.disclosed_vendors ?? ""));
            var _got = "";
            var _want = "";
            for (var _k = 0; _k < array_length(_w.pr); _k++) _want += $"{_w.pr[_k][0]}/{_w.pr[_k][1]}/{ids_text(_w.pr[_k][2])} ";
            for (var _k = 0; _k < array_length(_d.publisher_restrictions); _k++)
            {
                var _e = _d.publisher_restrictions[_k];
                _got += $"{_e.purpose}/{_e.restriction}/{ids_text(_e.vendors)} ";
            }
            equal(_n + ": the game's limits", _got, _want);
            if (is_struct(_w.pub)) check(_n + ": the game's own part", !is_undefined(_d.publisher)
                && ids_text(ones(_d.publisher.consents)) == ids_text(_w.pub.c) && ids_text(ones(_d.publisher.custom_consents)) == ids_text(_w.pub.cc)
                && ids_text(ones(_d.publisher.custom_legitimate_interests)) == ids_text(_w.pub.cl) && string_length(_d.publisher.custom_consents) == _w.pub.n);
        }
    };
    static decoders_gpp = function()
    {
        var _v = ump_test_vectors_gpp();
        for (var _i = 0; _i < array_length(_v); _i++)
        {
            var _w = json_parse(_v[_i]);
            var _d = ump_gpp_decode(_w.s);
            var _n = $"[read] GPP string {_i + 1}";
            if (!check(_n + " is read", _d.valid && array_length(_d.sections) == array_length(_w.ids), _d.error)) continue;
            for (var _k = 0; _k < array_length(_w.ids); _k++)
            {
                var _s = _d.sections[_k];
                var _want = _w.sec[$ _s.section_name];
                if (!check($"{_n}: {_s.section_name} is known", is_struct(_want) && _s.section_id == _w.ids[_k] && _s.decoded)) continue;
                var _fields = struct_get_names(_want);
                var _wrong = "";
                for (var _f = 0; _f < array_length(_fields); _f++)
                {
                    var _key = _fields[_f];
                    if (_key == "version" || _key == "mspa_version" || string_pos("segment_", _key) > 0) continue;
                    if (_key == "gpc") { if (_s.gpc != (_want.gpc ? UmpAnswer.Yes : UmpAnswer.No)) _wrong += " gpc"; continue; }
                    if (string(_s.fields[$ _key]) != string(_want[$ _key])) _wrong += " " + _key;
                }
                check($"{_n}: {_s.section_name} fields", _wrong == "", _wrong);
            }
        }
        // strings that Google's SDK was reported to save
        equal("[read] US string: default answer", ump_gpp_decode("DBABL~BVQqAAAAAg").us_opted_out, UmpAnswer.No);
        equal("[read] US string: opted out", ump_gpp_decode("DBABL~BVQVAAAAAg").us_opted_out, UmpAnswer.Yes);
        equal("[read] US string: not answered", ump_gpp_decode("DBABL~BAAAAAAAAg").us_opted_out, UmpAnswer.Unknown);
    };
    static decoders_small = function()
    {
        var _a = ump_ac_decode("2~1.10.35~dv.2.3.4");
        check("[read] AC string version 2", _a.valid && _a.version == 2 && ids_text(_a.consented) == "1 10 35 " && ids_text(_a.disclosed) == "2 3 4 ", _a);
        _a = ump_ac_decode("1~1.35.41.101");
        check("[read] AC string version 1", _a.valid && _a.version == 1 && array_length(_a.consented) == 4);
        check("[read] AC string without consent", ump_ac_decode("2~~dv.1.2").valid && array_length(ump_ac_decode("2~~dv.1.2").consented) == 0);
        check("[read] AC string with an empty list", ump_ac_decode("2~1.2~dv.").valid && ump_ac_decode("2~1.2~dv").valid && ump_ac_decode("1~").valid);
        var _bad = ["", "x", "3~1.2", "2", "2~1..2~dv.", "2~1.a~dv.", "2~1.2~xx.3", "2~-5~dv.", "2~12345678901~dv."];
        for (var _i = 0; _i < array_length(_bad); _i++) check($"[read] AC string '{_bad[_i]}' is refused", !ump_ac_decode(_bad[_i]).valid && ump_ac_decode(_bad[_i]).error != "");
        var _u = ump_us_privacy_decode("1YNN");
        check("[read] US Privacy 1YNN", _u.valid && _u.notice == UmpAnswer.Yes && _u.opt_out_sale == UmpAnswer.No && _u.covered_transaction == UmpAnswer.No);
        check("[read] US Privacy 1---", ump_us_privacy_decode("1---").valid && ump_us_privacy_decode("1---").opt_out_sale == UmpAnswer.Unknown);
        _bad = ["", "1YN", "2YNN", "1YXN", "1YNNN", "????"];
        for (var _i = 0; _i < array_length(_bad); _i++) check($"[read] US Privacy '{_bad[_i]}' is refused", !ump_us_privacy_decode(_bad[_i]).valid);
    };
    static decoders_broken = function()
    {
        var _good = json_parse(ump_test_vectors_tcf()[0]).s;
        var _core = string_split(_good, ".")[0];
        var _wrong = 0;
        for (var _i = 0; _i < string_length(_core) - 2; _i += 3) if (ump_tcf_decode(string_copy(_core, 1, _i)).valid) _wrong++;
        equal("[read] a TC string cut anywhere is refused", _wrong, 0);
        var _bad = [undefined, 5, "", ".", "...", "C", "hello world", "BOEFEAyOEFEAyAHABDENAI4AAAB9vABAASA", "C!" + _core, _core + ".I", "日本語のテキスト"];
        for (var _i = 0; _i < array_length(_bad); _i++)
        {
            var _d = ump_tcf_decode(_bad[_i]);
            check($"[read] wrong TC string {_i + 1} is refused", !_d.valid && _d.error != "", _d.error);
        }
        check("[read] a TC string of 60,000 characters is refused", !ump_tcf_decode(string_repeat("C", 60000)).valid);
        var _t = current_time;
        check("[read] a TC string of 40,000 wrong characters ends", !ump_tcf_decode("C" + string_repeat("_", 40000)).valid, $"{current_time - _t} ms");
        _bad = [undefined, "", "DBABL", "DBABL~", "~", "DBABL~A~B", "AAAA~B", "D____w~B", "DBAB" + string_repeat("A", 500), "C" + _core];
        for (var _i = 0; _i < array_length(_bad); _i++)
        {
            var _d = ump_gpp_decode(_bad[_i]);
            check($"[read] wrong GPP string {_i + 1} gives no answer", _d.us_opted_out == UmpAnswer.Unknown, _d.error);
        }
        var _g = ump_gpp_decode("DBABL~DVQVAAAAAg");
        check("[read] a GPP section of a newer version is kept as text", _g.valid && !_g.sections[0].decoded && _g.sections[0].text == "DVQVAAAAAg");
        _g = ump_gpp_decode("DBABMA~" + _core);
        check("[read] a TCF section inside a GPP string is kept as text", _g.valid && _g.sections[0].section_name == "tcfeuv2", _g.error);
        // our own writer (the pretend form) read back
        var _e = __ump_pretend_tcf_values([1, 3, 9]);
        var _r = ump_tcf_decode(_e.IABTCF_TCString);
        check("[read] our test string is read back", _r.valid && _r.purpose_consents == _e.IABTCF_PurposeConsents && _r.vendor_consents == _e.IABTCF_VendorConsents
            && _r.vendor_legitimate_interests == _e.IABTCF_VendorLegitimateInterests && _r.disclosed_vendors == _e.IABTCF_VendorConsents && _r.consent_language == "EN", _r.error);
    };

    // ------------------------------------------------------------------------------------------ [read] saved values

    static use = function(_values) { __ump_state().iab_override = _values; };
    static saved = function()
    {
        var _all = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11];
        use({});
        equal("[read] nothing saved: unknown", $"{ump_gdpr_applies()} {ump_has_purpose_consent(1)} {ump_has_vendor_consent(755)} {ump_us_opted_out()} {ump_has_google_provider_consent(89)}", "-1 -1 -1 -1 -1");
        equal("[read] nothing saved: strings", ump_get_tc_string() + ump_get_ac_string() + ump_get_gpp_string() + ump_get_us_privacy_string(), "");
        use({ IABTCF_gdprApplies: 1 });
        equal("[read] Europe, not answered", ump_get_ad_choice().level, UmpAdLevel.Unknown);
        check("[read] Europe, not answered: no provider is ready", !ump_for_levelplay().ready && !ump_for_facebook().ready && !ump_for_firebase().ready && !ump_for_adjust().ready
            && !ump_for_appsflyer().ready && !ump_for_gameanalytics().ready && !ump_for_applovin().ready && !ump_for_tenjin().ready && !ump_for_operaads().ready);

        use(__ump_pretend_tcf_values(_all));
        var _c = ump_get_ad_choice();
        equal("[read] all allowed: level", _c.level_name, "Personalised");
        check("[read] all allowed: struct", _c.personalised && _c.allowed && _c.gdpr_applies == UmpAnswer.Yes && _c.us_opted_out == UmpAnswer.Unknown && _c.reason != "");
        equal("[read] all allowed: other companies", ump_get_ad_choice(UMP_VENDOR_OPERA).level_name + ump_get_ad_choice(0, UMP_PROVIDER_META).level_name, "PersonalisedPersonalised");
        equal("[read] a company that was not in the form", ump_get_ad_choice(12).level_name + ump_get_ad_choice(0, 5555).level_name, "NoneNone");
        equal("[read] company answers", $"{ump_has_vendor_consent(755)} {ump_has_vendor_consent(754)} {ump_has_vendor_consent(99999)} {ump_has_vendor_legitimate_interest(755)} {ump_is_vendor_disclosed(755)} {ump_has_google_provider_consent(89)} {ump_has_google_provider_consent(90)}", "1 0 0 1 1 1 0");
        var _f = ump_for_firebase();
        check("[read] all allowed: Firebase", _f.ready && _f.ad_storage && _f.analytics_storage && _f.ad_user_data && _f.ad_personalization);
        check("[read] all allowed: LevelPlay", ump_for_levelplay().consent && ump_for_levelplay().do_not_sell == "false");
        _f = ump_for_facebook();
        check("[read] all allowed: Facebook", _f.auto_log_events && _f.advertiser_id && array_length(_f.data_processing_options) == 0);
        _f = ump_for_adjust();
        check("[read] all allowed: Adjust", _f.eea && _f.ad_personalization && _f.ad_user_data && _f.share_with_partners);
        _f = ump_for_appsflyer();
        equal("[read] all allowed: AppsFlyer", $"{_f.subject_to_gdpr} {_f.data_usage} {_f.ads_personalization} {_f.ad_storage}", "1 1 1 1");
        check("[read] all allowed: GameAnalytics", ump_for_gameanalytics().event_submission && ump_for_gameanalytics().advertising_id);
        _f = ump_for_operaads();
        check("[read] all allowed: Opera", _f.gdpr_applies && _f.tc_string == ump_get_tc_string() && _f.tc_string != "" && _f.us_privacy == "");
        check("[read] all allowed: AppLovin and Tenjin", ump_for_applovin().has_user_consent && !ump_for_applovin().do_not_sell && ump_for_tenjin().opt_in);

        use(__ump_pretend_tcf_values([1]));
        equal("[read] only storage: level", ump_get_ad_choice().level_name, "NonPersonalised");
        _f = ump_for_firebase();
        check("[read] only storage: Firebase", _f.ad_storage && _f.ad_user_data && !_f.ad_personalization);
        check("[read] only storage: others", !ump_for_levelplay().consent && !ump_for_facebook().advertiser_id && !ump_for_facebook().auto_log_events && ump_for_gameanalytics().event_submission && !ump_for_gameanalytics().advertising_id);
        use(__ump_pretend_tcf_values([2, 3, 4, 7, 9, 10]));
        equal("[read] everything but storage: limited", ump_get_ad_choice().level_name, "Limited");
        check("[read] everything but storage: Firebase", !ump_for_firebase().ad_storage && !ump_for_firebase().ad_user_data);
        use(__ump_pretend_tcf_values([]));
        equal("[read] all refused: Google and others", ump_get_ad_choice().level_name + ump_get_ad_choice(UMP_VENDOR_OPERA).level_name + ump_get_ad_choice(0, 89).level_name, "LimitedNoneNone");
        check("[read] all refused: every provider gets no", ump_for_levelplay().ready && !ump_for_levelplay().consent && !ump_for_facebook().auto_log_events && !ump_for_firebase().ad_storage && !ump_for_adjust().ad_user_data
            && ump_for_appsflyer().ad_storage == UmpAnswer.No && !ump_for_gameanalytics().event_submission && !ump_for_applovin().has_user_consent && !ump_for_tenjin().opt_in && !ump_for_adjust().share_with_partners);

        // the same answers from the TC string alone, and the game's own limits
        var _t = __ump_pretend_tcf_values(_all);
        use({ IABTCF_gdprApplies: 1, IABTCF_TCString: _t.IABTCF_TCString });
        equal("[read] only the TC string is saved", ump_get_ad_choice().level_name, "Personalised");
        use({ IABTCF_gdprApplies: "1", IABTCF_TCString: "garbage" });
        equal("[read] the saved TC string is broken", ump_get_ad_choice().level_name, "Unknown");
        _t.IABTCF_PublisherRestrictions3 = string_repeat("_", 754) + "0";
        use(_t);
        equal("[read] the game forbids purpose 3 to Google", $"{ump_get_publisher_restriction(3, 755)} {ump_get_publisher_restriction(3, 754)} {ump_get_publisher_restriction(4, 755)} {ump_vendor_may_use_purpose(755, 3)} {ump_get_ad_choice().level_name}", "0 -1 -1 0 NonPersonalised");
        use({ IABTCF_gdprApplies: 0 });
        check("[read] outside Europe", ump_get_ad_choice().level == UmpAdLevel.Personalised && ump_for_levelplay().consent && ump_for_gameanalytics().event_submission && ump_for_appsflyer().subject_to_gdpr == UmpAnswer.No && !ump_for_adjust().eea);
        use({ IABGPP_HDR_GppString: "DBABL~BVQVAAAAAg", IABGPP_GppSID: "7" });
        check("[read] US opt-out", ump_get_ad_choice().level == UmpAdLevel.NonPersonalised && ump_for_levelplay().do_not_sell == "true" && ump_for_facebook().data_processing_options[0] == "LDU" && !ump_for_facebook().advertiser_id
            && ump_for_applovin().do_not_sell && ump_for_admob().restricted_data && ump_for_operaads().us_privacy == "1YYN" && !ump_for_firebase().ad_personalization && !ump_for_adjust().ad_user_data);
        use({ IABGPP_HDR_GppString: "DBABL~BVQqAAAAAg", IABGPP_GppSID: "7" });
        check("[read] US without opt-out", ump_get_ad_choice().level == UmpAdLevel.Personalised && ump_for_levelplay().do_not_sell == "false" && ump_for_levelplay().consent && ump_for_operaads().us_privacy == "1YNN");
        use({ IABUSPrivacy_String: "1YYN" });
        equal("[read] the old US string alone", ump_get_ad_choice().level_name, "NonPersonalised");
        use({ IABTCF_gdprApplies: "yes", IABTCF_TCString: 12, IABTCF_AddtlConsent: true, IABGPP_HDR_GppString: {} });
        equal("[read] saved values of wrong types", $"{ump_gdpr_applies()} {ump_get_tc_string()}{ump_has_google_provider_consent(89)} {ump_us_opted_out()}", "-1 -1 -1");
        __ump_state().under_age = true;
        use(__ump_pretend_tcf_values(_all));
        check("[read] under the age of consent", ump_get_ad_choice().level == UmpAdLevel.Limited && !ump_for_firebase().ad_storage && !ump_for_gameanalytics().event_submission && !ump_for_facebook().advertiser_id);
        __ump_state().under_age = false;
        equal("[read] wrong numbers", $"{ump_has_purpose_consent(0)} {ump_has_purpose_consent("x")} {ump_has_vendor_consent(undefined)} {ump_get_publisher_restriction(undefined, 1)} {ump_vendor_may_use_purpose(undefined, 1)}", "-1 -1 -1 -1 -1");
        equal("[read] one value and its default", $"{ump_get_iab_value("IABTCF_gdprApplies")} {ump_get_iab_value("nothing", "d")}", "1 d");
        use(undefined);
        check("[read] every number has a name", ump_error_name(UmpError.NotSupported) == "NotSupported" && ump_error_name(77) == "Error 77" && ump_consent_status_name(3) == "Obtained" && ump_privacy_options_name(2) == "Required"
            && ump_answer_name(-1) == "Unknown" && ump_ad_level_name(1) == "Limited" && ump_get_version() == UMP_VERSION);
    };

    // ------------------------------------------------------------------------------------------- the same everywhere

    static wrong_options = function()
    {
        var _threw = false;
        try { ump_request_update("no function"); } catch (_e) { _threw = true; }
        check("a callback that is no function throws", _threw);
        var _bad = [5, { app_idd: "x" }, { under_age: "yes" }, { debug_geography: 2 }, { test_devices: 5 }, { test_devices: ["a", 5] }, { app_id: 3 }, { consent_sync_id: "short" },
            { consent_sync_id: string_repeat("a", 151) }, { consent_sync_id: "has a space, so it is wrong" }, { force_testing: {} }];
        for (var _i = 0; _i < array_length(_bad); _i++)
        {
            add($"wrong options {_i + 1}", 5, method({ o: _bad[_i] }, function(_cb) { ump_request_update(_cb, o); }),
                method(self, function(_r, _n) { check(_n + ": InvalidArgument", _r.code == UmpError.InvalidArgument && !_r.success && _r.message != "", _r.message); }));
        }
    };

    // --------------------------------------------------------------------------------------------- no SDK, [pretend]

    static unsupported = function()
    {
        var _after = method(self, function(_r, _n) { check($"{_n}: NotSupported", _r.code == UmpError.NotSupported && !_r.success && _r.code_name == "NotSupported" && _r.message != "", _r.message); });
        add("no SDK here: update", 5, function(_cb) { ump_request_update(_cb); }, _after);
        add("no SDK here: form if required", 5, function(_cb) { ump_load_and_show_form_if_required(_cb); }, _after);
        add("no SDK here: load", 5, function(_cb) { ump_load_form(_cb); }, _after);
        add("no SDK here: show", 5, function(_cb) { ump_show_form(_cb); }, _after);
        add("no SDK here: privacy options", 5, function(_cb) { ump_show_privacy_options_form(_cb); }, _after);
        add("no SDK here: all in one", 5, function(_cb) { ump_gather_consent(_cb); }, method(self, function(_r, _n)
        {
            check(_n, _r.code == UmpError.NotSupported && _r.can_request_ads == false && _r.step == "update");
            ump_reset();
            ump_request_update(undefined); // no callback: nothing happens
            check("no SDK here: values", !ump_is_supported() && !ump_can_request_ads() && ump_get_consent_status() == 0 && ump_get_privacy_options_status() == 0 && !ump_is_privacy_options_required()
                && !ump_is_form_available() && ump_get_sdk_version() == "" && ump_get_test_device_id() == "" && struct_names_count(ump_get_iab_values()) == 0);
            equal("no SDK here: no ads decision", ump_get_ad_choice().level_name, "Unknown");
        }));
    };
    /// Answers the pretend form shortly after it opens
    static press = function(_answer, _purposes = [])
    {
        var _t = self;
        call_later(12, time_source_units_frames, method({ t: _t, a: _answer, p: _purposes }, function()
        {
            t.check("[pretend] the form is open", ump_pretend_is_form_open());
            t.check("[pretend] the form takes only its own answers", !ump_pretend_answer((a >= UmpPretendAnswer.UsOptOut) ? UmpPretendAnswer.Accept : UmpPretendAnswer.UsOptOut));
            t.check("[pretend] the form took the answer", ump_pretend_answer(a, p));
            t.check("[pretend] the form takes one answer", !ump_pretend_answer(a, p));
        }));
    };
    static pretend = function()
    {
        add("[pretend] show a form before anything", 5, method(self, function(_cb)
        {
            check("[pretend] starts", ump_pretend_start() && ump_is_supported() && ump_get_sdk_version() == "pretend" && !ump_can_request_ads());
            ump_reset();
            ump_load_and_show_form_if_required(_cb);
        }), method(self, function(_r, _n) { equal(_n, _r.code_name, "InvalidOperation"); }));
        add("[pretend] Europe: update", 5, method(self, function(_cb)
        {
            ump_request_update(_cb);
            calls[$ "busy"] = 0;
            ump_request_update(method(self, function(_r) { called("busy"); check("[pretend] a second request at the same time", _r.code == UmpError.Busy, _r.message); }));
        }), method(self, function(_r, _n)
        {
            check(_n, _r.success && ump_get_consent_status() == UmpConsentStatus.Required && ump_is_form_available() && ump_is_privacy_options_required() && !ump_can_request_ads() && ump_gdpr_applies() == UmpAnswer.Yes);
            equal("[pretend] Europe: no answer yet", ump_get_ad_choice().level_name, "Unknown");
        }));
        add("[pretend] Europe: the form, accept", 5, method(self, function(_cb) { press(UmpPretendAnswer.Accept); ump_load_and_show_form_if_required(_cb); }), method(self, function(_r, _n)
        {
            check(_n, _r.success && ump_get_consent_status() == UmpConsentStatus.Obtained && ump_can_request_ads() && !ump_pretend_is_form_open() && ump_get_ad_choice().level == UmpAdLevel.Personalised);
        }));
        add("[pretend] Europe: no second form", 5, function(_cb) { ump_load_and_show_form_if_required(_cb); }, method(self, function(_r, _n) { check(_n, _r.success && !ump_pretend_is_form_open()); }));
        add("[pretend] privacy options: refuse", 5, method(self, function(_cb) { press(UmpPretendAnswer.Refuse); ump_show_privacy_options_form(_cb); }), method(self, function(_r, _n)
        {
            check(_n, _r.success && ump_can_request_ads() && ump_get_ad_choice().level == UmpAdLevel.Limited && !ump_for_firebase().ad_storage, ump_get_ad_choice().reason);
        }));
        add("[pretend] the answer is kept for the next start", 5, function(_cb) { ump_pretend_stop(); ump_pretend_start(); ump_gather_consent(_cb); }, method(self, function(_r, _n)
        {
            check(_n, _r.success && _r.step == "form" && _r.can_request_ads && ump_get_ad_choice().level == UmpAdLevel.Limited);
        }));
        add("[pretend] show without load", 5, function(_cb) { ump_show_form(_cb); }, method(self, function(_r, _n) { equal(_n, _r.code_name, "FormUnavailable"); }));
        add("[pretend] load", 5, function(_cb) { ump_load_form(_cb); }, method(self, function(_r, _n) { check(_n, _r.success && !ump_pretend_is_form_open()); }));
        add("[pretend] show: some purposes", 5, method(self, function(_cb) { press(UmpPretendAnswer.Purposes, [1, 7]); ump_show_form(_cb); }), method(self, function(_r, _n)
        {
            check(_n, _r.success && ump_has_purpose_consent(7) == UmpAnswer.Yes && ump_has_purpose_consent(3) == UmpAnswer.No && ump_get_ad_choice().level == UmpAdLevel.NonPersonalised);
        }));
        add("[pretend] show again needs a new load", 5, function(_cb) { ump_show_form(_cb); }, method(self, function(_r, _n) { equal(_n, _r.code_name, "FormUnavailable"); }));
        add("[pretend] US state", 5, function(_cb) { ump_reset(); ump_gather_consent(_cb, { debug_geography: UmpGeography.RegulatedUsState }); }, method(self, function(_r, _n)
        {
            check(_n, _r.success && _r.can_request_ads && ump_get_consent_status() == UmpConsentStatus.NotRequired && ump_is_privacy_options_required() && ump_us_opted_out() == UmpAnswer.Unknown);
        }));
        add("[pretend] US state: opt out", 5, method(self, function(_cb) { press(UmpPretendAnswer.UsOptOut); ump_show_privacy_options_form(_cb); }), method(self, function(_r, _n)
        {
            check(_n, _r.success && ump_us_opted_out() == UmpAnswer.Yes && ump_for_levelplay().do_not_sell == "true" && ump_get_ad_choice().level == UmpAdLevel.NonPersonalised);
        }));
        add("[pretend] elsewhere", 5, function(_cb) { ump_reset(); ump_gather_consent(_cb, { debug_geography: UmpGeography.Other }); }, method(self, function(_r, _n)
        {
            check(_n, _r.success && _r.can_request_ads && !ump_is_form_available() && !ump_is_privacy_options_required() && ump_get_ad_choice().level == UmpAdLevel.Personalised);
        }));
        add("[pretend] elsewhere: privacy options", 5, function(_cb) { ump_show_privacy_options_form(_cb); }, method(self, function(_r, _n) { equal(_n, _r.code_name, "FormUnavailable"); }));
        add("[pretend] under the age of consent", 5, function(_cb) { ump_reset(); ump_gather_consent(_cb, { under_age: true }); }, method(self, function(_r, _n)
        {
            check(_n, _r.success && ump_get_ad_choice().level == UmpAdLevel.Limited && !ump_for_firebase().ad_storage);
        }));
        add("[pretend] no network", 5, function(_cb) { ump_pretend_stop(); ump_pretend_start({ fail_update: UmpError.Network }); ump_reset(); ump_gather_consent(_cb); }, method(self, function(_r, _n)
        {
            check(_n, !_r.success && _r.code == UmpError.Network && _r.step == "update" && !_r.can_request_ads && ump_get_ad_choice().level == UmpAdLevel.Unknown);
        }));
        add("[pretend] the form fails", 5, function(_cb) { ump_pretend_stop(); ump_pretend_start({ fail_form: UmpError.Timeout }); ump_gather_consent(_cb); }, method(self, function(_r, _n)
        {
            check(_n, !_r.success && _r.code == UmpError.Timeout && _r.step == "form" && !_r.can_request_ads);
        }));
        add("[pretend] stopped while the form is open", 5, function(_cb)
        {
            ump_pretend_stop();
            ump_pretend_start();
            ump_gather_consent(_cb);
            call_later(20, time_source_units_frames, function() { ump_pretend_stop(); });
        }, method(self, function(_r, _n)
        {
            check(_n, !_r.success && _r.code == UmpError.Internal && !ump_is_supported());
            ump_pretend_start();
            ump_reset();
            ump_pretend_stop();
            check("[pretend] off again", !ump_is_supported() && !ump_can_request_ads() && !ump_pretend_is_form_open());
        }));
    };

    // ------------------------------------------------------------------------------------------------------ [google]

    static known = function(_r)
    {
        return is_struct(_r) && is_bool(_r.success) && is_string(_r.message) && string_pos("Error ", _r.code_name) == 0 && (_r.success || _r.message != "");
    };
    static google_info = function(_name, _r)
    {
        note($"{_name}: {_r.code_name} (SDK number {_r.sdk_code}) {_r.message} | status {ump_consent_status_name(ump_get_consent_status())}, form {ump_is_form_available()}, "
            + $"privacy options {ump_privacy_options_name(ump_get_privacy_options_status())}, can request ads {ump_can_request_ads()}");
    };
    static google = function()
    {
        check("[google] the SDK is there", ump_is_supported() && string_length(ump_get_sdk_version()) >= 5, ump_get_sdk_version());
        check("[google] the pretend mode is refused here", !ump_pretend_start() && !ump_pretend_is_form_open());
        if (os_type == os_android) equal("[google] the id of this device", string_length(ump_get_test_device_id()), 32);
        ump_reset();
        equal("[google] before the first request", $"{ump_get_consent_status()} {real(ump_can_request_ads())} {ump_get_privacy_options_status()}", "0 0 0");

        var _any = method(self, function(_r, _n) { check(_n + ": a known answer", known(_r), _r.code_name); google_info(_n, _r); });
        var _fails = method(self, function(_r, _n) { check(_n + ": fails with a reason", known(_r) && !_r.success, _r.message); google_info(_n, _r); });
        add("[google] show a form before anything", 40, function(_cb) { ump_show_form(_cb); }, _fails);
        add("[google] form if required before anything", 40, function(_cb) { ump_load_and_show_form_if_required(_cb); }, _any);
        add("[google] load before anything", 40, function(_cb) { ump_load_form(_cb); }, _fails);
        add("[google] privacy options before anything", 40, function(_cb) { ump_show_privacy_options_form(_cb); }, _fails);
        if (os_type == os_android) add("[google] a wrong app id", 90, function(_cb) { ump_request_update(_cb, { app_id: "ca-app-pub-0000000000000000~0000000000" }); }, _fails);
        add("[google] sample app, elsewhere", 90, function(_cb) { ump_request_update(_cb, __ump_test_options(UmpGeography.Other)); }, _any);
        add("[google] sample app, Europe", 90, method(self, function(_cb)
        {
            ump_reset();
            ump_request_update(_cb, __ump_test_options(UmpGeography.Eea));
            calls[$ "busy"] = 0;
            ump_request_update(method(self, function(_r) { called("busy"); check("[google] a second request at the same time", _r.code == UmpError.Busy); }));
        }), _any);
        add("[google] Europe: load", 60, function(_cb) { ump_load_form(_cb); }, method(self, function(_r, _n)
        {
            check(_n + ": the same as ump_is_form_available said", known(_r) && _r.success == ump_is_form_available(), _r.code_name);
            google_info(_n, _r);
            if (_r.success) google_form();
            google_end();
        }));
    };
    /// Google gave the sample app a form: a person, or a script that reads "UMP FORM OPEN" in the log, answers it
    static google_form = function()
    {
        var _any_result = method(self, function(_r, _n) { check(_n + ": a known answer", known(_r), _r.message); google_info(_n, _r); });
        add("[google] Europe: form if required", 150, function(_cb) { show_debug_message("UMP FORM OPEN 1"); ump_load_and_show_form_if_required(_cb); }, method(self, function(_r, _n)
        {
            check(_n, _r.success && ump_get_consent_status() == UmpConsentStatus.Obtained && ump_can_request_ads(), _r.message);
            google_info(_n, _r);
            note("saved values: " + json_stringify(ump_get_iab_values()));
            note("ad choice: " + json_stringify(ump_get_ad_choice()));
            check("[google] Europe: the saved answer is read", ump_gdpr_applies() == UmpAnswer.Yes && ump_tcf_decode(ump_get_tc_string()).valid && ump_get_ad_choice().level != UmpAdLevel.Unknown, ump_get_ad_choice().level_name);
        }));
        add("[google] Europe: no second form", 60, function(_cb) { ump_load_and_show_form_if_required(_cb); }, method(self, function(_r, _n) { check(_n, _r.success, _r.message); google_info(_n, _r); }));
        add("[google] Europe: privacy options", 150, function(_cb) { show_debug_message("UMP FORM OPEN 2"); ump_show_privacy_options_form(_cb); }, method(self, function(_r, _n)
        {
            check(_n + ": a known answer", known(_r) && _r.success == ump_is_privacy_options_required(), _r.message);
            google_info(_n, _r);
            note("saved purposes: " + string(ump_get_iab_value("IABTCF_PurposeConsents")));
            note("ad choice: " + json_stringify(ump_get_ad_choice()));
        }));
        if (os_type == os_android)
        {
            // Google's Android SDK keeps the form that it loaded before, until it was shown once: here still the European one
            add("[google] US state: update for the old form", 90, function(_cb) { ump_reset(); ump_request_update(_cb, __ump_test_options(UmpGeography.RegulatedUsState)); }, _any_result);
            add("[google] US state: the form loaded before", 150, method(self, function(_cb) { show_debug_message("UMP FORM OPEN 3"); options_when_loaded(_cb, 12); }), _any_result);
        }
        add("[google] US state: update", 90, function(_cb) { ump_reset(); ump_request_update(_cb, __ump_test_options(UmpGeography.RegulatedUsState)); }, method(self, function(_r, _n)
        {
            check(_n, _r.success, _r.message);
            google_info(_n, _r);
        }));
        add("[google] US state: privacy options", 150, method(self, function(_cb)
        {
            var _t = self;
            // the SDK loads this form in the background
            call_later(8, time_source_units_seconds, method({ t: _t, cb: _cb }, function() { show_debug_message("UMP FORM OPEN " + ((os_type == os_android) ? "4" : "3")); t.options_when_loaded(cb, 12); }));
        }), method(self, function(_r, _n)
        {
            check(_n + ": a known answer", known(_r) && _r.success == ump_is_privacy_options_required(), _r.message);
            google_info(_n, _r);
            note("saved values: " + json_stringify(ump_get_iab_values()));
            note("ad choice: " + json_stringify(ump_get_ad_choice()));
            if (_r.success && ump_get_gpp_string() != "") check("[google] US state: the saved GPP string is read", ump_gpp_decode(ump_get_gpp_string()).valid && ump_us_opted_out() != UmpAnswer.Unknown, ump_answer_name(ump_us_opted_out()));
        }));
    };
    /// Just after an update the SDK may still load this form ("is being loaded. Please try again later"): asks again
    static options_when_loaded = function(_cb, _left)
    {
        var _t = self;
        ump_show_privacy_options_form(method({ t: _t, cb: _cb, left: _left }, function(_r)
        {
            if (_r.code != UmpError.FormUnavailable || left <= 0) { cb(_r); return; }
            t.note("the privacy options form is not loaded yet: " + _r.message);
            call_later(2, time_source_units_seconds, method(self, function() { t.options_when_loaded(cb, left - 1); }));
        }));
    };
    static google_end = function()
    {
        add("[google] Europe, under the age of consent", 90, function(_cb)
        {
            ump_reset();
            var _o = __ump_test_options(UmpGeography.Eea);
            _o.under_age = true;
            ump_request_update(_cb, _o);
        }, method(self, function(_r, _n)
        {
            check(_n + ": a known answer", known(_r), _r.message);
            google_info(_n, _r);
            check(_n + ": never personalised", ump_get_ad_choice().level != UmpAdLevel.Personalised, ump_get_ad_choice().level_name + ": " + ump_get_ad_choice().reason);
        }));
        add("[google] all in one", 90, function(_cb) { ump_reset(); ump_gather_consent(_cb, __ump_test_options(UmpGeography.Other)); }, method(self, function(_r, _n)
        {
            check(_n + ": a known answer", known(_r) && is_bool(_r.can_request_ads) && (_r.step == "update" || _r.step == "form"), _r.code_name);
            google_info(_n, _r);
            ump_reset();
            check("[google] reset", ump_get_consent_status() == UmpConsentStatus.Unknown && !ump_can_request_ads());
        }));
    };

    // ----------------------------------------------------------------------------------------------------- running

    /// One frame. Returns true when everything is done.
    static step = function()
    {
        if (done) return true;
        if (index >= 0 && index < array_length(steps))
        {
            var _s = steps[index];
            if (waiting)
            {
                // many steps wait for some frames, and a browser without a graphics card draws only a few in a second
                frames++;
                if (current_time - started < _s.seconds * 1000 || frames < 90) return false;
                check(_s.name + ": an answer in time", false, $"none in {_s.seconds} seconds");
                waiting = false;
            }
            else if (!is_undefined(last))
            {
                var _r = last;
                last = undefined;
                _s.after(_r, _s.name);
            }
        }
        if (index + 1 < array_length(steps))
        {
            index++;
            var _next = steps[index];
            started = current_time;
            frames = 0;
            waiting = true;
            last = undefined;
            var _cb = callback(_next.name);
            in_request = true;
            _next.run(_cb);
            in_request = false;
            return false;
        }
        index = array_length(steps);
        if (ending < 0) ending = current_time;
        if (current_time - ending < 1000) return false; // a callback that comes twice would come now
        var _names = struct_get_names(calls);
        var _wrong = "";
        for (var _i = 0; _i < array_length(_names); _i++) if (calls[$ _names[_i]] != 1) _wrong += $" {_names[_i]}={calls[$ _names[_i]]}";
        check($"all {array_length(_names)} callbacks came exactly once", _wrong == "", _wrong);
        done = true;
        return true;
    };
    static failed = function()
    {
        var _n = 0;
        for (var _i = 0; _i < array_length(list); _i++) if (!list[_i].pass) _n++;
        return _n;
    };

    decoders_tcf();
    decoders_gpp();
    decoders_small();
    decoders_broken();
    saved();
    wrong_options();
    if (__ump_native()) google();
    else
    {
        unsupported();
        pretend();
    }
}
