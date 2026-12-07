#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Thin ObjC façade over the C ABI / C++ core (for Swift AppKit).
@interface MystabxBridge : NSObject

+ (NSString *)coreVersion;
+ (NSString *)catalogSmokeWithRoot:(nullable NSString *)root;

@end

NS_ASSUME_NONNULL_END
