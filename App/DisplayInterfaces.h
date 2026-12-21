#import <CoreGraphics/CoreGraphics.h>
#import <IOKit/IOKitLib.h>

CFDictionaryRef _Nullable CoreDisplay_DisplayCreateInfoDictionary(
    CGDirectDisplayID displayID
) CF_RETURNS_RETAINED;

CFTypeRef _Nullable IOAVServiceCreateWithService(
    CFAllocatorRef _Nullable allocator,
    io_service_t service
) CF_RETURNS_RETAINED;

IOReturn IOAVServiceReadI2C(
    CFTypeRef _Nonnull service,
    uint32_t chipAddress,
    uint32_t offset,
    void *_Nonnull bytes,
    uint32_t length
);

IOReturn IOAVServiceWriteI2C(
    CFTypeRef _Nonnull service,
    uint32_t chipAddress,
    uint32_t offset,
    void *_Nonnull bytes,
    uint32_t length
);
