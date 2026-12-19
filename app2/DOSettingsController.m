//
//  DOSettingsController.m
//  Dopamine (HackiOS port)
//

#import "DOSettingsController.h"
#import "DOEnvironmentManager.h"
#import "DOUIManager.h"
#import "K90.h"
#import "Lists.h"

@implementation DOSettingsController {
    NSArray *_tweaks;
    NSArray *_apps;
    BOOL _loaded;
}

- (void)viewDidLoad
{
    [super viewDidLoad];
    [self loadData];
}

- (void)loadData
{
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        K90 *tool = [K90 shared];
        NSArray *tweaks = [tool tweaks];
        NSArray *apps = [tool apps];
        dispatch_async(dispatch_get_main_queue(), ^{
            self->_tweaks = tweaks;
            self->_apps = apps;
            self->_loaded = YES;
            [self rebuildContent];
        });
    });
}

- (void)rebuildContent
{
    [self prepareRebuild];
    [self addTitle:DOLocalizedString(@"Menu_Settings_Title")];

    __weak typeof(self) weakSelf = self;

    NSUInteger tweakOn = 0;
    NSUInteger tweakOff = 0;
    for (NSDictionary *tweak in _tweaks) {
        if ([tweak[@"enabled"] boolValue])
            tweakOn++;
        else
            tweakOff++;
    }
    NSUInteger injected = 0;
    for (NSDictionary *app in _apps) {
        if ([app[@"injected"] boolValue])
            injected++;
    }

    BOOL jailbroken = [[DOEnvironmentManager sharedManager] isJailbroken];
    BOOL ellekit = [[NSFileManager defaultManager] fileExistsAtPath:@"/var/jb/usr/lib/libellekit.dylib"];
    UIImageSymbolConfiguration *iconConfig = [DOGlobalAppearance smallIconImageConfiguration];

    NSString *tweakTitle = _loaded ? [NSString stringWithFormat:@"Tweaks · %lu enabled", (unsigned long)tweakOn]
                                   : @"Tweaks";
    NSString *appTitle = _loaded ? [NSString stringWithFormat:@"App Injection · %lu/%lu", (unsigned long)injected, (unsigned long)[_apps count]]
                                 : @"App Injection";

    [self addSectionWithActions:@[
        [UIAction actionWithTitle:jailbroken ? @"Jailbreak · Active" : @"Jailbreak · Inactive"
                            image:[UIImage systemImageNamed:@"checkmark.seal.fill" withConfiguration:iconConfig]
                       identifier:@"status-jailbreak"
                          handler:nil],
        [UIAction actionWithTitle:ellekit ? @"ElleKit · Installed" : @"ElleKit · Missing"
                            image:[UIImage systemImageNamed:@"shippingbox.fill" withConfiguration:iconConfig]
                       identifier:@"status-ellekit"
                          handler:nil],
    ]];

    [self addSectionWithActions:@[
        [UIAction actionWithTitle:tweakTitle
                            image:[UIImage systemImageNamed:@"wrench.adjustable.fill" withConfiguration:iconConfig]
                       identifier:@"tweaks"
                          handler:^(__kindof UIAction * _Nonnull action) {
            [weakSelf.navigationController pushViewController:[[TweaksViewController alloc] init] animated:YES];
        }],
        [UIAction actionWithTitle:appTitle
                            image:[UIImage systemImageNamed:@"square.stack.3d.up.fill" withConfiguration:iconConfig]
                       identifier:@"apps"
                          handler:^(__kindof UIAction * _Nonnull action) {
            [weakSelf.navigationController pushViewController:[[AppsViewController alloc] init] animated:YES];
        }],
        [UIAction actionWithTitle:@"Logs"
                            image:[UIImage systemImageNamed:@"text.alignleft" withConfiguration:iconConfig]
                       identifier:@"logs"
                          handler:^(__kindof UIAction * _Nonnull action) {
            [weakSelf.navigationController pushViewController:[[LogsViewController alloc] init] animated:YES];
        }],
    ]];

    [self addSectionWithActions:@[
        [UIAction actionWithTitle:@"Rescan & Inject Apps"
                            image:[UIImage systemImageNamed:@"arrow.triangle.2.circlepath" withConfiguration:iconConfig]
                       identifier:@"rescan"
                          handler:^(__kindof UIAction * _Nonnull action) {
            [weakSelf runCommand:@"/var/jb/usr/bin/k90tweak-update" title:@"Rescan & Inject"];
        }],
        [UIAction actionWithTitle:DOLocalizedString(@"Menu_Restart_SpringBoard_Title")
                            image:[UIImage systemImageNamed:@"arrow.clockwise" withConfiguration:iconConfig]
                       identifier:@"respring"
                          handler:^(__kindof UIAction * _Nonnull action) {
            [weakSelf runCommand:@"/var/jb/usr/bin/sbreload" title:@"Restart SpringBoard"];
        }],
        [UIAction actionWithTitle:@"Repair APT Permissions"
                            image:[UIImage systemImageNamed:@"wrench.and.screwdriver.fill" withConfiguration:iconConfig]
                       identifier:@"repair-apt"
                          handler:^(__kindof UIAction * _Nonnull action) {
            [weakSelf runCommand:@"for d in /var/jb/var/lib/apt/sileolists /var/jb/var/lib/apt/lists /var/jb/var/cache/apt; do [ -d \"$d\" ] || continue; chown -R 501:501 \"$d\"; chmod 777 \"$d\"; done"
                           title:@"Repair APT Permissions"];
        }],
        [UIAction actionWithTitle:@"Clear Logs"
                            image:[UIImage systemImageNamed:@"trash.fill" withConfiguration:iconConfig]
                       identifier:@"clear-logs"
                          handler:^(__kindof UIAction * _Nonnull action) {
            [weakSelf runCommand:@": > /var/jb/var/log/k90tweak.log; : > /var/jb/var/tmp/k90hook.log; : > /var/jb/var/tmp/k90test.log"
                           title:@"Clear Logs"];
        }],
    ]];

    [self addSectionWithActions:@[
        [UIAction actionWithTitle:@"Version 3.0.0" image:[UIImage systemImageNamed:@"info.circle.fill" withConfiguration:iconConfig] identifier:@"status-version" handler:nil],
        [UIAction actionWithTitle:@"REDMI K90 · iOS 26.6.2" image:[UIImage systemImageNamed:@"iphone.gen3" withConfiguration:iconConfig] identifier:@"status-device" handler:nil],
    ]];
}

#pragma mark - DOActionMenuDelegate

- (BOOL)actionMenuShowsChevronForAction:(UIAction *)action
{
    if ([action.identifier hasPrefix:@"status-"])
        return NO;
    return YES;
}

- (BOOL)actionMenuActionIsEnabled:(UIAction *)action
{
    if ([action.identifier hasPrefix:@"status-"])
        return NO;
    return YES;
}

#pragma mark - actions

- (void)runCommand:(NSString *)command title:(NSString *)title
{
    UIAlertController *hud = [UIAlertController alertControllerWithTitle:title
                                                                 message:@"Running…"
                                                          preferredStyle:UIAlertControllerStyleAlert];
    [self presentViewController:hud animated:YES completion:nil];

    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSDictionary *reply = [[K90 shared] request:command timeout:180.0];
        int status = [reply[@"status"] intValue];
        NSString *text = [reply[@"out"] length] ? reply[@"out"] : reply[@"err"];
        dispatch_async(dispatch_get_main_queue(), ^{
            [hud dismissViewControllerAnimated:YES completion:^{
                NSString *heading = status == 0 ? [NSString stringWithFormat:@"%@ Done", title]
                                                : [NSString stringWithFormat:@"%@ Failed (status=%d)", title, status];
                [weakSelf showText:heading body:text];
                [weakSelf loadData];
            }];
        });
    });
}

- (void)showText:(NSString *)title body:(NSString *)body
{
    if ([body length] > 900)
        body = [[body substringToIndex:900] stringByAppendingString:@"\n…"];
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title
                                                                   message:[body length] ? body : @"No output"
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

@end
