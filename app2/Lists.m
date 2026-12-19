//
//  Lists.m
//  Dopamine (HackiOS port)
//
//  Tweak / App injection / Logs pages, rendered with Dopamine's action menu.
//

#import "Lists.h"
#import "DOUIManager.h"
#import "K90.h"

static BOOL DPNameIsSafe(NSString *name)
{
    return [name length] > 0 && [name rangeOfString:@"'"].location == NSNotFound &&
           [name rangeOfString:@"\n"].location == NSNotFound;
}

static UIImage *DOResizedImage(UIImage *image, CGSize size)
{
    if (!image)
        return nil;
    UIGraphicsBeginImageContextWithOptions(size, NO, 0.0);
    [image drawInRect:CGRectMake(0, 0, size.width, size.height)];
    UIImage *resized = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return resized;
}

#pragma mark - tweaks

@implementation TweaksViewController {
    NSArray *_tweaks;
}

- (void)viewDidLoad
{
    [super viewDidLoad];
    [self loadTweaks];
}

- (void)loadTweaks
{
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSArray *tweaks = [[K90 shared] tweaks];
        dispatch_async(dispatch_get_main_queue(), ^{
            TweaksViewController *strongSelf = weakSelf;
            if (!strongSelf)
                return;
            strongSelf->_tweaks = tweaks;
            [strongSelf rebuildContent];
        });
    });
}

- (void)rebuildContent
{
    [self prepareRebuild];
    [self addTitle:@"Tweaks"];

    UIImageSymbolConfiguration *iconConfig = [DOGlobalAppearance smallIconImageConfiguration];
    __weak typeof(self) weakSelf = self;

    NSMutableArray *actions = [NSMutableArray array];
    for (NSDictionary *tweak in _tweaks) {
        BOOL enabled = [tweak[@"enabled"] boolValue];
        NSString *name = tweak[@"name"];
        UIImage *icon = [UIImage systemImageNamed:enabled ? @"checkmark.circle.fill" : @"circle"
                                withConfiguration:iconConfig];
        [actions addObject:[UIAction actionWithTitle:name image:icon identifier:name handler:^(__kindof UIAction * _Nonnull action) {
            [weakSelf setTweakNamed:name enabled:!enabled];
        }]];
    }

    [self addSectionWithActions:actions];
}

- (void)setTweakNamed:(NSString *)name enabled:(BOOL)enable
{
    if (!DPNameIsSafe(name)) {
        [self showMessage:@"This tweak name cannot be moved."];
        return;
    }
    NSString *command = nil;
    if (enable) {
        command = [NSString stringWithFormat:
                   @"D=/var/jb/usr/lib/TweakInject; mv -f \"$D/.disabled/%@.dylib\" \"$D/\" && { [ -f \"$D/.disabled/%@.plist\" ] && mv -f \"$D/.disabled/%@.plist\" \"$D/\"; true; }",
                   name, name, name];
    } else {
        command = [NSString stringWithFormat:
                   @"D=/var/jb/usr/lib/TweakInject; mkdir -p \"$D/.disabled\"; mv -f \"$D/%@.dylib\" \"$D/.disabled/\" && { [ -f \"$D/%@.plist\" ] && mv -f \"$D/%@.plist\" \"$D/.disabled/\"; true; }",
                   name, name, name];
    }
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSDictionary *reply = [[K90 shared] request:command timeout:30.0];
        int status = [reply[@"status"] intValue];
        dispatch_async(dispatch_get_main_queue(), ^{
            if (status != 0) {
                NSString *text = [reply[@"err"] length] ? reply[@"err"] : reply[@"out"];
                [weakSelf showMessage:[NSString stringWithFormat:@"Failed (status=%d)\n%@", status, text ?: @""]];
            }
            [weakSelf loadTweaks];
        });
    });
}

- (void)showMessage:(NSString *)message
{
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Tweaks"
                                                                   message:message
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

@end

#pragma mark - apps

@implementation AppsViewController {
    NSArray *_apps;
    NSMutableSet *_busy;
}

- (void)viewDidLoad
{
    [super viewDidLoad];
    _busy = [NSMutableSet set];
    [self loadApps];
}

- (void)loadApps
{
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSArray *apps = [[K90 shared] apps];
        dispatch_async(dispatch_get_main_queue(), ^{
            AppsViewController *strongSelf = weakSelf;
            if (!strongSelf)
                return;
            strongSelf->_apps = apps;
            [strongSelf rebuildContent];
        });
    });
}

- (void)rebuildContent
{
    [self prepareRebuild];
    [self addTitle:@"App Injection"];

    UIImageSymbolConfiguration *iconConfig = [DOGlobalAppearance smallIconImageConfiguration];
    __weak typeof(self) weakSelf = self;

    NSMutableArray *actions = [NSMutableArray array];
    for (NSDictionary *app in _apps) {
        BOOL injected = [app[@"injected"] boolValue];
        NSString *iconPath = app[@"icon"];
        UIImage *icon = [iconPath length] ? DOResizedImage([UIImage imageWithContentsOfFile:iconPath], CGSizeMake(26, 26)) : nil;
        if (!icon)
            icon = [UIImage systemImageNamed:injected ? @"checkmark.circle.fill" : @"circle" withConfiguration:iconConfig];

        [actions addObject:[UIAction actionWithTitle:app[@"name"] image:icon identifier:app[@"bundle"] handler:^(__kindof UIAction * _Nonnull action) {
            AppsViewController *strongSelf = weakSelf;
            if (!strongSelf)
                return;
            if ([strongSelf->_busy containsObject:app[@"bundle"]])
                return;
            [strongSelf setApp:app enabled:!injected];
        }]];
    }

    [self addSectionWithActions:actions];
}

- (void)setApp:(NSDictionary *)app enabled:(BOOL)inject
{
    NSString *binary = app[@"binary"];
    NSString *bundle = app[@"bundle"];
    if (!DPNameIsSafe(binary) || !DPNameIsSafe(bundle) || !DPNameIsSafe(app[@"exe"])) {
        return;
    }
    [_busy addObject:bundle];

    NSString *command = nil;
    if (inject) {
        command = [NSString stringWithFormat:
                   @"B='%@'; K='/var/jb/var/backups/k90tweak/%@'; mkdir -p \"$K\"; [ -f \"$K/%@.orig\" ] || cp -p \"$B\" \"$K/%@.orig\"; T=$(mktemp /var/jb/var/tmp/ents.XXXXXX); ldid -e \"$B\" > \"$T\" 2>/dev/null; /var/jb/usr/bin/k90inject \"$B\" /var/jb/usr/lib/TweakLoader.dylib && { if [ -s \"$T\" ]; then ldid -S\"$T\" \"$B\"; else ldid -S \"$B\"; fi; }; S=$?; rm -f \"$T\"; exit $S",
                   binary, bundle, app[@"exe"], app[@"exe"]];
    } else {
        command = [NSString stringWithFormat:
                   @"B='%@'; O='/var/jb/var/backups/k90tweak/%@/%@.orig'; if [ -f \"$O\" ]; then cp -p \"$O\" \"$B\" && ldid -S \"$B\"; else echo 'No original binary backup found, reinstall the app and try again'; exit 3; fi",
                   binary, bundle, app[@"exe"]];
    }

    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSDictionary *reply = [[K90 shared] request:command timeout:60.0];
        int status = [reply[@"status"] intValue];
        dispatch_async(dispatch_get_main_queue(), ^{
            AppsViewController *strongSelf = weakSelf;
            if (!strongSelf)
                return;
            [strongSelf->_busy removeObject:bundle];
            if (status != 0) {
                NSString *text = [reply[@"err"] length] ? reply[@"err"] : reply[@"out"];
                UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"App Injection"
                                                                               message:text ?: @""
                                                                        preferredStyle:UIAlertControllerStyleAlert];
                [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
                [strongSelf presentViewController:alert animated:YES completion:nil];
            }
            [strongSelf loadApps];
        });
    });
}

@end

#pragma mark - logs

@implementation LogsViewController {
    UISegmentedControl *_picker;
    UITextView *_console;
    NSTimer *_timer;
    NSArray *_names;
}

- (void)viewDidLoad
{
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor clearColor];
    _names = [[K90 shared] logNames];

    UILabel *title = [[UILabel alloc] init];
    title.text = @"Logs";
    title.textColor = [UIColor whiteColor];
    title.font = [UIFont systemFontOfSize:22 weight:UIFontWeightBold];
    title.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:title];

    _picker = [[UISegmentedControl alloc] initWithItems:_names];
    _picker.selectedSegmentIndex = 0;
    _picker.selectedSegmentTintColor = [DOThemeManager menuColorWithAlpha:1.0];
    _picker.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.10];
    [_picker setTitleTextAttributes:@{ NSForegroundColorAttributeName: [UIColor whiteColor] }
                           forState:UIControlStateSelected];
    [_picker setTitleTextAttributes:@{ NSForegroundColorAttributeName: [UIColor colorWithWhite:1 alpha:0.7] }
                           forState:UIControlStateNormal];
    [_picker addTarget:self action:@selector(reloadLog) forControlEvents:UIControlEventValueChanged];
    _picker.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:_picker];

    _console = [[UITextView alloc] init];
    _console.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.45];
    _console.textColor = [UIColor colorWithWhite:1.0 alpha:0.85];
    _console.font = [UIFont fontWithName:@"Menlo" size:10] ?: [UIFont monospacedSystemFontOfSize:10 weight:UIFontWeightRegular];
    _console.editable = NO;
    _console.textContainerInset = UIEdgeInsetsMake(10, 10, 10, 10);
    _console.layer.cornerRadius = 14;
    _console.layer.masksToBounds = YES;
    _console.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:_console];

    [NSLayoutConstraint activateConstraints:@[
        [title.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:24],
        [title.topAnchor constraintEqualToAnchor:self.view.topAnchor constant:24],
        [_picker.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:20],
        [_picker.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-20],
        [_picker.topAnchor constraintEqualToAnchor:title.bottomAnchor constant:14],
        [_picker.heightAnchor constraintEqualToConstant:32],
        [_console.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:20],
        [_console.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-20],
        [_console.topAnchor constraintEqualToAnchor:_picker.bottomAnchor constant:14],
        [_console.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor constant:-20],
    ]];
}

- (void)viewWillAppear:(BOOL)animated
{
    [super viewWillAppear:animated];
    [self reloadLog];
    _timer = [NSTimer scheduledTimerWithTimeInterval:2.0 target:self selector:@selector(reloadLog) userInfo:nil repeats:YES];
}

- (void)viewWillDisappear:(BOOL)animated
{
    [super viewWillDisappear:animated];
    [_timer invalidate];
    _timer = nil;
}

- (void)reloadLog
{
    NSInteger index = _picker.selectedSegmentIndex;
    if (index < 0 || index >= (NSInteger)[_names count])
        return;
    NSString *text = [[K90 shared] contentOfLog:_names[index]];
    if (![text length])
        text = @"(empty)";
    BOOL atBottom = _console.contentOffset.y + _console.bounds.size.height >= _console.contentSize.height - 24;
    _console.text = text;
    if (atBottom) {
        NSRange end = NSMakeRange([text length], 0);
        [_console scrollRangeToVisible:end];
    }
}

@end
