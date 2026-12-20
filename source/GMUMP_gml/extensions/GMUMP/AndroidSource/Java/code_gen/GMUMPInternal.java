// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName};

import java.nio.ByteBuffer;
import java.util.*;
import ${YYAndroidPackageName}.GMExtWire;
import ${YYAndroidPackageName}.GMExtWire.GMFunction;
import ${YYAndroidPackageName}.GMExtWire.GMValue;

public abstract class GMUMPInternal extends RunnerSocial implements GMUMPInterface {

    private final GMExtWire.DispatchQueue __dispatch_queue = new GMExtWire.DispatchQueue();
    public double __EXT_NATIVE__GMUMP_invocation_handler(ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __dispatch_queue.fetch(__ret_buffer);
    }

    public double __EXT_NATIVE____ump_sdk_request_update(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: app_id, type: String
        String app_id = GMExtWire.readString(__arg_buffer);

        // field: under_age, type: Bool
        boolean under_age = GMExtWire.readBool(__arg_buffer);

        // field: geography, type: Int32
        int geography = GMExtWire.readI32(__arg_buffer);

        // field: test_devices, type: String
        String test_devices = GMExtWire.readString(__arg_buffer);

        // field: force_testing, type: Bool
        boolean force_testing = GMExtWire.readBool(__arg_buffer);

        // field: sync_id, type: String
        String sync_id = GMExtWire.readString(__arg_buffer);

        // field: callback, type: Function
        GMFunction callback = GMExtWire.readGMFunction(__arg_buffer, __dispatch_queue);

        __ump_sdk_request_update(app_id, under_age, geography, test_devices, force_testing, sync_id, callback);
        return 0;
    }

    public double __EXT_NATIVE____ump_sdk_load_form(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: callback, type: Function
        GMFunction callback = GMExtWire.readGMFunction(__arg_buffer, __dispatch_queue);

        __ump_sdk_load_form(callback);
        return 0;
    }

    public double __EXT_NATIVE____ump_sdk_show_form(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: callback, type: Function
        GMFunction callback = GMExtWire.readGMFunction(__arg_buffer, __dispatch_queue);

        __ump_sdk_show_form(callback);
        return 0;
    }

    public double __EXT_NATIVE____ump_sdk_load_and_show_if_required(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: callback, type: Function
        GMFunction callback = GMExtWire.readGMFunction(__arg_buffer, __dispatch_queue);

        __ump_sdk_load_and_show_if_required(callback);
        return 0;
    }

    public double __EXT_NATIVE____ump_sdk_show_privacy_options(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: callback, type: Function
        GMFunction callback = GMExtWire.readGMFunction(__arg_buffer, __dispatch_queue);

        __ump_sdk_show_privacy_options(callback);
        return 0;
    }

    public double __EXT_NATIVE____ump_sdk_consent_status()
    {
        int __result = __ump_sdk_consent_status();
        return (double)__result;
    }

    public double __EXT_NATIVE____ump_sdk_privacy_options_status()
    {
        int __result = __ump_sdk_privacy_options_status();
        return (double)__result;
    }

    public double __EXT_NATIVE____ump_sdk_can_request_ads()
    {
        boolean __result = __ump_sdk_can_request_ads();
        return __result ? 1.0 : 0.0;
    }

    public double __EXT_NATIVE____ump_sdk_is_form_available()
    {
        boolean __result = __ump_sdk_is_form_available();
        return __result ? 1.0 : 0.0;
    }

    public double __EXT_NATIVE____ump_sdk_reset()
    {
        __ump_sdk_reset();
        return 0;
    }

    public String __EXT_NATIVE____ump_sdk_version()
    {
        String __result = __ump_sdk_version();
        return __result;
    }

    public String __EXT_NATIVE____ump_sdk_test_device_id()
    {
        String __result = __ump_sdk_test_device_id();
        return __result;
    }

    public String __EXT_NATIVE____ump_sdk_iab_values()
    {
        String __result = __ump_sdk_iab_values();
        return __result;
    }

}