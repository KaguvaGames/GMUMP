// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName};
import ${YYAndroidPackageName}.GMExtWire.GMFunction;
import ${YYAndroidPackageName}.GMExtWire.GMValue;

public interface GMUMPInterface {
    public void __ump_sdk_request_update(String app_id, boolean under_age, int geography, String test_devices, boolean force_testing, String sync_id, GMFunction callback);
    public void __ump_sdk_load_form(GMFunction callback);
    public void __ump_sdk_show_form(GMFunction callback);
    public void __ump_sdk_load_and_show_if_required(GMFunction callback);
    public void __ump_sdk_show_privacy_options(GMFunction callback);
    public int __ump_sdk_consent_status();
    public int __ump_sdk_privacy_options_status();
    public boolean __ump_sdk_can_request_ads();
    public boolean __ump_sdk_is_form_available();
    public void __ump_sdk_reset();
    public String __ump_sdk_version();
    public String __ump_sdk_test_device_id();
    public String __ump_sdk_iab_values();
}