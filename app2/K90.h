#import <Foundation/Foundation.h>

@interface K90 : NSObject

+ (instancetype)shared;

- (NSDictionary *)request:(NSString *)command timeout:(NSTimeInterval)timeout;
- (BOOL)daemonAlive;

- (NSArray *)tweaks;
- (NSArray *)apps;
- (NSArray *)logNames;
- (NSString *)contentOfLog:(NSString *)name;
- (NSString *)iconPathForAppAtPath:(NSString *)appPath;

@end
