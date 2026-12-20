package ${YYAndroidPackageName};

import ${YYAndroidPackageName}.GMExtWire.GMFunction;

import android.app.Activity;
import android.content.Context;
import android.content.SharedPreferences;
import android.provider.Settings;
import android.util.Log;

import com.google.android.ump.ConsentDebugSettings;
import com.google.android.ump.ConsentForm;
import com.google.android.ump.ConsentInformation;
import com.google.android.ump.ConsentRequestParameters;
import com.google.android.ump.FormError;
import com.google.android.ump.UserMessagingPlatform;

import org.json.JSONException;
import org.json.JSONObject;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.Locale;
import java.util.Map;

// GMUMP on Android: Google's UMP SDK 4.0.0. The contract is in source/spec.gmidl. Every entry point runs on
// GameMaker's thread; the SDK wants Android's main thread and answers on it. GMFunction.call only queues the call:
// the game gets it on its own thread, in the next frame.
public class GMUMP extends GMUMPInternal {

    private static final String TAG = "GMUMP";
    private static final String SDK_VERSION = "4.0.0";

    // UmpError of the script GMUMP_functions
    private static final int OK = 0, INTERNAL = 1, NETWORK = 2, INVALID_OPERATION = 3, TIMEOUT = 4, FORM_UNAVAILABLE = 8,
        NO_ACTIVITY = -5, SDK_ERROR = -100;

    private ConsentForm loadedForm; // main thread only

    private interface Work { void run(Activity activity); }

    // ------------------------------------------------------------------------------------------------------- helpers

    private static void answer(GMFunction callback, int code, int sdkCode, String message) {
        if (callback != null) callback.call((double) code, (double) sdkCode, message == null ? "" : message);
    }

    private static void answer(GMFunction callback, FormError error) {
        if (error == null) { answer(callback, OK, 0, ""); return; }
        int code;
        switch (error.getErrorCode()) {
            case FormError.ErrorCode.INTERNAL_ERROR: code = INTERNAL; break;
            case FormError.ErrorCode.INTERNET_ERROR: code = NETWORK; break;
            case FormError.ErrorCode.INVALID_OPERATION: code = INVALID_OPERATION; break;
            case FormError.ErrorCode.TIME_OUT: code = TIMEOUT; break;
            default: code = SDK_ERROR;
        }
        answer(callback, code, error.getErrorCode(), error.getMessage());
    }

    // Runs `work` on Android's main thread. When it can't run, or throws before the SDK took the call, the callback
    // gets the reason.
    private static void onMainThread(final GMFunction callback, final Work work) {
        final Activity first = RunnerActivity.CurrentActivity;
        if (first == null) { answer(callback, NO_ACTIVITY, 0, "The game has no Android activity now"); return; }
        first.runOnUiThread(new Runnable() {
            @Override public void run() {
                Activity activity = RunnerActivity.CurrentActivity;
                if (activity == null || activity.isFinishing() || activity.isDestroyed()) {
                    answer(callback, NO_ACTIVITY, 0, "The game has no Android activity now");
                    return;
                }
                try {
                    work.run(activity);
                } catch (Throwable t) {
                    Log.e(TAG, "UMP call failed", t);
                    answer(callback, SDK_ERROR, 0, t.toString());
                }
            }
        });
    }

    private static Context context() {
        Activity activity = RunnerActivity.CurrentActivity;
        return activity == null ? null : activity.getApplicationContext();
    }

    private static ConsentInformation info() {
        Context c = context();
        return c == null ? null : UserMessagingPlatform.getConsentInformation(c);
    }

    // ------------------------------------------------------------------------------------------------------ requests

    @Override
    public void __ump_sdk_request_update(String app_id, boolean under_age, int geography, String test_devices,
            boolean force_testing, String sync_id, final GMFunction callback) {
        onMainThread(callback, activity -> {
            ConsentRequestParameters.Builder params = new ConsentRequestParameters.Builder()
                .setTagForUnderAgeOfConsent(under_age);
            if (!app_id.isEmpty()) params.setAdMobAppId(app_id);
            if (!sync_id.isEmpty()) params.setConsentSyncId(sync_id);
            if (geography != 0 || force_testing || !test_devices.isEmpty()) {
                ConsentDebugSettings.Builder debug = new ConsentDebugSettings.Builder(activity).setDebugGeography(geography);
                if (force_testing) debug.setForceTesting(true);
                for (String id : test_devices.split(",")) if (!id.trim().isEmpty()) debug.addTestDeviceHashedId(id.trim());
                params.setConsentDebugSettings(debug.build());
            }
            UserMessagingPlatform.getConsentInformation(activity).requestConsentInfoUpdate(activity, params.build(),
                () -> answer(callback, OK, 0, ""), error -> answer(callback, error));
        });
    }

    @Override
    public void __ump_sdk_load_form(final GMFunction callback) {
        onMainThread(callback, activity -> UserMessagingPlatform.loadConsentForm(activity,
            form -> { loadedForm = form; answer(callback, OK, 0, ""); }, error -> answer(callback, error)));
    }

    @Override
    public void __ump_sdk_show_form(final GMFunction callback) {
        onMainThread(callback, activity -> {
            ConsentForm form = loadedForm;
            loadedForm = null; // a form can be shown once
            if (form == null) { answer(callback, FORM_UNAVAILABLE, 0, "No form is loaded: call ump_load_form first"); return; }
            form.show(activity, error -> answer(callback, error));
        });
    }

    @Override
    public void __ump_sdk_load_and_show_if_required(final GMFunction callback) {
        onMainThread(callback, activity ->
            UserMessagingPlatform.loadAndShowConsentFormIfRequired(activity, error -> answer(callback, error)));
    }

    @Override
    public void __ump_sdk_show_privacy_options(final GMFunction callback) {
        onMainThread(callback, activity ->
            UserMessagingPlatform.showPrivacyOptionsForm(activity, error -> answer(callback, error)));
    }

    // -------------------------------------------------------------------------------------------------------- values

    @Override
    public int __ump_sdk_consent_status() {
        ConsentInformation i = info();
        return i == null ? 0 : i.getConsentStatus(); // UmpConsentStatus has Android's numbers
    }

    @Override
    public int __ump_sdk_privacy_options_status() {
        ConsentInformation i = info();
        if (i == null) return 0;
        switch (i.getPrivacyOptionsRequirementStatus()) {
            case NOT_REQUIRED: return 1;
            case REQUIRED: return 2;
            default: return 0;
        }
    }

    @Override
    public boolean __ump_sdk_can_request_ads() {
        ConsentInformation i = info();
        return i != null && i.canRequestAds();
    }

    @Override
    public boolean __ump_sdk_is_form_available() {
        ConsentInformation i = info();
        return i != null && i.isConsentFormAvailable();
    }

    @Override
    public void __ump_sdk_reset() {
        ConsentInformation i = info();
        if (i != null) i.reset();
        Activity activity = RunnerActivity.CurrentActivity;
        if (activity != null) activity.runOnUiThread(() -> loadedForm = null);
    }

    @Override
    public String __ump_sdk_version() { return SDK_VERSION; }

    // The SDK's id of a device is the MD5 of its ANDROID_ID, in capitals (it prints the same one in logcat)
    @Override
    public String __ump_sdk_test_device_id() {
        Context c = context();
        if (c == null) return "";
        try {
            String id = Settings.Secure.getString(c.getContentResolver(), Settings.Secure.ANDROID_ID);
            if (id == null) return "";
            StringBuilder hex = new StringBuilder();
            for (byte b : MessageDigest.getInstance("MD5").digest(id.getBytes(StandardCharsets.UTF_8)))
                hex.append(String.format(Locale.ROOT, "%02X", b & 0xff));
            return hex.toString();
        } catch (Exception e) {
            return "";
        }
    }

    @Override
    public String __ump_sdk_iab_values() {
        Context c = context();
        JSONObject out = new JSONObject();
        if (c == null) return "{}";
        // what PreferenceManager.getDefaultSharedPreferences opens
        SharedPreferences prefs = c.getSharedPreferences(c.getPackageName() + "_preferences", Context.MODE_PRIVATE);
        for (Map.Entry<String, ?> e : prefs.getAll().entrySet()) {
            String k = e.getKey();
            Object v = e.getValue();
            if (!k.startsWith("IABTCF_") && !k.startsWith("IABGPP_") && !k.startsWith("IABUSPrivacy_")) continue;
            if (!(v instanceof String) && !(v instanceof Number) && !(v instanceof Boolean)) continue;
            try { out.put(k, v); } catch (JSONException ignored) { }
        }
        return out.toString();
    }
}
