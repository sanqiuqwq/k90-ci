//
//  DOEnvironmentManager.h
//  Dopamine (HackiOS port)
//
//  Minimal stand-in for Dopamine's environment manager, backed by the
//  annibaled root channel instead of libjailbreak.
//

#import <Foundation/Foundation.h>

@interface DOEnvironmentManager : NSObject

+ (instancetype)sharedManager;

- (BOOL)isJailbroken;
- (BOOL)isSupported;
- (NSString *)versionSupportString;

- (void)respring;
- (void)rebootUserspace;

@end
