/// The demo of GMUMP, and its self-test (-autotest, GMUMP_AUTOTEST=1, or ?autotest=1 in the browser)
places = [["Real place", UmpGeography.Disabled], ["Europe", UmpGeography.Eea], ["US state", UmpGeography.RegulatedUsState], ["Elsewhere", UmpGeography.Other]];
place = __ump_native() ? 0 : 1; // the pretend form has no real place
message = "Press Start: ask Google, and show the form if this player needs it.";
message_good = true;
busy = false;
show_strings = false;

/// Every request ends here
answer = function(_what, _r)
{
    busy = false;
    message_good = _r.success;
    message = _what + ": " + (_r.success ? "done" : $"{_r.code_name}. {_r.message}");
    if (DEMO_HAND) hand_log(_what, _r);
};
/// Google's sample app when the project has no app id of its own: a real game needs its own id
demo_options = function()
{
    var _o = { debug_geography: places[place][1] };
    if (_o.debug_geography != UmpGeography.Disabled) _o.force_testing = true;
    if (DEMO_HAND && os_type == os_ios) // a real iPhone is a test device only by its id
    {
        _o.test_devices = [];
        if (ump_get_test_device_id() != "") array_push(_o.test_devices, ump_get_test_device_id());
        if (environment_get_variable("GMUMP_TEST_DEVICE") != "") array_push(_o.test_devices, environment_get_variable("GMUMP_TEST_DEVICE"));
    }
    if (os_type == os_android && extension_get_option_value("GMUMP", "AndroidAppId") == "") _o.app_id = ump_sample_app_id();
    return _o;
};

autotest = DEMO_AUTOTEST || environment_get_variable("GMUMP_AUTOTEST") != "";
for (var _i = 0; _i <= parameter_count(); _i++) if (string_pos("autotest", string(parameter_string(_i))) > 0) autotest = true;
tests = undefined;
log_name = "gmump_autotest_log.txt";
shot = 0;
shot_timer = 0;
log_line = function(_line)
{
    show_debug_message("[GMUMP autotest] " + _line);
    var _f = file_text_open_append(log_name);
    file_text_write_string(_f, _line);
    file_text_writeln(_f);
    file_text_close(_f);
};
window_set_caption("GMUMP demo");
if (autotest)
{
    if (file_exists(log_name)) file_delete(log_name);
    log_line($"start GMUMP {ump_get_version()}, os {os_type}, browser {os_browser}, SDK '{ump_get_sdk_version()}'");
    // an error ends the run with a FAIL instead of a window that waits for a click
    global.ump_log_line = log_line;
    exception_unhandled_handler(function(_e)
    {
        global.ump_log_line("FAIL the game stopped: " + string(_e.longMessage));
        global.ump_log_line("done RESULT=FAIL");
        return 1;
    });
    tests = new UmpTests();
    logged = 0;
    info_logged = 0;
}
else ump_pretend_start(); // does nothing on Android and iOS

/// The Hand configuration: a person answers Google's real form on a phone; each answer is written to a log
hand_answers = 0;
hand_line = function(_line)
{
    show_debug_message("[GMUMP hand] " + _line);
    var _f = file_text_open_append("gmump_hand_log.txt");
    file_text_write_string(_f, _line);
    file_text_writeln(_f);
    file_text_close(_f);
};
hand_log = function(_what, _r)
{
    hand_answers++;
    var _c = ump_get_ad_choice();
    hand_line($"answer {hand_answers}: {_what} -> {_r.success ? "done" : _r.code_name + " " + _r.message}");
    hand_line($"  form needed {ump_consent_status_name(ump_get_consent_status())}, may ask for ads {demo_yes_no(ump_can_request_ads())}, settings button {ump_privacy_options_name(ump_get_privacy_options_status())}");
    hand_line($"  level {demo_level_text(_c.level)} ({_c.reason}), GDPR {ump_answer_name(_c.gdpr_applies)}, US opted out {ump_answer_name(_c.us_opted_out)}");
    var _p = "";
    for (var _i = 1; _i <= 11; _i++) _p += string_char_at("?yn", 1 + ((ump_has_purpose_consent(_i) == UmpAnswer.Yes) ? 1 : ((ump_has_purpose_consent(_i) == UmpAnswer.No) ? 2 : 0)));
    var _tc = ump_get_iab_value("IABTCF_TCString");
    hand_line($"  purposes 1-11 {_p}, TC string {is_string(_tc) ? string_length(_tc) : 0} letters");
    hand_line($"  vendor consent: Google {ump_answer_name(ump_has_vendor_consent(UMP_VENDOR_GOOGLE))}, GameAnalytics {ump_answer_name(ump_has_vendor_consent(UMP_VENDOR_GAMEANALYTICS))}");
    var _pr = demo_providers();
    for (var _i = 0; _i < array_length(_pr); _i++) hand_line($"  {_pr[_i][0]}: {_pr[_i][2] ? _pr[_i][1] : "no answer yet"}");
    if (_what == "Privacy options" && _r.success) hand_line("done RESULT=HAND"); // the second form was answered: the run is over
};
if (DEMO_HAND && !autotest)
{
    place = 1; // Europe
    if (file_exists("gmump_hand_log.txt")) file_delete("gmump_hand_log.txt");
    hand_line($"start GMUMP {ump_get_version()}, SDK {ump_get_sdk_version()}, os {os_type}, test device id {ump_get_test_device_id() != "" ? "starts " + string_copy(ump_get_test_device_id(), 1, 4) : "none"}{environment_get_variable("GMUMP_TEST_DEVICE") != "" ? ", one more given at launch" : ""}");
    ump_reset(); // a fresh start: Google asks again
}
