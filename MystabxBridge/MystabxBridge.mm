#import "MystabxBridge.h"

#include "mystabx_abi.hpp"

@implementation MystabxBridge

+ (NSString *)coreVersion {
  const char* version = mystabx_core_version();
  if (version == nullptr) {
    return @"unknown";
  }
  return [NSString stringWithUTF8String:version];
}

+ (NSString *)catalogSmokeWithRoot:(NSString *)root {
  const char* cRoot = root != nil ? root.UTF8String : ".";
  char* raw = mystabx_catalog_smoke(cRoot);
  if (raw == nullptr) {
    return @"catalog smoke failed";
  }
  NSString* result = [NSString stringWithUTF8String:raw];
  mystabx_string_free(raw);
  return result ?: @"catalog smoke empty";
}

@end
