// ##### extgen :: Auto-generated file do not edit!! #####

#pragma once
#import <Foundation/Foundation.h>

#include <cstdint>
#include <string_view>
#include <vector>
#include <array>
#include <optional>
#include "core/GMExtWire.h"

namespace gm_consts
{
}


namespace gm_enums
{
}


namespace gm_structs
{

}

namespace gm::wire::codec
{
}

namespace gm::wire::details
{
}

@protocol GMUMPInterface <NSObject>
- (void)__ump_sdk_request_update:(std::string_view)app_id under_age:(bool)under_age geography:(std::int32_t)geography test_devices:(std::string_view)test_devices force_testing:(bool)force_testing sync_id:(std::string_view)sync_id callback:(gm::wire::GMFunction)callback;
- (void)__ump_sdk_load_form:(gm::wire::GMFunction)callback;
- (void)__ump_sdk_show_form:(gm::wire::GMFunction)callback;
- (void)__ump_sdk_load_and_show_if_required:(gm::wire::GMFunction)callback;
- (void)__ump_sdk_show_privacy_options:(gm::wire::GMFunction)callback;
- (std::int32_t)__ump_sdk_consent_status;
- (std::int32_t)__ump_sdk_privacy_options_status;
- (bool)__ump_sdk_can_request_ads;
- (bool)__ump_sdk_is_form_available;
- (void)__ump_sdk_reset;
- (std::string)__ump_sdk_version;
- (std::string)__ump_sdk_test_device_id;
- (std::string)__ump_sdk_iab_values;
@end


@interface GMUMPInternal : NSObject
- (double)__EXT_NATIVE____ump_sdk_request_update:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE____ump_sdk_load_form:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE____ump_sdk_show_form:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE____ump_sdk_load_and_show_if_required:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE____ump_sdk_show_privacy_options:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE____ump_sdk_consent_status;
- (double)__EXT_NATIVE____ump_sdk_privacy_options_status;
- (double)__EXT_NATIVE____ump_sdk_can_request_ads;
- (double)__EXT_NATIVE____ump_sdk_is_form_available;
- (double)__EXT_NATIVE____ump_sdk_reset;
- (char*)__EXT_NATIVE____ump_sdk_version;
- (char*)__EXT_NATIVE____ump_sdk_test_device_id;
- (char*)__EXT_NATIVE____ump_sdk_iab_values;
- (double)__EXT_NATIVE__GMUMP_invocation_handler:(char*)__ret_buffer arg1:(double)__ret_buffer_length;
@end


