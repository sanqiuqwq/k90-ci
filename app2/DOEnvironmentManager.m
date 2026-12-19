//
//  DOEnvironmentManager.m
//  Dopamine (HackiOS port)
//

#import "DOEnvironmentManager.h"
#import "K90.h"

static NSString *const kAnnibaledInbox = @"/var/jb/var/run/annibaled/inbox";

@implementation DOEnvironmentManager

+ (instancetype)sharedManager
{
    static DOEnvironmentManager *sharedManager = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedManager = [[DOEnvironmentManager alloc] init];
    });
    return sharedManager;
}

- (BOOL)isJailbroken
{
    return [[NSFileManager defaultManager] fileExistsAtPath:kAnnibaledInbox];
}

- (BOOL)isSupported
{
    return YES;
}

- (NSString *)versionSupportString
{
    return @"iOS 26.6.2 · HackiOS";
}

- (void)respring
{
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_HIGH, 0), ^{
        [[K90 shared] request:@"/var/jb/usr/bin/sbreload" timeout:30.0];
    });
}

- (void)rebootUserspace
{
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_HIGH, 0), ^{
        [[K90 shared] request:@"/var/jb/usr/bin/ldrestart" timeout:60.0];
    });
}

@end
