if (keyboard_check_pressed(vk_escape) && os_browser == browser_not_a_browser && os_type != os_ios) game_end();
if (is_undefined(tests)) exit;

// the self-test: log every check as it comes, then take pictures of the demo in its states
if (shot == 0)
{
    var _done = tests.step();
    for (; logged < array_length(tests.list); logged++)
    {
        var _c = tests.list[logged];
        log_line((_c.pass ? "PASS " : "FAIL ") + _c.name + ((_c.detail != "") ? $"  ({_c.detail})" : ""));
    }
    for (; info_logged < array_length(tests.info); info_logged++) log_line("INFO " + tests.info[info_logged]);
    if (_done) { shot = 1; shot_timer = 0; }
    exit;
}
if (shot < 10 && __ump_native()) shot = 10; // phones: the pictures are taken from outside
shot_timer++;
var _save = function(_name) { if (os_browser == browser_not_a_browser) screen_save($"gmump_autotest_{_name}.png"); else show_debug_message($"GMUMP SHOT {_name}"); };
switch (shot)
{
    case 1: // the form
        if (shot_timer == 1) { ump_pretend_start(); ump_reset(); busy = true; ump_gather_consent(function(_r) { answer("Start", _r); }); }
        if (shot_timer == 30) _save("1_form");
        if (shot_timer == 60) { __ump_state().pretend.form.manage = true; }
        if (shot_timer == 75) _save("2_manage");
        if (shot_timer == 90) { ump_pretend_answer(UmpPretendAnswer.Accept); shot = 2; shot_timer = 0; }
        break;
    case 2:
        if (shot_timer == 20) _save("3_accepted");
        if (shot_timer == 50) { ump_show_privacy_options_form(function(_r) { answer("Privacy options", _r); }); }
        if (shot_timer == 60) ump_pretend_answer(UmpPretendAnswer.Refuse);
        if (shot_timer == 80) _save("4_refused");
        if (shot_timer == 100) { place = 2; ump_reset(); ump_gather_consent(function(_r) { answer("Start", _r); ump_show_privacy_options_form(function(_r) { answer("Privacy options", _r); }); }, demo_options()); }
        if (shot_timer == 130) _save("5_us_form");
        if (shot_timer == 150) ump_pretend_answer(UmpPretendAnswer.UsOptOut);
        if (shot_timer == 170) _save("6_us_opted_out");
        if (shot_timer == 190) { ump_reset(); ump_pretend_stop(); shot = 10; }
        break;
    case 10:
        var _failed = tests.failed();
        var _total = array_length(tests.list);
        log_line($"checks: {_total - _failed} passed, {_failed} failed, {_total} total");
        log_line((_failed == 0) ? "done RESULT=PASS" : "done RESULT=FAIL");
        message = $"Self-test: {_total - _failed} passed, {_failed} failed";
        message_good = _failed == 0;
        shot = 11;
        shot_timer = 0;
        break;
    case 11:
        if (shot_timer == 10 && !__ump_native() && os_browser == browser_not_a_browser) game_end();
        if (shot_timer > 10) { tests = undefined; autotest = false; if (!__ump_native()) ump_pretend_start(); }
        break;
}
