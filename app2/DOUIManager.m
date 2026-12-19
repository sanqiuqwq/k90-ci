//
//  DOUIManager.m
//  Dopamine (HackiOS port)
//

#import "DOUIManager.h"

@implementation DOUIManager {
    NSDictionary *_strings;
}

+ (instancetype)sharedInstance
{
    static DOUIManager *sharedInstance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedInstance = [[DOUIManager alloc] init];
    });
    return sharedInstance;
}

- (NSString *)localizedString:(NSString *)key
{
    if (!_strings) {
        NSString *path = [[NSBundle mainBundle] pathForResource:@"en" ofType:@"strings"];
        if (path)
            _strings = [NSDictionary dictionaryWithContentsOfFile:path];
        if (!_strings)
            _strings = @{};
    }
    NSString *value = _strings[key];
    return value ?: key;
}

- (void)sendLog:(NSString *)message debug:(BOOL)debug
{
    NSString *path = @"/var/jb/var/tmp/dopamine.log";
    NSString *line = [NSString stringWithFormat:@"[%@] %@\n", [NSDate date], message ?: @""];
    NSFileHandle *handle = [NSFileHandle fileHandleForWritingAtPath:path];
    if (!handle) {
        [line writeToFile:path atomically:YES encoding:NSUTF8StringEncoding error:NULL];
        return;
    }
    [handle seekToEndOfFile];
    [handle writeData:[line dataUsingEncoding:NSUTF8StringEncoding]];
    [handle closeFile];
}

@end
