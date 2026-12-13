// SteamControllerNaming.h — the virtual Steam pad's display name
// SPDX-License-Identifier: GPL-3.0+

#import <Foundation/Foundation.h>
#import <GameController/GameController.h>

/// Makes one GCVirtualController report as "Steam Controller".
/// SDL copies vendorName once, when the controller is added, so the claim has
/// to be active before GCControllerDidConnect runs.
@interface SteamControllerNaming : NSObject
+ (void)install;
+ (void)beginClaim;
+ (void)endClaim;
+ (void)claimController:(nullable GCController *)controller;
+ (void)releaseController:(nullable GCController *)controller;
@end
