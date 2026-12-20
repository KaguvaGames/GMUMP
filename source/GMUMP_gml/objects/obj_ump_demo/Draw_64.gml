var _ww = max(1, (os_browser != browser_not_a_browser) ? browser_width : window_get_width());
var _wh = max(1, (os_browser != browser_not_a_browser) ? browser_height : window_get_height());
if (os_browser != browser_not_a_browser && (window_get_width() != _ww || window_get_height() != _wh)) window_set_size(_ww, _wh);
if (__ump_native()) // the window's size is not the screen's there; the demo is always sideways
{
    _ww = max(display_get_width(), display_get_height());
    _wh = min(display_get_width(), display_get_height());
}
var _w = clamp(DEMO_H * _ww / _wh, 1180, 1700);
if (__ump_native()) display_set_gui_maximise(_wh / DEMO_H, _wh / DEMO_H, 0, 0); // the whole screen
else display_set_gui_size(_w, DEMO_H);
draw_clear(DEMO_BACK);
var _edge = __ump_native() ? 62 : 20; // phones: keep clear of the camera and the round corners
var _on = !busy && !ump_pretend_is_form_open();

// ------------------------------------------------------------------------------------------------------- left: the flow
var _x = _edge;
var _lw = 430;
demo_text(_x, 14, "GMUMP: the player's consent", 32, DEMO_TEXT, fa_left, _lw);
demo_text(_x, 52, is_undefined(__ump_state().pretend) ? $"Google's SDK {ump_get_sdk_version()}" : "PRETEND MODE: not real consent", 20, is_undefined(__ump_state().pretend) ? DEMO_SOFT : DEMO_BAD, fa_left, _lw);

demo_text(_x, 84, "Test place", 20, DEMO_SOFT);
for (var _i = 0; _i < 4; _i++)
{
    var _bw = (_lw - 24) / 4;
    if (demo_button(_x + _i * (_bw + 8), 108, _bw, 44, places[_i][0], _on, place == _i)) place = _i;
}
if (demo_button(_x, 164, _lw, 62, "Start", _on))
{
    busy = true;
    message = "Asking Google...";
    message_good = true;
    ump_gather_consent(function(_r) { answer("Start", _r); }, demo_options());
}
var _required = ump_is_privacy_options_required();
if (demo_button(_x, 236, _lw, 52, _required ? "Settings: privacy options" : "Privacy options: not needed here", _on && _required))
{
    busy = true;
    ump_show_privacy_options_form(function(_r) { answer("Privacy options", _r); });
}
if (demo_button(_x, 298, (_lw - 10) / 2, 46, "Forget (tests)", _on, false)) { ump_reset(); message = "Forgotten, as after a new install."; message_good = true; }
if (demo_button(_x + (_lw + 10) / 2, 298, (_lw - 10) / 2, 46, show_strings ? "Hide the strings" : "Saved strings", _on, false)) show_strings = !show_strings;

demo_card(_x, 358, _lw, 342);
var _c = ump_get_ad_choice();
var _rows = [
    ["Form needed", ump_consent_status_name(ump_get_consent_status()), DEMO_TEXT],
    ["May ask for ads", demo_yes_no(ump_can_request_ads()), ump_can_request_ads() ? DEMO_GOOD : DEMO_BAD],
    ["Settings button needed", ump_privacy_options_name(ump_get_privacy_options_status()), DEMO_TEXT],
    ["European rules (GDPR)", ump_answer_name(_c.gdpr_applies), DEMO_TEXT],
    ["Opted out in a US state", ump_answer_name(_c.us_opted_out), DEMO_TEXT]];
for (var _i = 0; _i < 5; _i++)
{
    demo_text(_x + 16, 370 + _i * 36, _rows[_i][0], 22, DEMO_SOFT);
    demo_text(_x + _lw - 16, 370 + _i * 36, _rows[_i][1], 22, _rows[_i][2], fa_right);
}
demo_text(_x + 16, 560, "Last answer", 20, DEMO_SOFT);
draw_set_colour(message_good ? DEMO_TEXT : DEMO_BAD);
var _ms = 20 / string_height("A");
draw_text_ext_transformed(_x + 16, 586, string_copy(message, 1, 260), string_height("A") + 2, (_lw - 32) / _ms, _ms, _ms, 0);
draw_set_colour(c_white);

// -------------------------------------------------------------------------------------------- right: what it all means
var _rx = _x + _lw + 20;
var _rw = _w - _edge - _rx;
var _colour = (_c.level == UmpAdLevel.Personalised) ? DEMO_GOOD : ((_c.level <= UmpAdLevel.None) ? DEMO_BAD : DEMO_BLUE);
demo_card(_rx, 14, _rw, 74, _colour);
demo_text(_rx + 18, 20, demo_level_text(_c.level), 32, c_white, fa_left, _rw - 36);
demo_text(_rx + 18, 58, "Google: " + _c.reason, 20, c_white, fa_left, _rw - 36);

demo_card(_rx, 98, _rw, 244);
if (show_strings)
{
    var _names = struct_get_names(ump_get_iab_values());
    array_sort(_names, true);
    if (array_length(_names) == 0) demo_text(_rx + 16, 108, "Nothing is saved.", 22, DEMO_SOFT);
    for (var _i = 0; _i < min(10, array_length(_names)); _i++)
    {
        demo_text(_rx + 16, 108 + _i * 23, _names[_i], 18, DEMO_SOFT, fa_left, 300);
        demo_text(_rx + 330, 108 + _i * 23, string_copy(string(ump_get_iab_value(_names[_i])), 1, 48), 18, DEMO_TEXT, fa_left, _rw - 346);
    }
}
else
{
    demo_text(_rx + 16, 106, "The player allows (European form)", 20, DEMO_SOFT);
    var _t = demo_purposes();
    for (var _i = 1; _i <= 11; _i++)
    {
        var _px = _rx + 16 + ((_i - 1) div 6) * (_rw / 2);
        var _py = 136 + ((_i - 1) mod 6) * 33;
        var _a = ump_has_purpose_consent(_i);
        demo_text(_px, _py, (_a == UmpAnswer.Unknown) ? "-" : string_lower(ump_answer_name(_a)), 22, demo_answer_colour(_a));
        demo_text(_px + 46, _py, _t[_i], 22, DEMO_TEXT, fa_left, _rw / 2 - 76);
    }
}

demo_card(_rx, 352, _rw, 348);
demo_text(_rx + 16, 360, "What each provider's extension gets", 20, DEMO_SOFT);
var _p = demo_providers();
for (var _i = 0; _i < array_length(_p); _i++)
{
    var _py = 390 + _i * 33;
    demo_text(_rx + 16, _py, _p[_i][0], 22, DEMO_TEXT);
    demo_text(_rx + 190, _py, _p[_i][2] ? _p[_i][1] : "wait: no answer yet", 22, _p[_i][2] ? DEMO_TEXT : DEMO_GREY, fa_left, _rw - 206);
}
if (!is_undefined(tests)) demo_text(_w / 2, 696, "self-test running", 18, DEMO_SOFT, fa_center);
ump_pretend_draw();
