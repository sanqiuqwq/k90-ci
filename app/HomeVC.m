#import "HomeVC.h"
#import "DP.h"
#import "K90.h"
#import "SettingsVC.h"

@implementation HomeViewController {
    DPBackdropView *_backdrop;
    UILabel *_header;
    UILabel *_subheader;
    UIButton *_gear;
    DPRingButton *_ring;
    UILabel *_stats;
    UILabel *_footer;
    DPPillButton *_respring;
    DPPillButton *_sileo;
    BOOL _refreshing;
}

- (void)viewDidLoad
{
    [super viewDidLoad];
    self.view.backgroundColor = DPHexColor(0x06060C);
    self.navigationItem.title = @"Dopamine";

    _backdrop = [[DPBackdropView alloc] initWithFrame:self.view.bounds];
    _backdrop.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:_backdrop];

    _header = [[UILabel alloc] initWithFrame:CGRectZero];
    _header.text = @"Dopamine";
    _header.textColor = [UIColor whiteColor];
    _header.font = [UIFont systemFontOfSize:31 weight:UIFontWeightBold];
    [self.view addSubview:_header];

    _subheader = [[UILabel alloc] initWithFrame:CGRectZero];
    _subheader.text = @"HackiOS 26.6.2 · 23G90";
    _subheader.textColor = DPDimColor();
    _subheader.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
    [self.view addSubview:_subheader];

    _gear = [UIButton buttonWithType:UIButtonTypeSystem];
    UIImage *gearImage = [UIImage systemImageNamed:@"gearshape.fill"];
    [_gear setImage:gearImage forState:UIControlStateNormal];
    _gear.tintColor = [UIColor colorWithWhite:1.0 alpha:0.9];
    _gear.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.07];
    _gear.layer.cornerRadius = 21;
    [_gear addTarget:self action:@selector(openSettings) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:_gear];

    _ring = [[DPRingButton alloc] initWithFrame:CGRectZero];
    _ring.ringState = DPRingStateUnknown;
    _ring.statusText = @"检查中";
    _ring.detailText = @"iOS 26.6.2";
    [_ring addTarget:self action:@selector(refreshStatus) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:_ring];

    _stats = [[UILabel alloc] initWithFrame:CGRectZero];
    _stats.textAlignment = NSTextAlignmentCenter;
    _stats.textColor = DPDimColor();
    _stats.font = [UIFont monospacedSystemFontOfSize:12 weight:UIFontWeightRegular];
    _stats.text = @"ElleKit · tweaks · apps";
    [self.view addSubview:_stats];

    _respring = [DPPillButton buttonWithTitle:@"Respring" filled:NO];
    [_respring addTarget:self action:@selector(confirmRespring) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:_respring];

    _sileo = [DPPillButton buttonWithTitle:@"Sileo" filled:YES];
    [_sileo addTarget:self action:@selector(openSileo) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:_sileo];

    _footer = [[UILabel alloc] initWithFrame:CGRectZero];
    _footer.textAlignment = NSTextAlignmentCenter;
    _footer.textColor = [UIColor colorWithWhite:1.0 alpha:0.26];
    _footer.font = [UIFont systemFontOfSize:10 weight:UIFontWeightRegular];
    _footer.text = @"REDMI K90 · annibale · rootless";
    [self.view addSubview:_footer];
}

- (void)viewWillAppear:(BOOL)animated
{
    [super viewWillAppear:animated];
    self.navigationController.navigationBarHidden = YES;
}

- (void)viewDidAppear:(BOOL)animated
{
    [super viewDidAppear:animated];
    [self refreshStatus];
}

- (void)viewDidLayoutSubviews
{
    [super viewDidLayoutSubviews];
    CGFloat width = self.view.bounds.size.width;
    CGFloat height = self.view.bounds.size.height;
    CGFloat top = self.view.safeAreaInsets.top + 16;
    CGFloat bottom = self.view.safeAreaInsets.bottom;

    _header.frame = CGRectMake(24, top, width - 110, 38);
    _subheader.frame = CGRectMake(24, top + 38, width - 110, 16);
    _gear.frame = CGRectMake(width - 66, top + 2, 42, 42);

    _footer.frame = CGRectMake(24, height - bottom - 22, width - 48, 14);

    CGFloat buttonWidth = (width - 48 - 12) / 2.0;
    CGFloat buttonY = CGRectGetMinY(_footer.frame) - 26 - 46;
    _respring.frame = CGRectMake(24, buttonY, buttonWidth, 46);
    _sileo.frame = CGRectMake(24 + buttonWidth + 12, buttonY, buttonWidth, 46);

    CGFloat diameter = MIN(width - 96, 300);
    CGFloat centerY = (top + buttonY) / 2.0 - 6;
    _ring.frame = CGRectMake((width - diameter) / 2.0, centerY - diameter / 2.0, diameter, diameter);

    _stats.frame = CGRectMake(20, CGRectGetMaxY(_ring.frame) + 26, width - 40, 18);
}

- (void)refreshStatus
{
    if (_refreshing)
        return;
    _refreshing = YES;
    _ring.busy = YES;
    _ring.statusText = @"检查中";

    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        K90 *tool = [K90 shared];
        BOOL alive = [tool daemonAlive];
        BOOL ellekit = [[NSFileManager defaultManager] fileExistsAtPath:@"/var/jb/usr/lib/libellekit.dylib"];
        NSArray *tweaks = [tool tweaks];
        NSArray *apps = [tool apps];
        NSUInteger enabled = 0;
        NSUInteger injected = 0;
        for (NSDictionary *tweak in tweaks) {
            if ([tweak[@"enabled"] boolValue])
                enabled++;
        }
        for (NSDictionary *app in apps) {
            if ([app[@"injected"] boolValue])
                injected++;
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            self->_refreshing = NO;
            self->_ring.busy = NO;
            if (alive && ellekit) {
                self->_ring.ringState = DPRingStateOnline;
                self->_ring.statusText = @"Jailbroken";
            } else if (alive) {
                self->_ring.ringState = DPRingStateUnknown;
                self->_ring.statusText = @"Ready";
            } else {
                self->_ring.ringState = DPRingStateOffline;
                self->_ring.statusText = @"Offline";
            }
            self->_stats.text = [NSString stringWithFormat:@"ElleKit %@ · %lu tweaks · %lu/%lu apps",
                                 ellekit ? @"1.2" : @"—",
                                 (unsigned long)enabled,
                                 (unsigned long)injected,
                                 (unsigned long)[apps count]];
        });
    });
}

- (void)openSettings
{
    SettingsViewController *settings = [[SettingsViewController alloc] initWithStyle:UITableViewStyleInsetGrouped];
    [self.navigationController pushViewController:settings animated:YES];
}

- (void)confirmRespring
{
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Respring"
                                                                   message:@"重启 SpringBoard，让所有 tweak 重新加载。"
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Respring" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
        dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
            [[K90 shared] request:@"/var/jb/usr/bin/sbreload" timeout:20.0];
        });
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)openSileo
{
    NSURL *url = [NSURL URLWithString:@"sileo://"];
    if ([[UIApplication sharedApplication] canOpenURL:url]) {
        [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
        return;
    }
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Sileo"
                                                                   message:@"无法通过 URL scheme 打开 Sileo，请从主屏幕启动。"
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

@end
