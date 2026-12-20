// GMUMP_pretend: a made-up consent form for Windows, macOS, Linux and HTML5, to try your game's flow without a phone.
// IT IS NOT REAL CONSENT: the texts are not Google's, the strings it makes are for tests, and no ad SDK reads them.
// It never runs on Android and iOS, where the real forms are. Optional: the game works without calling anything here.

enum UmpPretendAnswer { Accept = 0, Refuse = 1, Purposes = 2, UsOptOut = 3, UsOptIn = 4 }

#macro __UMP_PRETEND_FILE "gmump_pretend.json"

/// @desc Turns the pretend mode on: every ump_ function then works with the made-up form. Draw it with ump_pretend_draw.
/// @param {Struct,Undefined} _options Any of: geography (UmpGeography, default Eea: used when the request has no
/// debug_geography), fail_update and fail_form (a UmpError that the next requests answer with)
/// @returns {Bool} False on Android and iOS: nothing happens there
function ump_pretend_start(_options = undefined)
{
    if (__ump_native()) return false;
    var _s = __ump_state();
    if (_s.update_running || _s.form_running) return false;
    var _o = is_struct(_options) ? _options : {};
    _s.pretend = {
        geography: _o[$ "geography"] ?? UmpGeography.Eea,
        fail_update: _o[$ "fail_update"] ?? UmpError.None,
        fail_form: _o[$ "fail_form"] ?? UmpError.None,
        updated: false,
        answered: false,
        place: UmpGeography.Other,  // of the last request
        status: UmpConsentStatus.Unknown,
        privacy_options: UmpPrivacyOptions.Unknown,
        form_available: false,
        form_loaded: false,
        form: undefined,            // the open form
        iab_values: {}
    };
    if (file_exists(__UMP_PRETEND_FILE))
    {
        try
        {
            var _b = buffer_load(__UMP_PRETEND_FILE);
            var _saved = json_parse(buffer_read(_b, buffer_text));
            buffer_delete(_b);
            if (is_struct(_saved[$ "iab_values"]))
            {
                _s.pretend.iab_values = _saved.iab_values;
                _s.pretend.answered = true;
            }
        }
        catch (_e) { show_debug_message("GMUMP: the saved pretend answer is broken and is ignored"); }
    }
    return true;
}

/// @desc Turns the pretend mode off. The made-up answer stays saved until ump_reset.
function ump_pretend_stop()
{
    var _s = __ump_state();
    if (is_undefined(_s.pretend)) return;
    if (!is_undefined(_s.pretend.form)) __ump_pretend_close(UmpError.Internal, "the pretend mode was stopped");
    _s.pretend = undefined;
}

/// @desc Is a made-up form open? (Stop your game's own input then.)
/// @returns {Bool}
function ump_pretend_is_form_open()
{
    var _p = __ump_state().pretend;
    return !is_undefined(_p) && !is_undefined(_p.form);
}

/// @desc Answers the open made-up form by code, as if the player had pressed it (for automatic tests).
/// @param {Real} _answer UmpPretendAnswer
/// @param {Array} _purposes For UmpPretendAnswer.Purposes: the purposes (1 to 11) the player allows
/// @returns {Bool} False when no form is open, or the answer doesn't belong to it
function ump_pretend_answer(_answer, _purposes = [])
{
    if (!ump_pretend_is_form_open()) return false;
    var _p = __ump_state().pretend;
    var _us = _p.form.us;
    if (_us != (_answer == UmpPretendAnswer.UsOptOut || _answer == UmpPretendAnswer.UsOptIn)) return false;
    if (_us)
    {
        // what Google's US form was seen to save: US National, version 1
        _p.iab_values = { IABGPP_HDR_GppString: (_answer == UmpPretendAnswer.UsOptOut) ? "DBABL~BVQVAAAAAg" : "DBABL~BVQqAAAAAg", IABGPP_GppSID: "7" };
    }
    else
    {
        var _allowed = [];
        if (_answer == UmpPretendAnswer.Accept) _allowed = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11];
        if (_answer == UmpPretendAnswer.Purposes) _allowed = _purposes;
        _p.iab_values = __ump_pretend_tcf_values(_allowed);
        _p.status = UmpConsentStatus.Obtained;
    }
    _p.answered = true;
    var _b = buffer_create(1024, buffer_grow, 1);
    buffer_write(_b, buffer_text, json_stringify({ iab_values: _p.iab_values }));
    buffer_save_ext(_b, __UMP_PRETEND_FILE, 0, buffer_tell(_b));
    buffer_delete(_b);
    __ump_pretend_close(UmpError.None, "");
    return true;
}

// ------------------------------------------------------------------------------------------------- the made-up requests

/// @ignore Calls the request's callback after a short time, as a network would
function __ump_pretend_later(_done, _code, _message)
{
    call_later(6, time_source_units_frames, method({ done: _done, code: _code, message: _message }, function() { done(code, 0, message); }));
}

/// @ignore
function __ump_pretend_request_update(_o, _done)
{
    var _p = __ump_state().pretend;
    _p.updated = true;
    if (_p.fail_update != UmpError.None) { __ump_pretend_later(_done, _p.fail_update, "pretend error"); return; }
    _p.place = (_o.debug_geography == UmpGeography.Disabled) ? _p.geography : _o.debug_geography;
    if (_o.under_age) _p.place = UmpGeography.Other; // Google shows no form to them
    switch (_p.place)
    {
        case UmpGeography.Eea:
            if (is_undefined(_p.iab_values[$ "IABTCF_TCString"])) { _p.answered = false; _p.iab_values = { IABTCF_gdprApplies: 1 }; }
            _p.status = _p.answered ? UmpConsentStatus.Obtained : UmpConsentStatus.Required;
            _p.privacy_options = UmpPrivacyOptions.Required;
            _p.form_available = true;
            break;
        case UmpGeography.RegulatedUsState:
            if (is_undefined(_p.iab_values[$ "IABGPP_HDR_GppString"])) { _p.answered = false; _p.iab_values = { IABGPP_HDR_GppString: "DBABL~BAAAAAAAAg", IABGPP_GppSID: "7" }; }
            _p.status = UmpConsentStatus.NotRequired;
            _p.privacy_options = UmpPrivacyOptions.Required;
            _p.form_available = true;
            break;
        default:
            _p.iab_values = {};
            _p.status = UmpConsentStatus.NotRequired;
            _p.privacy_options = UmpPrivacyOptions.NotRequired;
            _p.form_available = false;
    }
    __ump_pretend_later(_done, UmpError.None, "");
}

/// @ignore
function __ump_pretend_open(_done)
{
    var _p = __ump_state().pretend;
    var _on = array_create(12, false);
    for (var _i = 1; _i <= 11; _i++) _on[_i] = __ump_bit(string(_p.iab_values[$ "IABTCF_PurposeConsents"] ?? ""), _i);
    _p.form = {
        us: _p.place == UmpGeography.RegulatedUsState,
        manage: false,
        purposes: _on,
        opt_out: ump_us_opted_out() == UmpAnswer.Yes,
        age: 0,
        done: _done
    };
    show_debug_message("GMUMP: a pretend form is open. ump_pretend_draw() in a Draw GUI event draws it.");
}

/// @ignore
function __ump_pretend_close(_code, _message)
{
    var _p = __ump_state().pretend;
    var _done = _p.form.done;
    _p.form = undefined;
    _p.form_loaded = false;
    call_later(1, time_source_units_frames, method({ done: _done, code: _code, message: _message }, function() { done(code, 0, message); }));
}

/// @ignore
function __ump_pretend_load_and_show(_done)
{
    var _p = __ump_state().pretend;
    if (!_p.updated) { __ump_pretend_later(_done, UmpError.InvalidOperation, "call ump_request_update first"); return; }
    if (_p.status != UmpConsentStatus.Required) { __ump_pretend_later(_done, UmpError.None, ""); return; }
    if (_p.fail_form != UmpError.None) { __ump_pretend_later(_done, _p.fail_form, "pretend error"); return; }
    __ump_pretend_open(_done);
}

/// @ignore
function __ump_pretend_load_form(_done)
{
    var _p = __ump_state().pretend;
    if (_p.fail_form != UmpError.None) { __ump_pretend_later(_done, _p.fail_form, "pretend error"); return; }
    if (!_p.form_available) { __ump_pretend_later(_done, UmpError.FormUnavailable, "no form available"); return; }
    _p.form_loaded = true;
    __ump_pretend_later(_done, UmpError.None, "");
}

/// @ignore
function __ump_pretend_show_form(_done)
{
    var _p = __ump_state().pretend;
    if (!_p.form_loaded) { __ump_pretend_later(_done, UmpError.FormUnavailable, "No form is loaded: call ump_load_form first"); return; }
    __ump_pretend_open(_done);
}

/// @ignore
function __ump_pretend_show_privacy_options(_done)
{
    var _p = __ump_state().pretend;
    if (_p.fail_form != UmpError.None) { __ump_pretend_later(_done, _p.fail_form, "pretend error"); return; }
    if (_p.privacy_options != UmpPrivacyOptions.Required) { __ump_pretend_later(_done, UmpError.FormUnavailable, "the privacy options are not required"); return; }
    __ump_pretend_open(_done);
}

/// @ignore
function __ump_pretend_can_request_ads(_p)
{
    return _p.updated && (_p.status == UmpConsentStatus.NotRequired || _p.status == UmpConsentStatus.Obtained);
}

/// @ignore
function __ump_pretend_reset()
{
    var _p = __ump_state().pretend;
    _p.updated = false;
    _p.answered = false;
    _p.status = UmpConsentStatus.Unknown;
    _p.privacy_options = UmpPrivacyOptions.Unknown;
    _p.form_available = false;
    _p.form_loaded = false;
    _p.iab_values = {};
    if (file_exists(__UMP_PRETEND_FILE)) file_delete(__UMP_PRETEND_FILE);
}

// -------------------------------------------------------------------------------------------------- the made-up strings

/// @ignore The IABTCF_ values of an answer, for the companies of GMUMP_providers
function __ump_pretend_tcf_values(_allowed)
{
    var _vendors = [UMP_VENDOR_ADJUST, UMP_VENDOR_GOOGLE, UMP_VENDOR_OPERA, UMP_VENDOR_GAMEANALYTICS, UMP_VENDOR_UNITY];
    var _any = array_length(_allowed) > 0;
    var _ac_ids = "89.1301.2577.2822.2878.3234.14034";
    var _t = {
        purpose_consents: __ump_bits_of(_allowed, 24),
        purpose_legitimate_interests: __ump_bits_of([2, 7, 8, 9, 10, 11], 24),
        vendor_consents: __ump_bits_of(_any ? _vendors : [], _any ? UMP_VENDOR_UNITY : 0),
        vendor_legitimate_interests: __ump_bits_of(_vendors, UMP_VENDOR_UNITY),
        disclosed_vendors: __ump_bits_of(_vendors, UMP_VENDOR_UNITY)
    };
    return {
        IABTCF_gdprApplies: 1,
        IABTCF_CmpSdkID: 0,
        IABTCF_PolicyVersion: 5,
        IABTCF_PurposeConsents: _t.purpose_consents,
        IABTCF_PurposeLegitimateInterests: _t.purpose_legitimate_interests,
        IABTCF_VendorConsents: _t.vendor_consents,
        IABTCF_VendorLegitimateInterests: _t.vendor_legitimate_interests,
        IABTCF_TCString: __ump_tcf_encode(_t),
        IABTCF_AddtlConsent: _any ? ("2~" + _ac_ids + "~dv.") : ("2~~dv." + _ac_ids)
    };
}

/// @ignore [1, 3] -> "101000..." with `_size` characters
function __ump_bits_of(_numbers, _size)
{
    var _s = "";
    for (var _i = 1; _i <= _size; _i++) _s += array_contains(_numbers, _i) ? "1" : "0";
    return _s;
}

/// @ignore `_value` as `_count` bits
function __ump_bits_number(_value, _count)
{
    var _s = "";
    repeat (_count)
    {
        _s = ((_value mod 2 >= 1) ? "1" : "0") + _s;
        _value = floor(_value / 2);
    }
    return _s;
}

/// @ignore "010101..." -> base64url
function __ump_base64url(_bits)
{
    var _abc = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_";
    while (string_length(_bits) mod 6 != 0) _bits += "0";
    var _out = "";
    var _n = string_length(_bits);
    for (var _i = 1; _i <= _n; _i += 6)
    {
        var _v = 0;
        for (var _k = 0; _k < 6; _k++) _v = _v * 2 + ((string_char_at(_bits, _i + _k) == "1") ? 1 : 0);
        _out += string_char_at(_abc, _v + 1);
    }
    return _out;
}

/// @ignore A TC string for tests (the form's number is 0: no real form has it)
function __ump_tcf_encode(_t)
{
    var _now = floor((date_current_datetime() - 25569) * 86400) * 10;
    var _core = __ump_bits_number(2, 6) + __ump_bits_number(_now, 36) + __ump_bits_number(_now, 36)
        + __ump_bits_number(0, 12) + __ump_bits_number(1, 12) + __ump_bits_number(1, 6)
        + __ump_bits_number(4, 6) + __ump_bits_number(13, 6)                 // "EN"
        + __ump_bits_number(190, 12) + __ump_bits_number(5, 6) + "1" + "0"
        + __ump_bits_number(0, 12) + _t.purpose_consents + _t.purpose_legitimate_interests + "0"
        + __ump_bits_number(0, 6) + __ump_bits_number(0, 6)                  // "AA"
        + __ump_bits_number(string_length(_t.vendor_consents), 16) + "0" + _t.vendor_consents
        + __ump_bits_number(string_length(_t.vendor_legitimate_interests), 16) + "0" + _t.vendor_legitimate_interests
        + __ump_bits_number(0, 12);
    var _disclosed = __ump_bits_number(1, 3) + __ump_bits_number(string_length(_t.disclosed_vendors), 16) + "0" + _t.disclosed_vendors;
    return __ump_base64url(_core) + "." + __ump_base64url(_disclosed);
}

// --------------------------------------------------------------------------------------------------------- the drawing

/// @desc Draws the made-up form and reads its buttons. Call it in a Draw GUI event, after everything else.
function ump_pretend_draw()
{
    if (!ump_pretend_is_form_open()) return;
    var _f = __ump_state().pretend.form;
    _f.age++;
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    var _font = draw_get_font();
    var _ha = draw_get_halign();
    var _va = draw_get_valign();
    var _col = draw_get_colour();
    var _al = draw_get_alpha();

    draw_set_alpha(0.6);
    draw_set_colour(c_black);
    draw_rectangle(0, 0, _gw, _gh, false);
    draw_set_alpha(1);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);

    // Everything is measured in `_u`: 1/100 of the smaller side of the panel's space
    var _w = min(_gw * 0.94, _gh * 1.25);
    var _h = min(_gh * 0.94, _w * 1.25);
    var _u = min(_w / 100, _h / 78);
    var _x = (_gw - _w) / 2;
    var _y = (_gh - _h) / 2;
    draw_set_colour(c_white);
    draw_roundrect_ext(_x, _y, _x + _w, _y + _h, _u * 3, _u * 3, false);
    draw_set_colour(make_colour_rgb(190, 30, 30));
    draw_roundrect_ext(_x, _y, _x + _w, _y + _u * 9, _u * 3, _u * 3, false);
    draw_rectangle(_x, _y + _u * 4, _x + _w, _y + _u * 9, false);
    __ump_pretend_text(_x + _w / 2, _y + _u * 2.6, "PRETEND FORM - FOR TESTS, NOT REAL CONSENT", _u * 4, c_white, fa_center, _w - _u * 4);

    var _tx = _x + _u * 5;
    var _tw = _w - _u * 10;
    var _by = _y + _h - _u * 13;
    var _bw = (_tw - _u * 6) / 3;
    if (_f.us)
    {
        __ump_pretend_text(_tx, _y + _u * 13, "Your privacy choices", _u * 5, c_black, fa_left, _tw);
        __ump_pretend_text(_tx, _y + _u * 22, "You can opt out of the sale and sharing of your data,\nand of targeted ads.", _u * 3.2, c_dkgray, fa_left, _tw);
        if (__ump_pretend_switch(_tx, _y + _u * 36, _tw, _u * 8, "Opt out", _f.opt_out, _f)) _f.opt_out = !_f.opt_out;
        if (__ump_pretend_button(_tx + (_bw + _u * 3) * 2, _by, _bw, _u * 9, "Save", true, _f))
            ump_pretend_answer(_f.opt_out ? UmpPretendAnswer.UsOptOut : UmpPretendAnswer.UsOptIn);
    }
    else if (!_f.manage)
    {
        __ump_pretend_text(_tx, _y + _u * 13, "This game asks for your consent", _u * 5, c_black, fa_left, _tw);
        __ump_pretend_text(_tx, _y + _u * 22, "The game and its ad partners want to:\n\n- store and read data on your device\n- show personalised ads\n- measure ads and content\n\nThe real form shows Google's texts and your partners.", _u * 3.2, c_dkgray, fa_left, _tw);
        if (__ump_pretend_button(_tx, _by, _bw, _u * 9, "Manage options", false, _f)) { _f.manage = true; _f.age = 0; }
        else if (__ump_pretend_button(_tx + _bw + _u * 3, _by, _bw, _u * 9, "Do not consent", true, _f)) ump_pretend_answer(UmpPretendAnswer.Refuse);
        else if (__ump_pretend_button(_tx + (_bw + _u * 3) * 2, _by, _bw, _u * 9, "Consent", true, _f)) ump_pretend_answer(UmpPretendAnswer.Accept);
    }
    else
    {
        static _names = ["", "1 Store data on the device", "2 Choose ads with little data", "3 Make a profile for ads", "4 Use the profile for ads", "5 Make a profile for content",
            "6 Use the profile for content", "7 Measure ads", "8 Measure content", "9 Understand the audience", "10 Improve services", "11 Choose content with little data"];
        var _half = (_tw - _u * 3) / 2;
        for (var _i = 1; _i <= 11; _i++)
        {
            var _cx = _tx + ((_i - 1) div 6) * (_half + _u * 3);
            var _cy = _y + _u * (12 + ((_i - 1) mod 6) * 8.4);
            if (__ump_pretend_switch(_cx, _cy, _half, _u * 7.6, _names[_i], _f.purposes[_i], _f)) _f.purposes[_i] = !_f.purposes[_i];
        }
        if (__ump_pretend_button(_tx, _by, _bw, _u * 9, "Back", false, _f)) { _f.manage = false; _f.age = 0; }
        else if (__ump_pretend_button(_tx + (_bw + _u * 3) * 2, _by, _bw, _u * 9, "Confirm", true, _f))
        {
            var _list = [];
            for (var _i = 1; _i <= 11; _i++) if (_f.purposes[_i]) array_push(_list, _i);
            ump_pretend_answer(UmpPretendAnswer.Purposes, _list);
        }
    }
    draw_set_font(_font);
    draw_set_halign(_ha);
    draw_set_valign(_va);
    draw_set_colour(_col);
    draw_set_alpha(_al);
}

/// @ignore Text with lines `_size` high, made narrower when it is wider than `_max`
function __ump_pretend_text(_x, _y, _text, _size, _colour, _align, _max)
{
    draw_set_halign(_align);
    draw_set_colour(_colour);
    var _s = _size / max(1, string_height("A"));
    _s = min(_s, _max / max(1, string_width(_text)));
    draw_text_transformed(_x, _y, _text, _s, _s, 0);
    draw_set_halign(fa_left);
}

/// @ignore
function __ump_pretend_pressed(_x, _y, _w, _h, _f)
{
    return _f.age > 8 && mouse_check_button_pressed(mb_left)
        && point_in_rectangle(device_mouse_x_to_gui(0), device_mouse_y_to_gui(0), _x, _y, _x + _w, _y + _h);
}

/// @ignore
function __ump_pretend_button(_x, _y, _w, _h, _label, _strong, _f)
{
    var _blue = make_colour_rgb(26, 95, 210);
    draw_set_colour(_blue);
    draw_roundrect_ext(_x, _y, _x + _w, _y + _h, _h * 0.4, _h * 0.4, !_strong);
    __ump_pretend_text(_x + _w / 2, _y + _h * 0.3, _label, _h * 0.4, _strong ? c_white : _blue, fa_center, _w * 0.9);
    return __ump_pretend_pressed(_x, _y, _w, _h, _f);
}

/// @ignore
function __ump_pretend_switch(_x, _y, _w, _h, _label, _on, _f)
{
    draw_set_colour(make_colour_rgb(238, 240, 245));
    draw_roundrect_ext(_x, _y, _x + _w, _y + _h, _h * 0.3, _h * 0.3, false);
    __ump_pretend_text(_x + _h * 0.3, _y + _h * 0.3, _label, _h * 0.4, c_black, fa_left, _w - _h * 2.4);
    var _sx = _x + _w - _h * 1.7;
    draw_set_colour(_on ? make_colour_rgb(26, 95, 210) : make_colour_rgb(150, 155, 165));
    draw_roundrect_ext(_sx, _y + _h * 0.22, _sx + _h * 1.4, _y + _h * 0.78, _h * 0.5, _h * 0.5, false);
    draw_set_colour(c_white);
    draw_circle(_sx + (_on ? _h * 1.1 : _h * 0.3), _y + _h * 0.5, _h * 0.22, false);
    return __ump_pretend_pressed(_x, _y, _w, _h, _f);
}
