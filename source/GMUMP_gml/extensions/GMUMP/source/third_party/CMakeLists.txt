cmake_minimum_required(VERSION 3.18)

# third_party: Google's UMP SDK for iOS (UserMessagingPlatform.xcframework, 3.1.0). It is Google's and is not in this
# repository: tools/mac/fetch_ump_ios.sh downloads it from dl.google.com and checks the checksum of Google's Swift
# package. Only its headers are used here; a game gets the SDK itself from the pod GoogleUserMessagingPlatform.
# Android: no native code (Java; the SDK comes from Gradle).

add_library(ext_third_party INTERFACE)
# no paths of the machine that compiled it inside the library
target_compile_options(ext_third_party INTERFACE "-ffile-prefix-map=${CMAKE_SOURCE_DIR}=GMUMP")

if(APPLE AND (CMAKE_OSX_SYSROOT MATCHES "iphone"))
  set(UMP_SLICE "${CMAKE_CURRENT_LIST_DIR}/ump_ios/UserMessagingPlatform.xcframework/ios-arm64_x86_64-simulator")
  if(NOT EXISTS "${UMP_SLICE}/UserMessagingPlatform.framework/Headers/UserMessagingPlatform.h")
    message(FATAL_ERROR "[third_party] Google's UMP SDK not found in ${UMP_SLICE} (run tools/mac/fetch_ump_ios.sh)")
  endif()
  target_compile_options(ext_third_party INTERFACE "-F${UMP_SLICE}")
endif()

set(EXT_TP_RUNTIME_DLLS "" PARENT_SCOPE)
