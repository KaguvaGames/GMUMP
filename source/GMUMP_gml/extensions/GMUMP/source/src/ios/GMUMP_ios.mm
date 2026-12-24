// GMUMP on iOS: Google's UMP SDK 3.1.0 (the pod GoogleUserMessagingPlatform). The contract is in spec.gmidl.
// The SDK wants the main thread and answers on it. GMFunction::call only queues the call: the game gets it in its next
// frame.

#import "GMUMP_ios.h"

#import <UIKit/UIKit.h>
#import <UserMessagingPlatform/UserMessagingPlatform.h>

#include <string>

using gm::wire::GMFunction;

namespace
{
    // UmpError of the script GMUMP_functions
    enum : int {
        kOk = 0, kInternal = 1, kNetwork = 2, kTimeout = 4, kInvalidAppId = 5, kMisconfigured = 6, kFormUsed = 7,
        kFormUnavailable = 8, kNoViewController = 9, kSdkError = -100
    };

    std::string toStd(NSString* s)
    {
        const char* c = s.UTF8String;
        return c ? std::string(c) : std::string();
    }

    NSString* toNS(std::string_view s)
    {
        NSString* r = [[NSString alloc] initWithBytes:s.data() length:s.size() encoding:NSUTF8StringEncoding];
        return r ? r : @"";
    }

    void answer(const GMFunction& callback, int code, NSInteger sdkCode, NSString* message)
    {
        if (callback) callback.call(static_cast<double>(code), static_cast<double>(sdkCode), toStd(message));
    }

    void answer(const GMFunction& callback, NSError* error)
    {
        if (!error) { answer(callback, kOk, 0, @""); return; }
        int code = kSdkError;
        if ([error.domain isEqualToString:UMPErrorDomain])
        {
            switch (error.code)
            {
                case UMPRequestErrorCodeInternal:
                case UMPFormErrorCodeInternal: code = kInternal; break;
                case UMPRequestErrorCodeInvalidAppID: code = kInvalidAppId; break;
                case UMPRequestErrorCodeNetwork: code = kNetwork; break;
                case UMPRequestErrorCodeMisconfiguration: code = kMisconfigured; break;
                case UMPFormErrorCodeAlreadyUsed: code = kFormUsed; break;
                case UMPFormErrorCodeUnavailable: code = kFormUnavailable; break;
                case UMPFormErrorCodeTimeout: code = kTimeout; break;
                case UMPFormErrorCodeInvalidViewController: code = kNoViewController; break;
                default: break;
            }
        }
        answer(callback, code, error.code, error.localizedDescription);
    }

    void onMain(dispatch_block_t work)
    {
        if (NSThread.isMainThread) work();
        else dispatch_async(dispatch_get_main_queue(), work);
    }

    // A value the SDK only gives on the main thread
    template <typename F> auto fromMain(F f) -> decltype(f())
    {
        if (NSThread.isMainThread) return f();
        __block decltype(f()) result{};
        dispatch_sync(dispatch_get_main_queue(), ^{ result = f(); });
        return result;
    }
}

@implementation GMUMP
{
    UMPConsentForm* _form;
}

- (void)__ump_sdk_request_update:(std::string_view)app_id under_age:(bool)under_age geography:(std::int32_t)geography
                    test_devices:(std::string_view)test_devices force_testing:(bool)force_testing
                         sync_id:(std::string_view)sync_id callback:(GMFunction)callback
{
    // app_id: the iOS SDK only reads GADApplicationIdentifier of Info.plist. force_testing: Android only (a simulator
    // is always a test device).
    (void)app_id;
    (void)force_testing;
    NSString* devices = toNS(test_devices);
    NSString* sync = toNS(sync_id);
    onMain(^{
        UMPRequestParameters* params = [[UMPRequestParameters alloc] init];
        params.tagForUnderAgeOfConsent = under_age;
        if (sync.length) params.consentSyncID = sync;
        if (geography != 0 || devices.length)
        {
            NSMutableArray<NSString*>* ids = [NSMutableArray array];
            for (NSString* part in [devices componentsSeparatedByString:@","])
            {
                NSString* t = [part stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
                if (t.length) [ids addObject:t];
            }
            UMPDebugSettings* debug = [[UMPDebugSettings alloc] init];
            debug.geography = static_cast<UMPDebugGeography>(geography);
            debug.testDeviceIdentifiers = ids;
            params.debugSettings = debug;
        }
        [UMPConsentInformation.sharedInstance requestConsentInfoUpdateWithParameters:params
                                                                   completionHandler:^(NSError* error) { answer(callback, error); }];
    });
}

- (void)__ump_sdk_load_form:(GMFunction)callback
{
    onMain(^{
        [UMPConsentForm loadWithCompletionHandler:^(UMPConsentForm* form, NSError* error) {
            if (form) self->_form = form;
            answer(callback, error);
        }];
    });
}

- (void)__ump_sdk_show_form:(GMFunction)callback
{
    onMain(^{
        UMPConsentForm* form = self->_form;
        self->_form = nil; // a form can be shown once
        if (!form) { answer(callback, kFormUnavailable, 0, @"No form is loaded: call ump_load_form first"); return; }
        [form presentFromViewController:nil completionHandler:^(NSError* error) { answer(callback, error); }];
    });
}

- (void)__ump_sdk_load_and_show_if_required:(GMFunction)callback
{
    onMain(^{
        [UMPConsentForm loadAndPresentIfRequiredFromViewController:nil completionHandler:^(NSError* error) { answer(callback, error); }];
    });
}

- (void)__ump_sdk_show_privacy_options:(GMFunction)callback
{
    onMain(^{
        [UMPConsentForm presentPrivacyOptionsFormFromViewController:nil completionHandler:^(NSError* error) { answer(callback, error); }];
    });
}

// UmpConsentStatus has Android's numbers: "required" and "not required" are the other way round here
- (std::int32_t)__ump_sdk_consent_status
{
    switch (fromMain([] { return UMPConsentInformation.sharedInstance.consentStatus; }))
    {
        case UMPConsentStatusNotRequired: return 1;
        case UMPConsentStatusRequired: return 2;
        case UMPConsentStatusObtained: return 3;
        default: return 0;
    }
}

- (std::int32_t)__ump_sdk_privacy_options_status
{
    switch (fromMain([] { return UMPConsentInformation.sharedInstance.privacyOptionsRequirementStatus; }))
    {
        case UMPPrivacyOptionsRequirementStatusNotRequired: return 1;
        case UMPPrivacyOptionsRequirementStatusRequired: return 2;
        default: return 0;
    }
}

- (bool)__ump_sdk_can_request_ads
{
    return fromMain([] { return static_cast<bool>(UMPConsentInformation.sharedInstance.canRequestAds); });
}

- (bool)__ump_sdk_is_form_available
{
    return fromMain([] { return UMPConsentInformation.sharedInstance.formStatus == UMPFormStatusAvailable; });
}

- (void)__ump_sdk_reset
{
    onMain(^{
        self->_form = nil;
        [UMPConsentInformation.sharedInstance reset];
    });
}

- (std::string)__ump_sdk_version { return toStd(UMPVersionString); }

// Google's iOS SDK names a device by its identifierForVendor, as it is (it prints the same one in Xcode's console)
- (std::string)__ump_sdk_test_device_id
{
    NSString* vendor = UIDevice.currentDevice.identifierForVendor.UUIDString;
    return vendor.length ? toStd(vendor) : std::string();
}

- (std::string)__ump_sdk_iab_values
{
    NSMutableDictionary* out = [NSMutableDictionary dictionary];
    NSDictionary<NSString*, id>* all = [NSUserDefaults.standardUserDefaults dictionaryRepresentation];
    for (NSString* k in all)
    {
        if (![k hasPrefix:@"IABTCF_"] && ![k hasPrefix:@"IABGPP_"] && ![k hasPrefix:@"IABUSPrivacy_"]) continue;
        id v = all[k];
        if ([v isKindOfClass:NSString.class] || [v isKindOfClass:NSNumber.class]) out[k] = v;
    }
    NSData* json = [NSJSONSerialization dataWithJSONObject:out options:0 error:nil];
    return json ? std::string(static_cast<const char*>(json.bytes), json.length) : std::string("{}");
}

@end
