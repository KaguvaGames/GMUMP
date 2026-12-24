// The demo's screen: left the flow with its buttons, right what the player allowed and what each provider gets.
// Everything is drawn in a space 720 high; the width follows the window.

#macro DEMO_AUTOTEST false // the Autotest configuration turns it on for phones, which have no environment variables
#macro Autotest:DEMO_AUTOTEST true
#macro DEMO_HAND false // the Hand configuration: a person tries the real form on a phone (Europe chosen, every answer logged)
#macro Hand:DEMO_HAND true
#macro DEMO_H 720
#macro DEMO_BACK #f3f5f9
#macro DEMO_CARD #ffffff
#macro DEMO_TEXT #1d2733
#macro DEMO_SOFT #5b6b7d
#macro DEMO_BLUE #1a5fd2
#macro DEMO_GOOD #1b8a4b
#macro DEMO_BAD #c0392b
#macro DEMO_GREY #9aa6b4

function demo_text(_x, _y, _text, _size, _colour = DEMO_TEXT, _align = fa_left, _max = 100000)
{
    draw_set_halign(_align);
    draw_set_valign(fa_top);
    var _s = _size / string_height("A");
    _s = min(_s, _max / max(1, string_width(_text)));
    draw_text_transformed_colour(_x, _y, _text, _s, _s, 0, _colour, _colour, _colour, _colour, 1);
    draw_set_halign(fa_left);
}

function demo_card(_x, _y, _w, _h, _colour = DEMO_CARD)
{
    draw_set_colour(_colour);
    draw_roundrect_ext(_x, _y, _x + _w, _y + _h, 14, 14, false);
    draw_set_colour(c_white);
}

/// A button. Returns true in the frame it is pressed. Buttons sleep while a request runs or the pretend form is open.
function demo_button(_x, _y, _w, _h, _label, _on, _strong = true)
{
    var _over = point_in_rectangle(device_mouse_x_to_gui(0), device_mouse_y_to_gui(0), _x, _y, _x + _w, _y + _h);
    var _c = _on ? (_strong ? DEMO_BLUE : #dfe7f5) : #e3e7ec;
    demo_card(_x, _y, _w, _h, _c);
    demo_text(_x + _w / 2, _y + _h / 2 - 12, _label, 24, _on ? (_strong ? c_white : DEMO_BLUE) : DEMO_GREY, fa_center, _w - 16);
    return _on && _over && mouse_check_button_pressed(mb_left);
}

function demo_answer_colour(_answer)
{
    return (_answer == UmpAnswer.Yes) ? DEMO_GOOD : ((_answer == UmpAnswer.No) ? DEMO_BAD : DEMO_GREY);
}

function demo_yes_no(_value) { return _value ? "yes" : "no"; }

/// What every provider's extension would get now: [name, text, ready]
function demo_providers()
{
    var _o = [];
    var _c = ump_for_admob();
    array_push(_o, ["AdMob", "reads it by itself", _c.ready]);
    _c = ump_for_levelplay();
    array_push(_o, ["LevelPlay", $"consent {demo_yes_no(_c.consent)}, do not sell {_c.do_not_sell}", _c.ready]);
    _c = ump_for_facebook();
    array_push(_o, ["Facebook", $"events {demo_yes_no(_c.auto_log_events)}, ad id {demo_yes_no(_c.advertiser_id)}, limited data {demo_yes_no(array_length(_c.data_processing_options) > 0)}", _c.ready]);
    _c = ump_for_firebase();
    array_push(_o, ["Firebase", $"storage {demo_yes_no(_c.ad_storage)}, user data {demo_yes_no(_c.ad_user_data)}, personal {demo_yes_no(_c.ad_personalization)}", _c.ready]);
    _c = ump_for_operaads();
    array_push(_o, ["Opera Ads", $"gdpr {demo_yes_no(_c.gdpr_applies)}, TC string {demo_yes_no(_c.tc_string != "")}, US {_c.us_privacy == "" ? "-" : _c.us_privacy}", _c.ready]);
    _c = ump_for_adjust();
    array_push(_o, ["Adjust", $"EEA {demo_yes_no(_c.eea)}, personal {demo_yes_no(_c.ad_personalization)}, user data {demo_yes_no(_c.ad_user_data)}", _c.ready]);
    _c = ump_for_appsflyer();
    array_push(_o, ["AppsFlyer", $"data {ump_answer_name(_c.data_usage)}, personal {ump_answer_name(_c.ads_personalization)}, storage {ump_answer_name(_c.ad_storage)}", _c.ready]);
    _c = ump_for_gameanalytics();
    array_push(_o, ["GameAnalytics", $"events {demo_yes_no(_c.event_submission)}, ad id {demo_yes_no(_c.advertising_id)}", _c.ready]);
    _c = ump_for_applovin();
    array_push(_o, ["AppLovin MAX", $"consent {demo_yes_no(_c.has_user_consent)}, do not sell {demo_yes_no(_c.do_not_sell)}", _c.ready]);
    return _o;
}

function demo_purposes()
{
    static _t = ["", "Store data on the device", "Choose ads with little data", "Make a profile for ads", "Use the profile for ads", "Make a profile for content", "Use the profile for content",
        "Measure ads", "Measure content", "Understand the audience", "Improve services", "Choose content with little data"];
    return _t;
}

function demo_level_text(_level)
{
    switch (_level)
    {
        case UmpAdLevel.Personalised: return "Personalised ads";
        case UmpAdLevel.NonPersonalised: return "Only ads that are not personalised";
        case UmpAdLevel.Limited: return "Only limited ads";
        case UmpAdLevel.None: return "No ads";
    }
    return "No answer yet: no ads";
}
