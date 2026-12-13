// SteamControllerNaming.mm — vendorName for the Steam virtual gamepad
// SPDX-License-Identifier: GPL-3.0+

#import "SteamControllerNaming.h"
#import <objc/runtime.h>

static IMP s_originalVendorName = nil;
static BOOL s_claimNext = NO;
static NSLock *s_lock;
static NSHashTable<GCController *> *s_claimed;

static NSString *SteamControllerVendorName(GCController *controller)
{
    [s_lock lock];
    const BOOL claimed = s_claimNext || [s_claimed containsObject:controller];
    [s_lock unlock];
    if (claimed)
        return @"Steam Controller";

    NSString *(*original)(id, SEL) = (NSString *(*)(id, SEL))s_originalVendorName;
    return original(controller, @selector(vendorName));
}

@implementation SteamControllerNaming

+ (void)install
{
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        s_lock = [[NSLock alloc] init];
        s_claimed = (NSHashTable<GCController *> *)[NSHashTable weakObjectsHashTable];
        Method method = class_getInstanceMethod([GCController class], @selector(vendorName));
        if (!method)
            return;
        s_originalVendorName = method_getImplementation(method);
        id block = ^NSString *(GCController *controller) {
            return SteamControllerVendorName(controller);
        };
        method_setImplementation(method, imp_implementationWithBlock(block));
    });
}

+ (void)beginClaim
{
    [s_lock lock];
    s_claimNext = YES;
    [s_lock unlock];
}

+ (void)endClaim
{
    [s_lock lock];
    s_claimNext = NO;
    [s_lock unlock];
}

+ (void)claimController:(GCController *)controller
{
    [s_lock lock];
    if (controller)
        [s_claimed addObject:controller];
    s_claimNext = NO;
    [s_lock unlock];

    if (!controller)
        return;
    SEL setter = NSSelectorFromString(@"setVendorName:");
    if ([controller respondsToSelector:setter]) {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Warc-performSelector-leaks"
        [controller performSelector:setter withObject:@"Steam Controller"];
#pragma clang diagnostic pop
    }
}

+ (void)releaseController:(GCController *)controller
{
    if (!controller)
        return;
    [s_lock lock];
    [s_claimed removeObject:controller];
    [s_lock unlock];
}

@end
