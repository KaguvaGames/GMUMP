// GMUMP_functions: Google's User Messaging Platform (UMP) for GameMaker, for any ad or analytics provider.
// Android and iOS show Google's real forms. Windows, macOS, Linux and HTML5 have no UMP: the same functions answer
// UmpError.NotSupported, or play a pretend form (see the script GMUMP_pretend).
//
// Every request takes a callback(result). It is called exactly once, always in a later frame, also when the request
// fails. result = { success : bool, code : UmpError, code_name : string, sdk_code : real, message : string }.

#macro UMP_VERSION "1.0.0"

/// Why a request failed. Numbers above 0 come from Google's SDK, numbers below 0 from this extension.
enum UmpError
{
    None = 0,
    Internal = 1,             // an error inside the SDK or on Google's side
    Network = 2,              // no network, or Google can't be reached
    InvalidOperation = 3,     // Android: wrong app id, no message published, or a call in the wrong order: read message
    Timeout = 4,
    InvalidAppId = 5,         // iOS
    Misconfigured = 6,        // iOS: the app or its messages are not set up right in AdMob
    FormAlreadyUsed = 7,      // iOS
    FormUnavailable = 8,      // there is no form to show
    InvalidViewController = 9,// iOS: the form can't be shown from the screen that is open now
    NotSupported = -2,        // this platform has no UMP
    InvalidArgument = -3,     // message says which one
    NoActivity = -5,          // Android: the game is closing or not on the screen
    Busy = -6,                // another request is still running
    SdkError = -100           // anything else: read message
}

/// Google's consent status. Obtained means that the player answered, not that they said yes.
enum UmpConsentStatus { Unknown = 0, NotRequired = 1, Required = 2, Obtained = 3 }

/// Must the game show a button that opens the privacy options?
enum UmpPrivacyOptions { Unknown = 0, NotRequired = 1, Required = 2 }

/// Where a test device pretends to be
enum UmpGeography { Disabled = 0, Eea = 1, RegulatedUsState = 3, Other = 4 }

/// Unknown is below 0, so `if (answer)` is only true for Yes
enum UmpAnswer { Unknown = -1, No = 0, Yes = 1 }

// ------------------------------------------------------------------------------------------------------ private state

/// @ignore
function __ump_state()
{
    static _s = {
        update_running: false,
        form_running: false,
        under_age: false,        // the tag of the last request
        iab_values: {},          // the saved values, read at iab_time
        iab_time: -1000000,
        iab_override: undefined, // tests: values used instead of the saved ones
        pretend: undefined       // GMUMP_pretend
    };
    return _s;
}

/// @ignore
function __ump_native()
{
    static _native = (os_type == os_android || os_type == os_ios) && os_browser == browser_not_a_browser && extension_exists("GMUMP");
    return _native;
}

/// @ignore
function __ump_result(_code, _sdk_code = 0, _message = "")
{
    return { success: _code == UmpError.None, code: _code, code_name: ump_error_name(_code), sdk_code: _sdk_code, message: _message };
}

/// @ignore Gives `_callback` its answer in the next frame (as the answers of the SDK arrive)
function __ump_answer_later(_callback, _code, _message = "")
{
    if (is_undefined(_callback)) return;
    call_later(1, time_source_units_frames, method({ callback: _callback, result: __ump_result(_code, 0, _message) }, function() { callback(result); }));
}

/// @ignore
function __ump_check_callback(_callback, _name)
{
    if (!is_undefined(_callback) && !is_callable(_callback)) throw ($"{_name}: the callback must be a function");
}

/// @ignore A callback for the native layer: frees `_flag` of the state, then calls the game's callback
function __ump_native_callback(_flag, _callback)
{
    return method({ flag: _flag, callback: _callback }, function(_code, _sdk_code, _message)
    {
        var _s = __ump_state();
        _s[$ flag] = false;
        _s.iab_time = -1000000;
        if (!is_undefined(callback)) callback(__ump_result(_code, _sdk_code, _message));
    });
}

/// @ignore Starts a form request: true when it may run; else the callback gets the reason
function __ump_form_begin(_callback, _name)
{
    __ump_check_callback(_callback, _name);
    var _s = __ump_state();
    if (!ump_is_supported())
    {
        __ump_answer_later(_callback, UmpError.NotSupported, "Google's UMP runs on Android and iOS only");
        return false;
    }
    if (_s.update_running || _s.form_running)
    {
        __ump_answer_later(_callback, UmpError.Busy, _name + ": another request is still running");
        return false;
    }
    _s.form_running = true;
    return true;
}

/// @ignore Checks the options of a request. Returns every option with its value, and error ("" or a text).
function __ump_request_options(_options)
{
    var _r = { error: "", app_id: "", under_age: false, debug_geography: UmpGeography.Disabled, test_devices: "", force_testing: false, consent_sync_id: "" };
    if (__ump_native() && os_type == os_android)
    {
        var _id = extension_get_option_value("GMUMP", "AndroidAppId");
        if (is_string(_id)) _r.app_id = string_trim(_id);
    }
    if (is_undefined(_options)) return _r;
    if (!is_struct(_options)) { _r.error = "options must be a struct"; return _r; }
    var _names = struct_get_names(_options);
    for (var _i = 0; _i < array_length(_names); _i++)
    {
        var _n = _names[_i];
        var _v = _options[$ _n];
        switch (_n)
        {
            case "app_id":
                if (!is_string(_v)) { _r.error = "app_id must be a string"; return _r; }
                _r.app_id = string_trim(_v);
                break;
            case "under_age":
                if (!is_bool(_v) && !is_numeric(_v)) { _r.error = "under_age must be true or false"; return _r; }
                _r.under_age = bool(_v);
                break;
            case "force_testing":
                if (!is_bool(_v) && !is_numeric(_v)) { _r.error = "force_testing must be true or false"; return _r; }
                _r.force_testing = bool(_v);
                break;
            case "debug_geography":
                if (!is_numeric(_v) || (_v != UmpGeography.Disabled && _v != UmpGeography.Eea && _v != UmpGeography.RegulatedUsState && _v != UmpGeography.Other))
                {
                    _r.error = "debug_geography must be a UmpGeography";
                    return _r;
                }
                _r.debug_geography = _v;
                break;
            case "test_devices":
                if (is_array(_v))
                {
                    var _list = "";
                    for (var _k = 0; _k < array_length(_v); _k++)
                    {
                        if (!is_string(_v[_k])) { _r.error = "test_devices must hold strings"; return _r; }
                        _list += ((_k > 0) ? "," : "") + _v[_k];
                    }
                    _v = _list;
                }
                if (!is_string(_v)) { _r.error = "test_devices must be a string or an array of strings"; return _r; }
                _r.test_devices = _v;
                break;
            case "consent_sync_id":
                if (!is_string(_v)) { _r.error = "consent_sync_id must be a string"; return _r; }
                if (_v != "" && !__ump_sync_id_ok(_v))
                {
                    _r.error = "consent_sync_id must be a UUID or 22 to 150 of the characters 0-9 a-z A-Z + . = / _ - $ , { }";
                    return _r;
                }
                _r.consent_sync_id = _v;
                break;
            default:
                _r.error = $"unknown option '{_n}'";
                return _r;
        }
    }
    return _r;
}

/// @ignore Google ignores a wrong id without an error: check it here
function __ump_sync_id_ok(_id)
{
    var _n = string_length(_id);
    if (_n < 22 || _n > 150) return false;
    for (var _i = 1; _i <= _n; _i++)
        if (string_pos(string_char_at(_id, _i), "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ+.=/_-$,{}") == 0) return false;
    return true;
}

// ----------------------------------------------------------------------------------------------------------- requests

/// @desc True where the forms work: Android, iOS, or while the pretend mode runs.
/// @returns {Bool}
function ump_is_supported() { return __ump_native() || !is_undefined(__ump_state().pretend); }

/// @desc Asks Google if this player needs a form. Call it at every start of the game, before anything else here.
/// @param {Function,Undefined} _callback callback(result)
/// @param {Struct,Undefined} _options Any of: app_id, under_age, debug_geography, test_devices, force_testing, consent_sync_id
function ump_request_update(_callback, _options = undefined)
{
    __ump_check_callback(_callback, "ump_request_update");
    var _s = __ump_state();
    var _o = __ump_request_options(_options);
    if (_o.error != "") { __ump_answer_later(_callback, UmpError.InvalidArgument, "ump_request_update: " + _o.error); return; }
    if (!ump_is_supported()) { __ump_answer_later(_callback, UmpError.NotSupported, "Google's UMP runs on Android and iOS only"); return; }
    if (_s.update_running || _s.form_running) { __ump_answer_later(_callback, UmpError.Busy, "ump_request_update: another request is still running"); return; }
    _s.update_running = true;
    _s.under_age = _o.under_age;
    var _done = __ump_native_callback("update_running", _callback);
    if (!is_undefined(_s.pretend)) __ump_pretend_request_update(_o, _done);
    else __ump_sdk_request_update(_o.app_id, _o.under_age, _o.debug_geography, _o.test_devices, _o.force_testing, _o.consent_sync_id, _done);
}

/// @desc Loads the form and shows it when the player has to answer; does nothing (with success) when not.
/// The callback comes when the form is closed.
/// @param {Function,Undefined} _callback callback(result)
function ump_load_and_show_form_if_required(_callback)
{
    if (!__ump_form_begin(_callback, "ump_load_and_show_form_if_required")) return;
    var _done = __ump_native_callback("form_running", _callback);
    if (!is_undefined(__ump_state().pretend)) __ump_pretend_load_and_show(_done);
    else __ump_sdk_load_and_show_if_required(_done);
}

/// @desc Loads a form without showing it. Most games want ump_load_and_show_form_if_required.
/// @param {Function,Undefined} _callback callback(result)
function ump_load_form(_callback)
{
    if (!__ump_form_begin(_callback, "ump_load_form")) return;
    var _done = __ump_native_callback("form_running", _callback);
    if (!is_undefined(__ump_state().pretend)) __ump_pretend_load_form(_done);
    else __ump_sdk_load_form(_done);
}

/// @desc Shows the form that ump_load_form loaded (once). The callback comes when the player closed it.
/// @param {Function,Undefined} _callback callback(result)
function ump_show_form(_callback)
{
    if (!__ump_form_begin(_callback, "ump_show_form")) return;
    var _done = __ump_native_callback("form_running", _callback);
    if (!is_undefined(__ump_state().pretend)) __ump_pretend_show_form(_done);
    else __ump_sdk_show_form(_done);
}

/// @desc Opens the privacy options, where a player changes their answer. Only from a button the player pressed.
/// @param {Function,Undefined} _callback callback(result), when the player closed it
function ump_show_privacy_options_form(_callback)
{
    if (!__ump_form_begin(_callback, "ump_show_privacy_options_form")) return;
    var _done = __ump_native_callback("form_running", _callback);
    if (!is_undefined(__ump_state().pretend)) __ump_pretend_show_privacy_options(_done);
    else __ump_sdk_show_privacy_options(_done);
}

/// @desc The whole start in one call, in Google's order: ump_request_update, then ump_load_and_show_form_if_required.
/// result also has can_request_ads and step ("update" or "form": how far it got). When it fails, look at
/// can_request_ads all the same: the answer of an earlier day may still count.
/// @param {Function,Undefined} _callback callback(result)
/// @param {Struct,Undefined} _options As for ump_request_update
function ump_gather_consent(_callback, _options = undefined)
{
    __ump_check_callback(_callback, "ump_gather_consent");
    var _run = {
        callback: _callback,
        step: "update",
        finish: function(_result)
        {
            if (is_undefined(callback)) return;
            _result.can_request_ads = ump_can_request_ads();
            _result.step = step;
            callback(_result);
        }
    };
    ump_request_update(method(_run, function(_result)
    {
        if (!_result.success) { finish(_result); return; }
        step = "form";
        ump_load_and_show_form_if_required(method(self, function(_res) { finish(_res); }));
    }), _options);
}

// ----------------------------------------------------------------------------------------------------- state of the SDK

/// @desc May the game ask for ads now? False until ump_request_update was called in this run.
/// It only says that the player was asked as needed: which ads are allowed is in ump_get_ad_choice.
/// @returns {Bool}
function ump_can_request_ads()
{
    var _p = __ump_state().pretend;
    if (!is_undefined(_p)) return __ump_pretend_can_request_ads(_p);
    return __ump_native() ? bool(__ump_sdk_can_request_ads()) : false;
}

/// @returns {Real} UmpConsentStatus
function ump_get_consent_status()
{
    var _p = __ump_state().pretend;
    if (!is_undefined(_p)) return _p.status;
    return __ump_native() ? real(__ump_sdk_consent_status()) : UmpConsentStatus.Unknown;
}

/// @returns {Real} UmpPrivacyOptions
function ump_get_privacy_options_status()
{
    var _p = __ump_state().pretend;
    if (!is_undefined(_p)) return _p.privacy_options;
    return __ump_native() ? real(__ump_sdk_privacy_options_status()) : UmpPrivacyOptions.Unknown;
}

/// @desc True when the game must show a button that calls ump_show_privacy_options_form.
/// @returns {Bool}
function ump_is_privacy_options_required() { return ump_get_privacy_options_status() == UmpPrivacyOptions.Required; }

/// @returns {Bool}
function ump_is_form_available()
{
    var _p = __ump_state().pretend;
    if (!is_undefined(_p)) return _p.form_available;
    return __ump_native() ? bool(__ump_sdk_is_form_available()) : false;
}

/// @desc Forgets the player's answer, as after a new install. For tests only, says Google: not for a released game.
function ump_reset()
{
    var _s = __ump_state();
    _s.iab_time = -1000000;
    if (!is_undefined(_s.pretend)) __ump_pretend_reset();
    else if (__ump_native()) __ump_sdk_reset();
}

/// @desc Version of this extension.
/// @returns {String}
function ump_get_version() { return UMP_VERSION; }

/// @desc Version of Google's SDK ("" where there is none).
/// @returns {String}
function ump_get_sdk_version()
{
    if (!is_undefined(__ump_state().pretend)) return "pretend";
    return __ump_native() ? __ump_sdk_version() : "";
}

/// @desc Android: the id of this device for the option test_devices. "" on iOS, where the SDK prints it in Xcode's console.
/// @returns {String}
function ump_get_test_device_id() { return (is_undefined(__ump_state().pretend) && __ump_native()) ? __ump_sdk_test_device_id() : ""; }

// -------------------------------------------------------------------------------------------------------------- names

/// @returns {String}
function ump_error_name(_code)
{
    switch (_code)
    {
        case UmpError.None: return "None";
        case UmpError.Internal: return "Internal";
        case UmpError.Network: return "Network";
        case UmpError.InvalidOperation: return "InvalidOperation";
        case UmpError.Timeout: return "Timeout";
        case UmpError.InvalidAppId: return "InvalidAppId";
        case UmpError.Misconfigured: return "Misconfigured";
        case UmpError.FormAlreadyUsed: return "FormAlreadyUsed";
        case UmpError.FormUnavailable: return "FormUnavailable";
        case UmpError.InvalidViewController: return "InvalidViewController";
        case UmpError.NotSupported: return "NotSupported";
        case UmpError.InvalidArgument: return "InvalidArgument";
        case UmpError.NoActivity: return "NoActivity";
        case UmpError.Busy: return "Busy";
        case UmpError.SdkError: return "SdkError";
    }
    return "Error " + string(_code);
}

/// @returns {String}
function ump_consent_status_name(_status)
{
    switch (_status)
    {
        case UmpConsentStatus.NotRequired: return "NotRequired";
        case UmpConsentStatus.Required: return "Required";
        case UmpConsentStatus.Obtained: return "Obtained";
    }
    return "Unknown";
}

/// @returns {String}
function ump_privacy_options_name(_status)
{
    switch (_status)
    {
        case UmpPrivacyOptions.NotRequired: return "NotRequired";
        case UmpPrivacyOptions.Required: return "Required";
    }
    return "Unknown";
}

/// @returns {String}
function ump_answer_name(_answer)
{
    switch (_answer)
    {
        case UmpAnswer.Yes: return "Yes";
        case UmpAnswer.No: return "No";
    }
    return "Unknown";
}
