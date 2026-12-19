#import "K90.h"
#import <unistd.h>

static NSString *const kDaemonDir = @"/var/jb/var/run/annibaled";
static NSString *const kTweakDir = @"/var/jb/usr/lib/TweakInject";
static NSString *const kDisabledDir = @"/var/jb/usr/lib/TweakInject/.disabled";

@implementation K90

+ (instancetype)shared
{
    static K90 *shared = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        shared = [[K90 alloc] init];
    });
    return shared;
}

#pragma mark - privileged commands

- (NSDictionary *)request:(NSString *)command timeout:(NSTimeInterval)timeout
{
    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *ident = [[[NSUUID UUID].UUIDString stringByReplacingOccurrencesOfString:@"-" withString:@""] lowercaseString];
    NSString *inbox = [kDaemonDir stringByAppendingPathComponent:@"inbox"];
    NSString *outbox = [kDaemonDir stringByAppendingPathComponent:@"outbox"];
    NSString *reqPath = [inbox stringByAppendingPathComponent:[ident stringByAppendingString:@".req"]];
    NSString *outPath = [outbox stringByAppendingPathComponent:[ident stringByAppendingString:@".out"]];
    NSString *body = [@"sh\n" stringByAppendingString:[command stringByAppendingString:@"\n"]];

    NSError *error = nil;
    if (![body writeToFile:reqPath atomically:YES encoding:NSUTF8StringEncoding error:&error]) {
        return @{ @"status": @(-2),
                  @"out": @"",
                  @"err": error.localizedDescription ?: @"无法写入请求" };
    }

    NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:timeout];
    while ([[NSDate date] compare:deadline] == NSOrderedAscending) {
        if ([fm fileExistsAtPath:outPath]) {
            NSString *text = [NSString stringWithContentsOfFile:outPath encoding:NSUTF8StringEncoding error:NULL];
            [fm removeItemAtPath:outPath error:NULL];
            return [self parseReply:text ?: @""];
        }
        usleep(60000);
    }
    [fm removeItemAtPath:reqPath error:NULL];
    return @{ @"status": @(-3), @"out": @"", @"err": @"守护进程无响应" };
}

- (NSDictionary *)parseReply:(NSString *)text
{
    int status = -1;
    BOOL started = NO;
    NSMutableArray *out = [NSMutableArray array];
    NSMutableArray *err = [NSMutableArray array];
    NSMutableArray *current = out;
    for (NSString *line in [text componentsSeparatedByString:@"\n"]) {
        if (!started && [line hasPrefix:@"status="]) {
            status = [[line substringFromIndex:7] intValue];
            started = YES;
            continue;
        }
        if ([line isEqualToString:@"==stdout=="]) {
            current = out;
            continue;
        }
        if ([line isEqualToString:@"==stderr=="]) {
            current = err;
            continue;
        }
        if (!started)
            continue;
        [current addObject:line];
    }
    return @{ @"status": @(status),
              @"out": [out componentsJoinedByString:@"\n"],
              @"err": [err componentsJoinedByString:@"\n"] };
}

- (BOOL)daemonAlive
{
    NSDictionary *reply = [self request:@"true" timeout:2.5];
    return [reply[@"status"] intValue] == 0;
}

#pragma mark - tweaks

- (NSArray *)tweaks
{
    NSMutableArray *list = [NSMutableArray array];
    [self collectTweaksIn:kTweakDir enabled:YES into:list];
    [self collectTweaksIn:kDisabledDir enabled:NO into:list];
    [list sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        return [a[@"name"] caseInsensitiveCompare:b[@"name"]];
    }];
    return list;
}

- (void)collectTweaksIn:(NSString *)dir enabled:(BOOL)enabled into:(NSMutableArray *)list
{
    NSArray *names = [[NSFileManager defaultManager] contentsOfDirectoryAtPath:dir error:NULL];
    for (NSString *file in names) {
        if (![[file pathExtension] isEqualToString:@"dylib"])
            continue;
        NSString *name = [file stringByDeletingPathExtension];
        NSString *plist = [[dir stringByAppendingPathComponent:name] stringByAppendingPathExtension:@"plist"];
        [list addObject:@{ @"name": name,
                           @"file": file,
                           @"enabled": @(enabled),
                           @"filter": [self describeFilter:plist] }];
    }
}

- (NSString *)describeFilter:(NSString *)path
{
    NSDictionary *dict = [NSDictionary dictionaryWithContentsOfFile:path];
    id filter = dict[@"Filter"];
    if (![filter isKindOfClass:[NSDictionary class]])
        return @"全部进程";
    NSMutableArray *parts = [NSMutableArray array];
    id bundles = filter[@"Bundles"];
    id executables = filter[@"Executables"];
    if ([bundles isKindOfClass:[NSArray class]] && [bundles count])
        [parts addObject:[bundles componentsJoinedByString:@", "]];
    if ([executables isKindOfClass:[NSArray class]] && [executables count])
        [parts addObject:[executables componentsJoinedByString:@", "]];
    return [parts count] ? [parts componentsJoinedByString:@" · "] : @"全部进程";
}

#pragma mark - apps

- (NSArray *)apps
{
    NSMutableArray *list = [NSMutableArray array];
    [self collectAppsIn:@"/var/jb/Applications" into:list];
    NSString *bundleRoot = @"/var/containers/Bundle/Application";
    for (NSString *name in [[NSFileManager defaultManager] contentsOfDirectoryAtPath:bundleRoot error:NULL]) {
        if ([name hasPrefix:@"."])
            continue;
        [self collectAppsIn:[bundleRoot stringByAppendingPathComponent:name] into:list];
    }
    [list sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        return [a[@"name"] caseInsensitiveCompare:b[@"name"]];
    }];
    return list;
}

- (void)collectAppsIn:(NSString *)dir into:(NSMutableArray *)list
{
    for (NSString *file in [[NSFileManager defaultManager] contentsOfDirectoryAtPath:dir error:NULL]) {
        if (![[file pathExtension] isEqualToString:@"app"])
            continue;
        NSString *path = [dir stringByAppendingPathComponent:file];
        NSDictionary *info = [NSDictionary dictionaryWithContentsOfFile:[path stringByAppendingPathComponent:@"Info.plist"]];
        NSString *exe = info[@"CFBundleExecutable"];
        if (![exe length])
            exe = [file stringByDeletingPathExtension];
        NSString *binary = [path stringByAppendingPathComponent:exe];
        if (![[NSFileManager defaultManager] fileExistsAtPath:binary])
            continue;
        NSString *bundle = info[@"CFBundleIdentifier"];
        if (![bundle length])
            bundle = [file stringByDeletingPathExtension];
        NSString *display = info[@"CFBundleDisplayName"];
        if (![display length])
            display = info[@"CFBundleName"];
        if (![display length])
            display = bundle;
        [list addObject:@{ @"name": display,
                           @"bundle": bundle,
                           @"path": path,
                           @"exe": exe,
                           @"binary": binary,
                           @"injected": @([self binaryHasLoader:binary]),
                           @"icon": [self iconPathForAppAtPath:path] ?: @"" }];
    }
}

- (BOOL)binaryHasLoader:(NSString *)binary
{
    NSData *data = [NSData dataWithContentsOfFile:binary options:NSDataReadingMappedIfSafe error:NULL];
    if (!data)
        return NO;
    NSData *needle = [[NSString stringWithFormat:@"%@Loader.dylib", @"Tweak"] dataUsingEncoding:NSUTF8StringEncoding];
    return [data rangeOfData:needle options:0 range:NSMakeRange(0, [data length])].location != NSNotFound;
}

- (NSString *)iconPathForAppAtPath:(NSString *)appPath
{
    NSDictionary *info = [NSDictionary dictionaryWithContentsOfFile:[appPath stringByAppendingPathComponent:@"Info.plist"]];
    NSMutableArray *names = [NSMutableArray array];
    id icons = info[@"CFBundleIcons"];
    if ([icons isKindOfClass:[NSDictionary class]]) {
        id primary = icons[@"CFBundlePrimaryIcon"];
        if ([primary isKindOfClass:[NSDictionary class]]) {
            id files = primary[@"CFBundleIconFiles"];
            if ([files isKindOfClass:[NSArray class]])
                [names addObjectsFromArray:files];
        }
    }
    if ([info[@"CFBundleIconFile"] length])
        [names addObject:info[@"CFBundleIconFile"]];

    NSFileManager *fm = [NSFileManager defaultManager];
    for (NSString *name in [names reverseObjectEnumerator]) {
        NSString *base = [name stringByDeletingPathExtension];
        NSArray *candidates = @[ name,
                                 [name stringByAppendingString:@"@3x"],
                                 [name stringByAppendingString:@"@2x"],
                                 [base stringByAppendingString:@"@3x.png"],
                                 [base stringByAppendingString:@"@2x.png"],
                                 [base stringByAppendingString:@".png"] ];
        for (NSString *candidate in candidates) {
            NSString *path = [appPath stringByAppendingPathComponent:candidate];
            if ([fm fileExistsAtPath:path])
                return path;
        }
    }
    return nil;
}

#pragma mark - logs

- (NSArray *)logNames
{
    return @[ @"注入", @"Hook", @"测试", @"守护" ];
}

- (NSString *)contentOfLog:(NSString *)name
{
    NSString *path = nil;
    if ([name isEqualToString:@"注入"])
        path = @"/var/jb/var/log/k90tweak.log";
    else if ([name isEqualToString:@"Hook"])
        path = @"/var/jb/var/tmp/k90hook.log";
    else if ([name isEqualToString:@"测试"])
        path = @"/var/jb/var/tmp/k90test.log";
    else
        path = @"/var/jb/var/run/annibaled/annibaled.log";
    NSData *data = [NSData dataWithContentsOfFile:path options:NSDataReadingMappedIfSafe error:NULL];
    if (!data || ![data length])
        return @"";
    NSUInteger limit = 160 * 1024;
    if ([data length] > limit)
        data = [data subdataWithRange:NSMakeRange([data length] - limit, limit)];
    NSString *text = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    if (!text) {
        text = [[NSString alloc] initWithData:data encoding:NSISOLatin1StringEncoding];
    }
    return text ?: @"";
}

@end
