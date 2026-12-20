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
};
/// Google's sample app when the project has no app id of its own: a real game needs its own id
demo_options = function()
{
    var _o = { debug_geography: places[place][1] };
    if (_o.debug_geography != UmpGeography.Disabled) _o.force_testing = true;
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
