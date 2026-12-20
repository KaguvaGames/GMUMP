// GMUMP_decoders: readers of the consent strings, written from the public specifications.
//   TC string (TCF v2): github.com/InteractiveAdvertisingBureau/GDPR-Transparency-and-Consent-Framework
//   GPP string: github.com/InteractiveAdvertisingBureau/Global-Privacy-Platform
//   AC string (Google's Additional Consent): support.google.com/admob/answer/9681920
// They need no SDK and run on every platform. None of them throws: a string they can't read gives valid = false and
// a text in error.
//
// Lists of yes / no answers are strings of "0" and "1", as in the IABTCF_ values: the first character is number 1.

/// @ignore
function __ump_bit(_bits, _number)
{
    return (_number >= 1 && _number <= string_length(_bits)) ? (string_char_at(_bits, _number) == "1") : false;
}

/// @ignore Reads numbers of any size from base64url text
function __UmpBitReader(_text) constructor
{
    ok = true;          // false: a character that is not base64url, or read past the end
    position = 0;
    six = [];           // one value of 0-63 per character
    size = 0;

    var _n = string_length(_text);
    while (_n > 0 && string_char_at(_text, _n) == "=") _n--;
    if (_n > 50000) { ok = false; _n = 0; }
    if (_n > 0)
    {
        // a buffer: string_char_at gets slow in long strings
        var _b = buffer_create(_n + 8, buffer_grow, 1);
        buffer_write(_b, buffer_text, string_copy(_text, 1, _n));
        var _bytes = buffer_tell(_b);
        if (_bytes != _n) { ok = false; _bytes = 0; }
        buffer_seek(_b, buffer_seek_start, 0);
        for (var _i = 0; _i < _bytes; _i++)
        {
            var _c = buffer_read(_b, buffer_u8);
            var _v = -1;
            if (_c >= 65 && _c <= 90) _v = _c - 65;
            else if (_c >= 97 && _c <= 122) _v = _c - 71;
            else if (_c >= 48 && _c <= 57) _v = _c + 4;
            else if (_c == 45 || _c == 43) _v = 62;
            else if (_c == 95 || _c == 47) _v = 63;
            if (_v < 0) { ok = false; break; }
            array_push(six, _v);
        }
        buffer_delete(_b);
    }
    size = array_length(six) * 6;

    static bit = function()
    {
        if (position >= size) { ok = false; return 0; }
        var _v = six[position div 6];
        var _shift = 5 - (position mod 6);
        position++;
        return real((_v >> _shift) & 1);
    };

    static number = function(_bits)
    {
        var _v = 0; // plain arithmetic: 36-bit numbers don't fit HTML5's bit operators
        repeat (_bits) _v = _v * 2 + bit();
        return _v;
    };

    static flags = function(_count)
    {
        if (position + _count > size) { ok = false; return ""; }
        var _s = "";
        repeat (_count) _s += (bit() == 1) ? "1" : "0";
        return _s;
    };

    static letters = function()
    {
        var _a = number(6);
        var _b = number(6);
        return (_a < 26 && _b < 26) ? chr(65 + _a) + chr(65 + _b) : "";
    };

    /// A Fibonacci-coded number (GPP header): a sum of Fibonacci numbers, ended by two ones
    static fibonacci = function()
    {
        var _a = 1;
        var _b = 2;
        var _sum = 0;
        var _last = 0;
        repeat (40)
        {
            var _bit = bit();
            if (!ok) return 0;
            if (_bit == 1 && _last == 1) return _sum;
            if (_bit == 1) _sum += _a;
            _last = _bit;
            var _next = _a + _b;
            _a = _b;
            _b = _next;
        }
        ok = false;
        return 0;
    };
}

/// @ignore The vendors of a TC string section as "0101...": a list of bits, or a list of ranges
function __ump_tcf_vendors(_r)
{
    var _max = _r.number(16);
    if (_r.bit() == 0) return _r.flags(_max);
    var _on = array_create(_max + 1, false);
    var _entries = _r.number(12);
    for (var _i = 0; _i < _entries && _r.ok; _i++)
    {
        var _is_range = _r.bit();
        var _first = _r.number(16);
        var _last = (_is_range == 1) ? _r.number(16) : _first;
        for (var _v = _first; _v <= min(_last, _max); _v++) _on[_v] = true;
    }
    var _s = "";
    for (var _v = 1; _v <= _max; _v++) _s += _on[_v] ? "1" : "0";
    return _s;
}

/// @desc Reads a TC string (IABTCF_TCString, TCF v2).
/// @param {String} _tc_string
/// @returns {Struct} valid, error, version, created and updated (seconds since 1970), cmp_id, cmp_version, consent_screen,
/// consent_language, vendor_list_version, policy_version, is_service_specific, use_non_standard_texts, special_features,
/// purpose_consents, purpose_legitimate_interests, purpose_one_treatment, publisher_country, vendor_consents,
/// vendor_legitimate_interests, publisher_restrictions (array of { purpose, restriction, vendors }), disclosed_vendors
/// (undefined when the string has no such part), publisher (undefined or { consents, legitimate_interests,
/// custom_consents, custom_legitimate_interests })
function ump_tcf_decode(_tc_string)
{
    var _d = { valid: false, error: "" };
    if (!is_string(_tc_string) || _tc_string == "") { _d.error = "empty"; return _d; }
    var _parts = string_split(_tc_string, ".");
    var _r = new __UmpBitReader(_parts[0]);
    _d.version = _r.number(6);
    if (!_r.ok) { _d.error = "not a TC string"; return _d; }
    if (_d.version != 2) { _d.error = $"version {_d.version} (this reads version 2)"; return _d; }
    _d.created = _r.number(36) / 10;
    _d.updated = _r.number(36) / 10;
    _d.cmp_id = _r.number(12);
    _d.cmp_version = _r.number(12);
    _d.consent_screen = _r.number(6);
    _d.consent_language = _r.letters();
    _d.vendor_list_version = _r.number(12);
    _d.policy_version = _r.number(6);
    _d.is_service_specific = _r.bit() == 1;
    _d.use_non_standard_texts = _r.bit() == 1;
    _d.special_features = _r.flags(12);
    _d.purpose_consents = _r.flags(24);
    _d.purpose_legitimate_interests = _r.flags(24);
    _d.purpose_one_treatment = _r.bit() == 1;
    _d.publisher_country = _r.letters();
    _d.vendor_consents = __ump_tcf_vendors(_r);
    _d.vendor_legitimate_interests = __ump_tcf_vendors(_r);
    _d.publisher_restrictions = [];
    var _count = _r.number(12);
    for (var _i = 0; _i < _count && _r.ok; _i++)
    {
        var _entry = { purpose: 0, restriction: 0, vendors: [] };
        _entry.purpose = _r.number(6);
        _entry.restriction = _r.number(2);
        var _ranges = _r.number(12);
        for (var _k = 0; _k < _ranges && _r.ok; _k++)
        {
            var _is_range = _r.bit();
            var _first = _r.number(16);
            var _last = (_is_range == 1) ? _r.number(16) : _first;
            if (array_length(_entry.vendors) + _last - _first > 70000) { _r.ok = false; break; } // a broken string
            for (var _v = _first; _v <= _last; _v++) array_push(_entry.vendors, _v);
        }
        array_push(_d.publisher_restrictions, _entry);
    }
    if (!_r.ok) { _d.error = "the string ends too early or has wrong characters"; return _d; }

    // Optional parts, in any order; the first 3 bits say which one
    _d.disclosed_vendors = undefined;
    _d.publisher = undefined;
    for (var _i = 1; _i < array_length(_parts); _i++)
    {
        var _p = new __UmpBitReader(_parts[_i]);
        var _part = _p.number(3);
        if (_part == 1) _d.disclosed_vendors = __ump_tcf_vendors(_p);
        else if (_part == 3)
        {
            var _pub = {};
            _pub.consents = _p.flags(24);
            _pub.legitimate_interests = _p.flags(24);
            var _custom = _p.number(6);
            _pub.custom_consents = _p.flags(_custom);
            _pub.custom_legitimate_interests = _p.flags(_custom);
            _d.publisher = _pub;
        }
        if (!_p.ok) { _d.error = $"part {_i + 1} of the string is broken"; return _d; }
    }
    _d.valid = true;
    return _d;
}

/// @desc Reads Google's Additional Consent string (IABTCF_AddtlConsent), versions 1 and 2.
/// @param {String} _ac_string
/// @returns {Struct} valid, error, version, consented (array of ids), disclosed (array of ids without consent)
function ump_ac_decode(_ac_string)
{
    var _d = { valid: false, error: "", version: 0, consented: [], disclosed: [] };
    if (!is_string(_ac_string) || _ac_string == "") { _d.error = "empty"; return _d; }
    var _parts = string_split(_ac_string, "~");
    if (_parts[0] != "1" && _parts[0] != "2") { _d.error = "unknown version"; return _d; }
    _d.version = real(_parts[0]);
    if (array_length(_parts) < 2) { _d.error = "the string ends too early"; return _d; }
    if (!__ump_ids(_parts[1], _d.consented)) { _d.error = "wrong id"; return _d; }
    if (_d.version == 2 && array_length(_parts) > 2)
    {
        var _dv = _parts[2];
        if (_dv == "dv") _dv = "dv.";
        if (string_copy(_dv, 1, 3) != "dv." || !__ump_ids(string_delete(_dv, 1, 3), _d.disclosed)) { _d.error = "wrong list of disclosed ids"; return _d; }
    }
    _d.valid = true;
    return _d;
}

/// @ignore "1.35.41" -> [1, 35, 41], added to `_out`
function __ump_ids(_text, _out)
{
    if (_text == "") return true;
    var _ids = string_split(_text, ".");
    for (var _i = 0; _i < array_length(_ids); _i++)
    {
        var _id = _ids[_i];
        if (_id == "" || string_length(_id) > 9 || string_digits(_id) != _id) return false;
        array_push(_out, real(_id));
    }
    return true;
}

/// @desc Reads a US Privacy string (IABUSPrivacy_String), such as "1YNN".
/// @param {String} _text
/// @returns {Struct} valid, error, version, notice, opt_out_sale, covered_transaction (UmpAnswer each)
function ump_us_privacy_decode(_text)
{
    var _d = { valid: false, error: "", version: 0, notice: UmpAnswer.Unknown, opt_out_sale: UmpAnswer.Unknown, covered_transaction: UmpAnswer.Unknown };
    if (!is_string(_text) || _text == "") { _d.error = "empty"; return _d; }
    if (string_length(_text) != 4 || string_char_at(_text, 1) != "1") { _d.error = "not version 1"; return _d; }
    var _out = [UmpAnswer.Unknown, UmpAnswer.Unknown, UmpAnswer.Unknown];
    for (var _i = 0; _i < 3; _i++)
    {
        var _c = string_upper(string_char_at(_text, _i + 2));
        if (_c == "Y") _out[_i] = UmpAnswer.Yes;
        else if (_c == "N") _out[_i] = UmpAnswer.No;
        else if (_c != "-") { _d.error = "wrong character"; return _d; }
    }
    _d.version = 1;
    _d.notice = _out[0];
    _d.opt_out_sale = _out[1];
    _d.covered_transaction = _out[2];
    _d.valid = true;
    return _d;
}

/// @ignore The fields of every US section after its 6-bit version: 2 bits each, "name*n" = a list of n.
/// Keys: "s<section id>_<version>". A version that is not here is not read (US National 3 has other fields).
function __ump_gpp_layouts()
{
    static _t = undefined;
    if (!is_undefined(_t)) return _t;
    var _nat = "sharing_notice sale_opt_out_notice sharing_opt_out_notice targeted_advertising_opt_out_notice sensitive_data_processing_opt_out_notice sensitive_data_limit_use_notice sale_opt_out sharing_opt_out targeted_advertising_opt_out ";
    var _mspa = " mspa_covered_transaction mspa_opt_out_option_mode mspa_service_provider_mode";
    var _share = "sharing_notice sale_opt_out_notice targeted_advertising_opt_out_notice sale_opt_out targeted_advertising_opt_out ";
    var _proc = "processing_notice sale_opt_out_notice targeted_advertising_opt_out_notice sale_opt_out targeted_advertising_opt_out ";
    var _add = " additional_data_processing_consent" + _mspa;
    var _new = "mspa_covered_transaction mspa_mode processing_notice sale_opt_out_notice targeted_advertising_opt_out_notice sale_opt_out targeted_advertising_opt_out ";
    var _a = {};
    _a[$ "s7_1"] = _nat + "sensitive_data_processing*12 known_child_sensitive_data_consents*2 personal_data_consents" + _mspa;
    _a[$ "s7_2"] = _nat + "sensitive_data_processing*16 known_child_sensitive_data_consents*3 personal_data_consents" + _mspa;
    _a[$ "s8_1"] = "sale_opt_out_notice sharing_opt_out_notice sensitive_data_limit_use_notice sale_opt_out sharing_opt_out sensitive_data_processing*9 known_child_sensitive_data_consents*2 personal_data_consents" + _mspa;
    _a[$ "s9_1"] = _share + "sensitive_data_processing*8 known_child_sensitive_data_consents" + _mspa;
    _a[$ "s10_1"] = _share + "sensitive_data_processing*7 known_child_sensitive_data_consents" + _mspa;
    _a[$ "s11_1"] = "sharing_notice sale_opt_out_notice targeted_advertising_opt_out_notice sensitive_data_processing_opt_out_notice sale_opt_out targeted_advertising_opt_out sensitive_data_processing*8 known_child_sensitive_data_consents" + _mspa;
    _a[$ "s12_1"] = _share + "sensitive_data_processing*8 known_child_sensitive_data_consents*3" + _mspa;
    _a[$ "s13_1"] = _proc + "sensitive_data_processing*8 known_child_sensitive_data_consents*3" + _add;
    _a[$ "s14_1"] = _share + "sensitive_data_processing*8 known_child_sensitive_data_consents*3" + _add;
    _a[$ "s15_1"] = _proc + "sensitive_data_processing*11 known_child_sensitive_data_consents*3" + _add;
    _a[$ "s16_1"] = _proc + "sensitive_data_processing*8 known_child_sensitive_data_consents" + _add;
    _a[$ "s17_1"] = _proc + "sensitive_data_processing*9 known_child_sensitive_data_consents*5" + _add;
    _a[$ "s18_1"] = "processing_notice sale_opt_out_notice targeted_advertising_opt_out_notice sensitive_data_opt_out_notice sale_opt_out targeted_advertising_opt_out sensitive_data_processing*8 known_child_sensitive_data_consents" + _mspa;
    _a[$ "s19_1"] = _a[$ "s16_1"];
    _a[$ "s20_1"] = _a[$ "s13_1"];
    _a[$ "s21_1"] = _proc + "sensitive_data_processing*10 known_child_sensitive_data_consents*5" + _add;
    _a[$ "s22_1"] = _a[$ "s16_1"];
    _a[$ "s23_1"] = _a[$ "s16_1"];
    _a[$ "s24_1"] = _new + "additional_data_processing_consent";
    _a[$ "s25_1"] = _new + "known_child_sensitive_data_consents additional_data_processing_consent";
    _a[$ "s26_1"] = _a[$ "s25_1"];
    _a[$ "s27_1"] = _a[$ "s25_1"];
    _t = _a;
    return _t;
}

/// @ignore
function __ump_gpp_section_name(_id)
{
    static _names = ["", "", "tcfeuv2", "", "", "tcfcav1", "uspv1", "usnat", "usca", "usva", "usco", "usut", "usct", "usfl", "usmt", "usor", "ustx",
        "usde", "usia", "usne", "usnh", "usnj", "ustn", "usmn", "usmd", "usin", "usky", "usri"];
    return (_id >= 0 && _id < array_length(_names) && _names[_id] != "") ? _names[_id] : "section" + string(_id);
}

/// @ignore One section -> { section_id, section_name, text, decoded, section_version, fields, gpc, opted_out }
function __ump_gpp_section(_id, _text)
{
    var _d = { section_id: _id, section_name: __ump_gpp_section_name(_id), text: _text, decoded: false, section_version: 0, fields: {}, gpc: UmpAnswer.Unknown, opted_out: UmpAnswer.Unknown };
    if (_id == 6)
    {
        var _usp = ump_us_privacy_decode(_text);
        _d.decoded = _usp.valid;
        _d.section_version = _usp.version;
        _d.opted_out = _usp.opt_out_sale;
        return _d;
    }
    if (_id < 7) return _d; // not a US section
    var _parts = string_split(_text, ".");
    var _r = new __UmpBitReader(_parts[0]);
    _d.section_version = _r.number(6);
    var _layout = __ump_gpp_layouts()[$ $"s{_id}_{_d.section_version}"];
    if (!_r.ok || is_undefined(_layout)) return _d;
    var _names = string_split(_layout, " ", true);
    for (var _i = 0; _i < array_length(_names); _i++)
    {
        var _n = _names[_i];
        var _star = string_pos("*", _n);
        if (_star > 0)
        {
            var _count = real(string_delete(_n, 1, _star));
            var _list = [];
            repeat (_count) array_push(_list, _r.number(2));
            _d.fields[$ string_copy(_n, 1, _star - 1)] = _list;
        }
        else _d.fields[$ _n] = _r.number(2);
    }
    if (!_r.ok) { _d.fields = {}; return _d; }
    _d.decoded = true;
    // The second part: the browser's Global Privacy Control (Indiana, Kentucky and Rhode Island: something else)
    if (_id < 25 && array_length(_parts) > 1)
    {
        var _p = new __UmpBitReader(_parts[1]);
        if (_p.number(2) == 1)
        {
            var _gpc = _p.bit();
            if (_p.ok) _d.gpc = (_gpc == 1) ? UmpAnswer.Yes : UmpAnswer.No;
        }
    }
    if (_id >= 25 && array_length(_parts) > 1)
    {
        var _p = new __UmpBitReader(_parts[1]);
        var _list = [];
        repeat (8) array_push(_list, _p.number(2));
        if (_p.ok) _d.fields.sensitive_data_processing = _list;
    }
    // 1 = opted out, 2 = did not opt out, 0 = not applicable
    var _keys = ["sale_opt_out", "sharing_opt_out", "targeted_advertising_opt_out"];
    for (var _i = 0; _i < 3; _i++)
    {
        var _v = _d.fields[$ _keys[_i]];
        if (is_undefined(_v)) continue;
        if (_v == 1) _d.opted_out = UmpAnswer.Yes;
        else if (_v == 2 && _d.opted_out == UmpAnswer.Unknown) _d.opted_out = UmpAnswer.No;
    }
    if (_d.gpc == UmpAnswer.Yes) _d.opted_out = UmpAnswer.Yes;
    return _d;
}

/// @desc Reads a GPP string (IABGPP_HDR_GppString): the US sections with their fields, other sections as text.
/// @param {String} _gpp_string
/// @returns {Struct} valid, error, sections (array of { section_id, section_name, text, decoded, section_version, fields,
/// gpc, opted_out }), us_opted_out (UmpAnswer over all US sections)
function ump_gpp_decode(_gpp_string)
{
    var _d = { valid: false, error: "", sections: [], us_opted_out: UmpAnswer.Unknown };
    if (!is_string(_gpp_string) || _gpp_string == "") { _d.error = "empty"; return _d; }
    var _parts = string_split(_gpp_string, "~");
    var _r = new __UmpBitReader(_parts[0]);
    var _kind = _r.number(6);
    var _version = _r.number(6);
    if (!_r.ok || _kind != 3) { _d.error = "not a GPP string"; return _d; }
    if (_version != 1) { _d.error = $"version {_version} (this reads version 1)"; return _d; }
    var _ids = [];
    var _last = 0;
    var _entries = _r.number(12);
    for (var _i = 0; _i < _entries && _r.ok; _i++)
    {
        var _is_range = _r.bit();
        var _first = _last + _r.fibonacci(); // each number is the distance from the one before
        _last = (_is_range == 1) ? _first + _r.fibonacci() : _first;
        if (_last > 10000) { _r.ok = false; break; }
        for (var _v = _first; _v <= _last; _v++) array_push(_ids, _v);
    }
    if (!_r.ok) { _d.error = "the header is broken"; return _d; }
    if (array_length(_ids) != array_length(_parts) - 1) { _d.error = "the header and the sections don't match"; return _d; }
    for (var _i = 0; _i < array_length(_ids); _i++)
    {
        var _section = __ump_gpp_section(_ids[_i], _parts[_i + 1]);
        array_push(_d.sections, _section);
        if (_section.opted_out == UmpAnswer.Yes) _d.us_opted_out = UmpAnswer.Yes;
        else if (_section.opted_out == UmpAnswer.No && _d.us_opted_out == UmpAnswer.Unknown) _d.us_opted_out = UmpAnswer.No;
    }
    _d.valid = true;
    return _d;
}
