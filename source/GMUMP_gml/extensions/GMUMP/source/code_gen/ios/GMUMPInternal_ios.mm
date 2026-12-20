// ##### extgen :: Auto-generated file do not edit!! #####

#import <objc/runtime.h>
#import "core/GMExtUtils.h"
#import "GMUMPInternal_ios.h"


extern "C" const char* extOptGetString(char* _ext, char* _opt);

// Adapter: matches const signature expected by the C++ API
static const char* ExtOptGetString(const char* ext, const char* opt)
{
    return extOptGetString(const_cast<char*>(ext), const_cast<char*>(opt));
}

extern "C" const char* extGetVersion(char* _ext);

// Adapter: matches const signature expected by the C++ API
static const char* ExtGetVersion(const char* ext)
{
    return extGetVersion(const_cast<char*>(ext));
}

static BOOL GMIsSubclassOf(Class cls, Class base)
{
    for (Class c = cls; c != Nil; c = class_getSuperclass(c)) {
        if (c == base) return YES;
    }
    return NO;
}

static void GMInjectSelectorsIntoSubclass(Class subclass, Class base)
{
    // Build set of methods already defined on subclass
    unsigned subCount = 0;
    Method *subList = class_copyMethodList(subclass, &subCount);

    CFMutableSetRef owned = CFSetCreateMutable(kCFAllocatorDefault, 0, NULL);
    for (unsigned i = 0; i < subCount; ++i) {
        CFSetAddValue(owned, method_getName(subList[i]));
    }

    // Walk base class methods
    unsigned baseCount = 0;
    Method *baseList = class_copyMethodList(base, &baseCount);

    for (unsigned i = 0; i < baseCount; ++i) {
        SEL sel = method_getName(baseList[i]);
        const char *name = sel_getName(sel);

        // Only inject extension selectors (methods prefixed with __EXT_NATIVE__)
        if (!name || strncmp(name, "__EXT_NATIVE__", 13) != 0) continue;

        // Add only if subclass doesn't already have it
        if (!CFSetContainsValue(owned, sel)) {
            IMP imp = method_getImplementation(baseList[i]);
            const char *types = method_getTypeEncoding(baseList[i]);
            if (class_addMethod(subclass, sel, imp, types)) {
                CFSetAddValue(owned, sel);
            }
        }
    }

    if (subList) free(subList);
    if (baseList) free(baseList);
    if (owned) CFRelease(owned);
}

@interface GMUMPInternal ()
{
    gm::runtime::DispatchQueue __dispatch_queue;
    id<GMUMPInterface> __impl;
}@end


@implementation GMUMPInternal

+ (void)load
{
    // Find all loaded classes
    int num = objc_getClassList(NULL, 0);
    if (num <= 0) return;

    Class *classes = (Class *)malloc(sizeof(Class) * (unsigned)num);
    num = objc_getClassList(classes, num);

    Class base = [GMUMPInternal class];

    for (int i = 0; i < num; ++i) {
        Class cls = classes[i];
        if (cls == base) continue;

        // We only care about direct or indirect subclasses
        if (GMIsSubclassOf(cls, base)) {
            GMInjectSelectorsIntoSubclass(cls, base);
        }
    }

    free(classes);

    gm::details::GMRTRunnerInterface ri{};
    ri.ExtOptGetString = &ExtOptGetString;
    ri.ExtGetVersion = &ExtGetVersion;
    GMExtensionInitialise(&ri, sizeof(ri));
}

- (instancetype)init
{
    self = [super init];
    if (self)
    {
        __impl = (id<GMUMPInterface>)self;
    }
    return self;
}
- (double)__EXT_NATIVE____ump_sdk_request_update:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: app_id, type: String
    std::string_view app_id = gm::wire::codec::readValue<std::string_view>(__br);

    // field: under_age, type: Bool
    bool under_age = gm::wire::codec::readValue<bool>(__br);

    // field: geography, type: Int32
    std::int32_t geography = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: test_devices, type: String
    std::string_view test_devices = gm::wire::codec::readValue<std::string_view>(__br);

    // field: force_testing, type: Bool
    bool force_testing = gm::wire::codec::readValue<bool>(__br);

    // field: sync_id, type: String
    std::string_view sync_id = gm::wire::codec::readValue<std::string_view>(__br);

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    [__impl __ump_sdk_request_update:app_id under_age:under_age geography:geography test_devices:test_devices force_testing:force_testing sync_id:sync_id callback:callback];

    return 0;
}

- (double)__EXT_NATIVE____ump_sdk_load_form:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    [__impl __ump_sdk_load_form:callback];

    return 0;
}

- (double)__EXT_NATIVE____ump_sdk_show_form:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    [__impl __ump_sdk_show_form:callback];

    return 0;
}

- (double)__EXT_NATIVE____ump_sdk_load_and_show_if_required:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    [__impl __ump_sdk_load_and_show_if_required:callback];

    return 0;
}

- (double)__EXT_NATIVE____ump_sdk_show_privacy_options:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    [__impl __ump_sdk_show_privacy_options:callback];

    return 0;
}

- (double)__EXT_NATIVE____ump_sdk_consent_status
{
    std::int32_t __result = [__impl __ump_sdk_consent_status];

    return static_cast<double>(__result);
}

- (double)__EXT_NATIVE____ump_sdk_privacy_options_status
{
    std::int32_t __result = [__impl __ump_sdk_privacy_options_status];

    return static_cast<double>(__result);
}

- (double)__EXT_NATIVE____ump_sdk_can_request_ads
{
    bool __result = [__impl __ump_sdk_can_request_ads];

    return static_cast<double>(__result);
}

- (double)__EXT_NATIVE____ump_sdk_is_form_available
{
    bool __result = [__impl __ump_sdk_is_form_available];

    return static_cast<double>(__result);
}

- (double)__EXT_NATIVE____ump_sdk_reset
{
    [__impl __ump_sdk_reset];

    return 0;
}

- (char*)__EXT_NATIVE____ump_sdk_version
{
    static std::string __result;
    __result = [__impl __ump_sdk_version];

    return (char*)__result.c_str();
}

- (char*)__EXT_NATIVE____ump_sdk_test_device_id
{
    static std::string __result;
    __result = [__impl __ump_sdk_test_device_id];

    return (char*)__result.c_str();
}

- (char*)__EXT_NATIVE____ump_sdk_iab_values
{
    static std::string __result;
    __result = [__impl __ump_sdk_iab_values];

    return (char*)__result.c_str();
}

// Internal function used for fetching dispatched function calls to GML
- (double)__EXT_NATIVE__GMUMP_invocation_handler:(char*)__ret_buffer arg1:(double)__ret_buffer_length
{
    gm::byteio::BufferWriter __bw{ __ret_buffer, static_cast<size_t>(__ret_buffer_length) };
    return __dispatch_queue.fetch(__bw);
}

@end

