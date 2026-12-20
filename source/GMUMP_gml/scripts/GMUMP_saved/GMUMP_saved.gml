// GMUMP_saved: what the player allowed, read from the values a consent form saves on the device (the IABTCF_, IABGPP_
// and IABUSPrivacy_ values: Android's default SharedPreferences, iOS's NSUserDefaults). Any certified consent form
// writes them, not only Google's, so these functions also work when another extension showed the form.

/// Which ads a company may show. Higher is more.
enum UmpAdLevel
{
    Unknown = -1,        // the player was not asked yet, or nothing readable is saved: start no ads
    None = 0,            // this company got no permission
    Limited = 1,         // Google only: ads without any id or saved data
    NonPersonalised = 2, // ads that don't use the player's interests
    Personalised = 3
}

#macro UMP_VENDOR_GOOGLE 755  // Google's number in the IAB's list of companies

/// @desc Every saved value as a struct, with the names of the IAB, such as IABTCF_TCString. Empty when there is none.
/// @returns {Struct}
function ump_get_iab_values()
{
    var _s = __ump_state();
    if (!is_undefined(_s.iab_override)) return _s.iab_override;
    if (!is_undefined(_s.pretend)) return _s.pretend.iab_values;
    if (!__ump_native()) return _s.iab_values;
    if (current_time - _s.iab_time > 250 || current_time < _s.iab_time) // another extension may write them at any time
    {
        _s.iab_time = current_time;
        try { _s.iab_values = json_parse(__ump_sdk_iab_values()); }
        catch (_e) { _s.iab_values = {}; }
    }
    return _s.iab_values;
}

/// @desc One saved value, such as "IABTCF_gdprApplies".
/// @param {String} _name
/// @param {Any} _default What to return when it is not saved
function ump_get_iab_value(_name, _default = undefined)
{
    var _v = ump_get_iab_values()[$ _name];
    return is_undefined(_v) ? _default : _v;
}

/// @ignore
function __ump_iab_string(_name)
{
    var _v = ump_get_iab_value(_name);
    return is_string(_v) ? _v : "";
}

/// @desc The TCF consent string, "" when there is none.
/// @returns {String}
function ump_get_tc_string() { return __ump_iab_string("IABTCF_TCString"); }

/// @desc Google's Additional Consent string, "" when there is none.
/// @returns {String}
function ump_get_ac_string() { return __ump_iab_string("IABTCF_AddtlConsent"); }

/// @desc The GPP string (US states), "" when there is none.
/// @returns {String}
function ump_get_gpp_string() { return __ump_iab_string("IABGPP_HDR_GppString"); }

/// @desc The old US Privacy string, "" when there is none.
/// @returns {String}
function ump_get_us_privacy_string() { return __ump_iab_string("IABUSPrivacy_String"); }

/// @ignore Decodes each string once
function __ump_decoded(_which, _text)
{
    static _cache = { tc: { text: undefined, data: undefined }, ac: { text: undefined, data: undefined }, gpp: { text: undefined, data: undefined } };
    var _c = _cache[$ _which];
    if (is_undefined(_c.text) || _c.text != _text)
    {
        _c.text = _text;
        switch (_which)
        {
            case "tc": _c.data = ump_tcf_decode(_text); break;
            case "ac": _c.data = ump_ac_decode(_text); break;
            case "gpp": _c.data = ump_gpp_decode(_text); break;
        }
    }
    return _c.data;
}

/// @ignore A saved "0101" value; without it the same list from the TC string. undefined: neither
function __ump_tcf_bits(_name, _field)
{
    var _v = ump_get_iab_value(_name);
    if (is_string(_v) && _v != "") return _v;
    var _tc = ump_get_tc_string();
    if (_tc == "") return undefined;
    var _d = __ump_decoded("tc", _tc);
    return _d.valid ? _d[$ _field] : undefined;
}

/// @ignore
function __ump_bits_answer(_bits, _number)
{
    if (is_undefined(_bits) || !is_numeric(_number) || _number < 1) return UmpAnswer.Unknown;
    return __ump_bit(_bits, _number) ? UmpAnswer.Yes : UmpAnswer.No;
}

// ------------------------------------------------------------------------------------------------------ single answers

/// @desc Is the player protected by the European rules (EEA, UK, Switzerland)? Unknown before the first answer.
/// @returns {Real} UmpAnswer
function ump_gdpr_applies()
{
    var _v = ump_get_iab_value("IABTCF_gdprApplies");
    if (is_string(_v)) _v = (_v == "1") ? 1 : ((_v == "0") ? 0 : undefined); // some forms save text
    if (!is_numeric(_v) && !is_bool(_v)) return UmpAnswer.Unknown;
    return _v ? UmpAnswer.Yes : UmpAnswer.No;
}

/// @desc Did the player agree to a purpose (1 to 11)? Unknown when no TCF answer is saved.
/// @returns {Real} UmpAnswer
function ump_has_purpose_consent(_purpose) { return __ump_bits_answer(__ump_tcf_bits("IABTCF_PurposeConsents", "purpose_consents"), _purpose); }

/// @desc Was the player told of a "legitimate interest" for this purpose, without objecting?
/// @returns {Real} UmpAnswer
function ump_has_purpose_legitimate_interest(_purpose) { return __ump_bits_answer(__ump_tcf_bits("IABTCF_PurposeLegitimateInterests", "purpose_legitimate_interests"), _purpose); }

/// @desc Did the player agree to a company (its number in the IAB's list)?
/// @returns {Real} UmpAnswer
function ump_has_vendor_consent(_vendor) { return __ump_bits_answer(__ump_tcf_bits("IABTCF_VendorConsents", "vendor_consents"), _vendor); }

/// @desc Was the player told of the "legitimate interest" of this company, without objecting?
/// @returns {Real} UmpAnswer
function ump_has_vendor_legitimate_interest(_vendor) { return __ump_bits_answer(__ump_tcf_bits("IABTCF_VendorLegitimateInterests", "vendor_legitimate_interests"), _vendor); }

/// @desc Was this company in the form that the player saw? Unknown when the string does not say it.
/// @returns {Real} UmpAnswer
function ump_is_vendor_disclosed(_vendor) { return __ump_bits_answer(__ump_tcf_bits("IABTCF_DisclosedVendors", "disclosed_vendors"), _vendor); }

/// @desc Did the player agree to a special feature (1: exact location, 2: telling devices apart by scanning them)?
/// @returns {Real} UmpAnswer
function ump_has_special_feature_consent(_feature) { return __ump_bits_answer(__ump_tcf_bits("IABTCF_SpecialFeaturesOptIns", "special_features"), _feature); }

/// @desc The game's own limit for a company and a purpose, set in AdMob.
/// @returns {Real} -1 none, 0 not allowed, 1 needs consent, 2 needs legitimate interest
function ump_get_publisher_restriction(_purpose, _vendor)
{
    if (!is_numeric(_purpose) || !is_numeric(_vendor) || _vendor < 1) return -1;
    var _v = ump_get_iab_value("IABTCF_PublisherRestrictions" + string(floor(_purpose)));
    if (is_string(_v) && _v != "")
    {
        if (_vendor > string_length(_v)) return -1;
        var _c = string_char_at(_v, _vendor);
        return (_c == "0" || _c == "1" || _c == "2") ? real(_c) : -1;
    }
    var _tc = ump_get_tc_string();
    if (_tc == "") return -1;
    var _d = __ump_decoded("tc", _tc);
    if (!_d.valid) return -1;
    for (var _i = 0; _i < array_length(_d.publisher_restrictions); _i++)
    {
        var _e = _d.publisher_restrictions[_i];
        if (_e.purpose == _purpose && array_contains(_e.vendors, _vendor)) return _e.restriction;
    }
    return -1;
}

/// @desc May this company use this purpose? Counts consent, legitimate interest (never for purposes 1 and 3 to 6) and
/// the game's own limits. Which of the two a company really uses is in the IAB's list.
/// @returns {Real} UmpAnswer
function ump_vendor_may_use_purpose(_vendor, _purpose)
{
    var _has = ump_has_purpose_consent(_purpose);
    if (_has == UmpAnswer.Unknown || !is_numeric(_vendor)) return UmpAnswer.Unknown;
    var _limit = ump_get_publisher_restriction(_purpose, _vendor);
    if (_limit == 0) return UmpAnswer.No;
    if (_limit != 2 && _has == UmpAnswer.Yes && ump_has_vendor_consent(_vendor) == UmpAnswer.Yes) return UmpAnswer.Yes;
    var _no_interest = (_purpose == 1 || (_purpose >= 3 && _purpose <= 6));
    if (!_no_interest && _limit != 1 && ump_has_purpose_legitimate_interest(_purpose) == UmpAnswer.Yes
        && ump_has_vendor_legitimate_interest(_vendor) == UmpAnswer.Yes) return UmpAnswer.Yes;
    return UmpAnswer.No;
}

/// @desc Did the player agree to a company of Google's own list (Ad Technology Providers: not in the IAB's list)?
/// No also when the form didn't show the company. Unknown when no Additional Consent string is saved.
/// @param {Real} _provider_id Its number in storage.googleapis.com/tcfac/additional-consent-providers.csv
/// @returns {Real} UmpAnswer
function ump_has_google_provider_consent(_provider_id)
{
    var _text = ump_get_ac_string();
    if (_text == "") return UmpAnswer.Unknown;
    var _d = __ump_decoded("ac", _text);
    if (!_d.valid) return UmpAnswer.Unknown;
    return array_contains(_d.consented, _provider_id) ? UmpAnswer.Yes : UmpAnswer.No;
}

/// @desc Did a player in a US state opt out of the sale or sharing of their data, or of targeted ads?
/// @returns {Real} UmpAnswer
function ump_us_opted_out()
{
    var _gpp = ump_get_gpp_string();
    if (_gpp != "")
    {
        var _d = __ump_decoded("gpp", _gpp);
        if (_d.valid && _d.us_opted_out != UmpAnswer.Unknown) return _d.us_opted_out;
    }
    var _usp = ump_get_us_privacy_string();
    return (_usp == "") ? UmpAnswer.Unknown : ump_us_privacy_decode(_usp).opt_out_sale;
}

// ---------------------------------------------------------------------------------------------------- the simple answer

/// @returns {String}
function ump_ad_level_name(_level)
{
    switch (_level)
    {
        case UmpAdLevel.None: return "None";
        case UmpAdLevel.Limited: return "Limited";
        case UmpAdLevel.NonPersonalised: return "NonPersonalised";
        case UmpAdLevel.Personalised: return "Personalised";
    }
    return "Unknown";
}

/// @desc What one company may do now, in one struct. It follows Google's table of purposes
/// (support.google.com/admob/answer/9760862): personalised ads need consent for 1, 3 and 4; other ads need consent for 1;
/// both also need 2, 7, 9 and 10, by consent or legitimate interest.
/// @param {Real} _vendor The company's number in the IAB's list (Google by default), 0 when it is not there
/// @param {Real} _provider_id Its number in Google's own list, 0 when it is not there
/// @returns {Struct} level (UmpAdLevel), level_name, personalised (bool), allowed (bool: level above None), gdpr_applies,
/// us_opted_out (UmpAnswer each), reason (a text for logs)
function ump_get_ad_choice(_vendor = UMP_VENDOR_GOOGLE, _provider_id = 0)
{
    var _gdpr = ump_gdpr_applies();
    var _us = ump_us_opted_out();
    var _level = UmpAdLevel.Unknown;
    var _reason = "";

    if (_gdpr == UmpAnswer.Yes)
    {
        if (ump_has_purpose_consent(1) == UmpAnswer.Unknown) _reason = "European rules apply, and the player has not answered";
        else
        {
            var _by_list = _vendor > 0 && ump_has_vendor_consent(_vendor) == UmpAnswer.Yes;
            var _by_google = !_by_list && _provider_id > 0 && ump_has_google_provider_consent(_provider_id) == UmpAnswer.Yes;
            if (_by_list || _by_google)
            {
                var _base = true;
                var _needed = [2, 7, 9, 10];
                for (var _i = 0; _i < 4; _i++)
                {
                    var _p = _needed[_i];
                    var _ok = _by_list ? (ump_vendor_may_use_purpose(_vendor, _p) == UmpAnswer.Yes)
                                       : (ump_has_purpose_consent(_p) == UmpAnswer.Yes || ump_has_purpose_legitimate_interest(_p) == UmpAnswer.Yes);
                    if (!_ok) _base = false;
                }
                var _storage = __ump_may(_by_list, _vendor, 1);
                if (_base && _storage && __ump_may(_by_list, _vendor, 3) && __ump_may(_by_list, _vendor, 4))
                {
                    _level = UmpAdLevel.Personalised;
                    _reason = "the player agreed to personalised ads";
                }
                else if (_base && _storage)
                {
                    _level = UmpAdLevel.NonPersonalised;
                    _reason = "the player agreed to ads, not to personalised ones";
                }
            }
            if (_level == UmpAdLevel.Unknown)
            {
                // Google shows limited ads when it was in the form at all
                var _limited = (_vendor == UMP_VENDOR_GOOGLE) && ump_is_vendor_disclosed(_vendor) != UmpAnswer.No;
                _level = _limited ? UmpAdLevel.Limited : UmpAdLevel.None;
                _reason = (_by_list || _by_google) ? "the player refused a purpose that ads need" : "the player did not agree to this company";
            }
        }
    }
    else if (_us == UmpAnswer.Yes)
    {
        _level = UmpAdLevel.NonPersonalised;
        _reason = "the player opted out in a US state";
    }
    else if (_us == UmpAnswer.No)
    {
        _level = UmpAdLevel.Personalised;
        _reason = "the player did not opt out in a US state";
    }
    else if (_gdpr == UmpAnswer.No || ump_get_consent_status() == UmpConsentStatus.NotRequired)
    {
        _level = UmpAdLevel.Personalised;
        _reason = "no form is required for this player";
    }
    else if (__ump_state().under_age && ump_can_request_ads())
    {
        // Google asks these players nothing and saves nothing
        _level = UmpAdLevel.Limited;
        _reason = "the player is under the age of consent";
    }
    else if (ump_get_consent_status() == UmpConsentStatus.Unknown) _reason = "nothing is saved: call ump_request_update first";
    else _reason = "Google saved no answer for this player";

    if (__ump_state().under_age && _level > UmpAdLevel.Limited)
    {
        _level = UmpAdLevel.Limited;
        _reason = "the player is under the age of consent";
    }
    return {
        level: _level,
        level_name: ump_ad_level_name(_level),
        personalised: _level == UmpAdLevel.Personalised,
        allowed: _level > UmpAdLevel.None,
        gdpr_applies: _gdpr,
        us_opted_out: _us,
        reason: _reason
    };
}

/// @ignore
function __ump_may(_by_list, _vendor, _purpose)
{
    return (_by_list ? ump_vendor_may_use_purpose(_vendor, _purpose) : ump_has_purpose_consent(_purpose)) == UmpAnswer.Yes;
}
