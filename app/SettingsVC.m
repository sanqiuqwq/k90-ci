#import "SettingsVC.h"
#import "DP.h"
#import "K90.h"
#import "Lists.h"

typedef NS_ENUM(NSInteger, DPSettingsAction) {
    DPSettingsActionNone = 0,
    DPSettingsActionTweaks,
    DPSettingsActionApps,
    DPSettingsActionLogs,
    DPSettingsActionRescan,
    DPSettingsActionRespring,
    DPSettingsActionRepairApt,
    DPSettingsActionClearLogs,
};

@implementation SettingsViewController {
    NSArray *_sections;
    BOOL _daemonAlive;
    BOOL _probed;
    BOOL _ellekit;
    NSUInteger _tweakOn;
    NSUInteger _tweakOff;
    NSUInteger _appInjected;
    NSUInteger _appTotal;
}

- (void)viewDidLoad
{
    [super viewDidLoad];
    self.title = @"设置";
    self.tableView.backgroundColor = DPHexColor(0x06060C);
    self.tableView.separatorColor = [UIColor colorWithWhite:1.0 alpha:0.05];
    self.tableView.rowHeight = 52;
    self.tableView.sectionFooterHeight = 8;
    [self.tableView registerClass:[DPCell class] forCellReuseIdentifier:@"cell"];
    [self reloadData];
}

- (void)viewWillAppear:(BOOL)animated
{
    [super viewWillAppear:animated];
    self.navigationController.navigationBarHidden = NO;
    [self reloadData];
    if (!_probed) {
        dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
            BOOL alive = [[K90 shared] daemonAlive];
            dispatch_async(dispatch_get_main_queue(), ^{
                self->_daemonAlive = alive;
                self->_probed = YES;
                [self reloadData];
            });
        });
    }
}

- (void)reloadData
{
    K90 *tool = [K90 shared];
    NSFileManager *fm = [NSFileManager defaultManager];
    _ellekit = [fm fileExistsAtPath:@"/var/jb/usr/lib/libellekit.dylib"];
    NSArray *tweaks = [tool tweaks];
    NSArray *apps = [tool apps];
    _tweakOn = 0;
    _tweakOff = 0;
    _appInjected = 0;
    _appTotal = [apps count];
    for (NSDictionary *tweak in tweaks) {
        if ([tweak[@"enabled"] boolValue])
            _tweakOn++;
        else
            _tweakOff++;
    }
    for (NSDictionary *app in apps) {
        if ([app[@"injected"] boolValue])
            _appInjected++;
    }

    NSString *daemonDetail = !_probed ? @"检查中…" : (_daemonAlive ? @"运行中" : @"离线");
    UIColor *daemonTint = !_probed ? DPDimColor() : (_daemonAlive ? DPGreen() : DPHexColor(0xFF6B6B));

    NSArray *status = @[ @{ @"title": @"守护进程", @"detail": daemonDetail, @"icon": @"bolt.horizontal.circle.fill",
                            @"tint": daemonTint, @"action": @(DPSettingsActionNone) },
                         @{ @"title": @"ElleKit", @"detail": _ellekit ? @"1.2 已安装" : @"未安装",
                            @"icon": @"shippingbox.fill",
                            @"tint": _ellekit ? DPGreen() : DPHexColor(0xFF6B6B), @"action": @(DPSettingsActionNone) },
                         @{ @"title": @"Tweak", @"detail": [NSString stringWithFormat:@"%lu 启用 · %lu 停用",
                                                           (unsigned long)_tweakOn, (unsigned long)_tweakOff],
                            @"icon": @"wrench.adjustable.fill", @"tint": DPPurple(), @"action": @(DPSettingsActionNone) },
                         @{ @"title": @"App 注入", @"detail": [NSString stringWithFormat:@"%lu/%lu 已注入",
                                                             (unsigned long)_appInjected, (unsigned long)_appTotal],
                            @"icon": @"app.badge.fill", @"tint": DPHexColor(0x3B82F6), @"action": @(DPSettingsActionNone) } ];

    NSArray *manage = @[ @{ @"title": @"Tweak 列表", @"detail": @"启用或停用已安装的插件",
                            @"icon": @"switch.2", @"tint": DPPurple(), @"action": @(DPSettingsActionTweaks) },
                         @{ @"title": @"App 注入", @"detail": @"给单个 App 注入或撤销 TweakLoader",
                            @"icon": @"square.stack.3d.up.fill", @"tint": DPHexColor(0x3B82F6), @"action": @(DPSettingsActionApps) },
                         @{ @"title": @"运行日志", @"detail": @"注入器、hook 与守护进程输出",
                            @"icon": @"text.alignleft", @"tint": DPHexColor(0x35F0C0), @"action": @(DPSettingsActionLogs) } ];

    NSArray *actions = @[ @{ @"title": @"重新扫描并注入 App", @"detail": @"",
                             @"icon": @"arrow.triangle.2.circlepath", @"tint": DPHexColor(0xF59E0B),
                             @"action": @(DPSettingsActionRescan) },
                          @{ @"title": @"Respring", @"detail": @"",
                             @"icon": @"arrow.clockwise.circle.fill", @"tint": DPHexColor(0xEC4899),
                             @"action": @(DPSettingsActionRespring) },
                          @{ @"title": @"修复 APT 权限", @"detail": @"",
                             @"icon": @"wrench.and.screwdriver.fill", @"tint": DPHexColor(0x9CA3AF),
                             @"action": @(DPSettingsActionRepairApt) },
                          @{ @"title": @"清空日志", @"detail": @"",
                             @"icon": @"trash.fill", @"tint": DPHexColor(0x9CA3AF),
                             @"action": @(DPSettingsActionClearLogs) } ];

    NSArray *about = @[ @{ @"title": @"版本", @"detail": @"1.0.0 (1)", @"icon": @"info.circle.fill",
                           @"tint": DPDimColor(), @"action": @(DPSettingsActionNone) },
                        @{ @"title": @"设备", @"detail": @"annibale · iOS 26.6.2", @"icon": @"iphone.gen3",
                           @"tint": DPDimColor(), @"action": @(DPSettingsActionNone) } ];

    _sections = @[ @{ @"header": @"越狱状态", @"rows": status },
                   @{ @"header": @"管理", @"rows": manage },
                   @{ @"header": @"操作", @"rows": actions },
                   @{ @"header": @"关于", @"rows": about } ];
    [self.tableView reloadData];
}

#pragma mark - table

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView
{
    return [_sections count];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section
{
    return [_sections[section][@"rows"] count];
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section
{
    return _sections[section][@"header"];
}

- (void)tableView:(UITableView *)tableView willDisplayHeaderView:(UIView *)view forSection:(NSInteger)section
{
    if ([view isKindOfClass:[UITableViewHeaderFooterView class]]) {
        UITableViewHeaderFooterView *header = (UITableViewHeaderFooterView *)view;
        header.textLabel.textColor = DPDimColor();
        header.textLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    }
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath
{
    DPCell *cell = [tableView dequeueReusableCellWithIdentifier:@"cell"];
    NSDictionary *row = _sections[indexPath.section][@"rows"][indexPath.row];
    cell.textLabel.text = row[@"title"];
    cell.detailTextLabel.text = row[@"detail"];
    cell.detailTextLabel.textColor = DPDimColor();
    cell.imageView.image = [[UIImage systemImageNamed:row[@"icon"]] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    cell.imageView.tintColor = row[@"tint"];
    cell.imageView.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:17
                                                                                                 weight:UIImageSymbolWeightSemibold];
    DPSettingsAction action = (DPSettingsAction)[row[@"action"] integerValue];
    BOOL navigates = (action == DPSettingsActionTweaks || action == DPSettingsActionApps || action == DPSettingsActionLogs);
    cell.accessoryType = navigates ? UITableViewCellAccessoryDisclosureIndicator : UITableViewCellAccessoryNone;
    cell.selectionStyle = (action == DPSettingsActionNone) ? UITableViewCellSelectionStyleNone : UITableViewCellSelectionStyleDefault;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath
{
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *row = _sections[indexPath.section][@"rows"][indexPath.row];
    DPSettingsAction action = (DPSettingsAction)[row[@"action"] integerValue];
    switch (action) {
        case DPSettingsActionTweaks:
            [self.navigationController pushViewController:[TweaksViewController new] animated:YES];
            break;
        case DPSettingsActionApps:
            [self.navigationController pushViewController:[AppsViewController new] animated:YES];
            break;
        case DPSettingsActionLogs:
            [self.navigationController pushViewController:[LogsViewController new] animated:YES];
            break;
        case DPSettingsActionRescan:
            [self runCommand:@"/var/jb/usr/bin/k90tweak-update" title:@"重新扫描"];
            break;
        case DPSettingsActionRespring:
            [self confirmRespring];
            break;
        case DPSettingsActionRepairApt:
            [self runCommand:@"for d in /var/jb/var/lib/apt/sileolists /var/jb/var/lib/apt/lists /var/jb/var/cache/apt; do [ -d \"$d\" ] || continue; chown -R 501:501 \"$d\"; chmod 777 \"$d\"; done"
                       title:@"修复 APT 权限"];
            break;
        case DPSettingsActionClearLogs:
            [self runCommand:@": > /var/jb/var/log/k90tweak.log; : > /var/jb/var/tmp/k90hook.log; : > /var/jb/var/tmp/k90test.log"
                       title:@"清空日志"];
            break;
        default:
            break;
    }
}

#pragma mark - actions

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

- (void)runCommand:(NSString *)command title:(NSString *)title
{
    UIAlertController *hud = [UIAlertController alertControllerWithTitle:title
                                                                 message:@"正在执行…"
                                                          preferredStyle:UIAlertControllerStyleAlert];
    [self presentViewController:hud animated:YES completion:nil];
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSDictionary *reply = [[K90 shared] request:command timeout:120.0];
        int status = [reply[@"status"] intValue];
        NSString *text = [reply[@"out"] length] ? reply[@"out"] : reply[@"err"];
        dispatch_async(dispatch_get_main_queue(), ^{
            [hud dismissViewControllerAnimated:YES completion:^{
                NSString *heading = status == 0 ? [NSString stringWithFormat:@"%@ 完成", title]
                                                : [NSString stringWithFormat:@"%@ 失败 (status=%d)", title, status];
                [self showText:heading body:text];
                [self reloadData];
            }];
        });
    });
}

- (void)showText:(NSString *)title body:(NSString *)body
{
    if ([body length] > 900)
        body = [[body substringToIndex:900] stringByAppendingString:@"\n…"];
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title
                                                                   message:[body length] ? body : @"没有输出"
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

@end
