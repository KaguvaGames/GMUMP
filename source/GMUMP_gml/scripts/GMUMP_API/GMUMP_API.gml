// ##### extgen :: Auto-generated file do not edit!! #####

// #####################################################################
// # Macros
// #####################################################################

// #####################################################################
// # Enums
// #####################################################################

// #####################################################################
// # Constructors
// #####################################################################

// #####################################################################
// # Codecs
// #####################################################################

// #####################################################################
// # Functions
// #####################################################################

/**
 * @param {String} _app_id
 * @param {Bool} _under_age
 * @param {Real} _geography
 * @param {String} _test_devices
 * @param {Bool} _force_testing
 * @param {String} _sync_id
 * @param {Function} _callback
 */
function __ump_sdk_request_update(_app_id, _under_age, _geography, _test_devices, _force_testing, _sync_id, _callback)
{
    var __available__ = __GMUMP_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMUMP_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _app_id, type: String
    if (!is_string(_app_id)) show_error($"{_GMFUNCTION_} :: _app_id expected string", true);
    buffer_write(__args_buffer__, buffer_u32, string_byte_length(_app_id));
    buffer_write(__args_buffer__, buffer_string, _app_id);

    // param: _under_age, type: Bool
    if (!is_bool(_under_age)) show_error($"{_GMFUNCTION_} :: _under_age expected bool", true);
    buffer_write(__args_buffer__, buffer_bool, _under_age);

    // param: _geography, type: Int32
    if (!is_numeric(_geography)) show_error($"{_GMFUNCTION_} :: _geography expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _geography);

    // param: _test_devices, type: String
    if (!is_string(_test_devices)) show_error($"{_GMFUNCTION_} :: _test_devices expected string", true);
    buffer_write(__args_buffer__, buffer_u32, string_byte_length(_test_devices));
    buffer_write(__args_buffer__, buffer_string, _test_devices);

    // param: _force_testing, type: Bool
    if (!is_bool(_force_testing)) show_error($"{_GMFUNCTION_} :: _force_testing expected bool", true);
    buffer_write(__args_buffer__, buffer_bool, _force_testing);

    // param: _sync_id, type: String
    if (!is_string(_sync_id)) show_error($"{_GMFUNCTION_} :: _sync_id expected string", true);
    buffer_write(__args_buffer__, buffer_u32, string_byte_length(_sync_id));
    buffer_write(__args_buffer__, buffer_string, _sync_id);

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    var __return_value__ = ____ump_sdk_request_update(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Function} _callback
 */
function __ump_sdk_load_form(_callback)
{
    var __available__ = __GMUMP_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMUMP_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    var __return_value__ = ____ump_sdk_load_form(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Function} _callback
 */
function __ump_sdk_show_form(_callback)
{
    var __available__ = __GMUMP_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMUMP_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    var __return_value__ = ____ump_sdk_show_form(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Function} _callback
 */
function __ump_sdk_load_and_show_if_required(_callback)
{
    var __available__ = __GMUMP_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMUMP_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    var __return_value__ = ____ump_sdk_load_and_show_if_required(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Function} _callback
 */
function __ump_sdk_show_privacy_options(_callback)
{
    var __available__ = __GMUMP_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMUMP_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    var __return_value__ = ____ump_sdk_show_privacy_options(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function __ump_sdk_consent_status (no wrapper is required)


// Skipping function __ump_sdk_privacy_options_status (no wrapper is required)


// Skipping function __ump_sdk_can_request_ads (no wrapper is required)


// Skipping function __ump_sdk_is_form_available (no wrapper is required)


// Skipping function __ump_sdk_reset (no wrapper is required)


// Skipping function __ump_sdk_version (no wrapper is required)


// Skipping function __ump_sdk_test_device_id (no wrapper is required)


// Skipping function __ump_sdk_iab_values (no wrapper is required)


/// @ignore
function __GMUMP_get_decoders()
{
    static __decoders__ = [];
    return __decoders__;
}
/// @ignore
function __GMUMP_get_dispatcher()
{
    static __dispatcher__ = new __GMNativeFunctionDispatcher(__GMUMP_invocation_handler, __GMUMP_get_decoders());
    return __dispatcher__;
}
/// @ignore
function __GMUMP_is_available()
{
    static __available__ = extension_exists("GMUMP");
    return __available__;
}
// #####################################################################
// # Exports
// #####################################################################

#export __ump_sdk_request_update, __ump_sdk_load_form, __ump_sdk_show_form, __ump_sdk_load_and_show_if_required, __ump_sdk_show_privacy_options
