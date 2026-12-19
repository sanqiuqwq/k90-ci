#import "Lists.h"
#import "DP.h"
#import "K90.h"

static BOOL DPNameIsSafe(NSString *name)
{
    return [name length] > 0 && [name rangeOfString:@"'"].location == NSNotFound &&
           [name rangeOfString:@"\n"].location == NSNotFound;
}

#pragma mark - tweaks

@implementation TweaksViewController {
    NSArray *_tweaks;
}

- (void)viewDidLoad
{
    [super viewDidLoad];
    self.title = @"Tweak";
    self.tableView.backgroundColor = DPHexColor(0x06060C);
    self.tableView.separatorColor = [UIColor colorWithWhite:1.0 alpha:0.05];
    self.tableView.rowHeight = 62;
    [self.tableView registerClass:[DPCell class] forCellReuseIdentifier:@"cell"];
    self.refreshControl = [[UIRefreshControl alloc] init];
    [self.refreshControl addTarget:self action:@selector(loadTweaks) forControlEvents:UIControlEventValueChanged];
    [self loadTweaks];
}

- (void)viewWillAppear:(BOOL)animated
{
    [super viewWillAppear:animated];
    self.navigationController.navigationBarHidden = NO;
}

- (void)loadTweaks
{
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSArray *tweaks = [[K90 shared] tweaks];
        dispatch_async(dispatch_get_main_queue(), ^{
            self->_tweaks = tweaks;
            [self.tableView reloadData];
            [self.refreshControl endRefreshing];
        });
    });
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section
{
    return [_tweaks count];
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section
{
    return [NSString stringWithFormat:@"已安装 %lu 个", (unsigned long)[_tweaks count]];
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
    NSDictionary *tweak = _tweaks[indexPath.row];
    BOOL enabled = [tweak[@"enabled"] boolValue];
    cell.textLabel.text = tweak[@"name"];
    cell.detailTextLabel.text = tweak[@"filter"];
    cell.detailTextLabel.textColor = enabled ? DPDimColor() : DPHexColor(0x7A7A88);
    cell.selectionStyle = UITableViewCellSelectionStyleDefault;

    UISwitch *toggle = [[UISwitch alloc] initWithFrame:CGRectZero];
    toggle.onTintColor = DPPurple();
    toggle.on = enabled;
    toggle.userInteractionEnabled = NO;
    cell.accessoryView = toggle;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath
{
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.row >= (NSInteger)[_tweaks count])
        return;
    NSDictionary *tweak = _tweaks[indexPath.row];
    [self setTweakNamed:tweak[@"name"] enabled:![tweak[@"enabled"] boolValue]];
}

- (void)setTweakNamed:(NSString *)name enabled:(BOOL)enable
{
    if (!DPNameIsSafe(name)) {
        [self showMessage:@"名称包含不支持的字符，无法移动文件。"];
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
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSDictionary *reply = [[K90 shared] request:command timeout:30.0];
        int status = [reply[@"status"] intValue];
        dispatch_async(dispatch_get_main_queue(), ^{
            if (status != 0) {
                NSString *text = [reply[@"err"] length] ? reply[@"err"] : reply[@"out"];
                [self showMessage:[NSString stringWithFormat:@"操作失败 (status=%d)\n%@", status, text ?: @""]];
            }
            [self loadTweaks];
        });
    });
}

- (void)showMessage:(NSString *)message
{
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Tweak"
                                                                   message:message
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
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
    self.title = @"App 注入";
    self.tableView.backgroundColor = DPHexColor(0x06060C);
    self.tableView.separatorColor = [UIColor colorWithWhite:1.0 alpha:0.05];
    self.tableView.rowHeight = 64;
    _busy = [NSMutableSet set];
    [self.tableView registerClass:[DPCell class] forCellReuseIdentifier:@"cell"];
    self.refreshControl = [[UIRefreshControl alloc] init];
    [self.refreshControl addTarget:self action:@selector(loadApps) forControlEvents:UIControlEventValueChanged];
    [self loadApps];
}

- (void)viewWillAppear:(BOOL)animated
{
    [super viewWillAppear:animated];
    self.navigationController.navigationBarHidden = NO;
}

- (void)loadApps
{
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSArray *apps = [[K90 shared] apps];
        dispatch_async(dispatch_get_main_queue(), ^{
            self->_apps = apps;
            [self.tableView reloadData];
            [self.refreshControl endRefreshing];
        });
    });
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section
{
    return [_apps count];
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section
{
    NSUInteger injected = 0;
    for (NSDictionary *app in _apps) {
        if ([app[@"injected"] boolValue])
            injected++;
    }
    return [NSString stringWithFormat:@"%lu/%lu 已注入", (unsigned long)injected, (unsigned long)[_apps count]];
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
    NSDictionary *app = _apps[indexPath.row];
    BOOL injected = [app[@"injected"] boolValue];
    cell.textLabel.text = app[@"name"];
    cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · %@", app[@"bundle"], injected ? @"已注入" : @"未注入"];
    cell.detailTextLabel.textColor = injected ? DPGreen() : DPDimColor();
    cell.selectionStyle = UITableViewCellSelectionStyleNone;

    UIImage *icon = nil;
    NSString *iconPath = app[@"icon"];
    if ([iconPath length])
        icon = [UIImage imageWithContentsOfFile:iconPath];
    cell.imageView.image = DPResizedImage(icon, CGSizeMake(34, 34));
    cell.imageView.layer.cornerRadius = 8.0;
    cell.imageView.layer.masksToBounds = YES;
    cell.imageView.backgroundColor = icon ? [UIColor clearColor] : DPHexColor(0x232336);

    UISwitch *toggle = [[UISwitch alloc] initWithFrame:CGRectZero];
    toggle.onTintColor = DPPurple();
    toggle.on = injected;
    toggle.userInteractionEnabled = NO;
    cell.accessoryView = toggle;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath
{
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.row >= (NSInteger)[_apps count])
        return;
    NSDictionary *app = _apps[indexPath.row];
    if ([_busy containsObject:app[@"bundle"]])
        return;
    [self setApp:app enabled:![app[@"injected"] boolValue]];
}

- (void)setApp:(NSDictionary *)app enabled:(BOOL)inject
{
    NSString *binary = app[@"binary"];
    NSString *bundle = app[@"bundle"];
    if (!DPNameIsSafe(binary) || !DPNameIsSafe(bundle) || !DPNameIsSafe(app[@"exe"])) {
        return;
    }
    [_busy addObject:bundle];
    [self.tableView reloadData];

    NSString *command = nil;
    if (inject) {
        command = [NSString stringWithFormat:
                   @"B='%@'; K='/var/jb/var/backups/k90tweak/%@'; mkdir -p \"$K\"; [ -f \"$K/%@.orig\" ] || cp -p \"$B\" \"$K/%@.orig\"; T=$(mktemp /var/jb/var/tmp/ents.XXXXXX); ldid -e \"$B\" > \"$T\" 2>/dev/null; /var/jb/usr/bin/k90inject \"$B\" /var/jb/usr/lib/TweakLoader.dylib && { if [ -s \"$T\" ]; then ldid -S\"$T\" \"$B\"; else ldid -S \"$B\"; fi; }; S=$?; rm -f \"$T\"; exit $S",
                   binary, bundle, app[@"exe"], app[@"exe"]];
    } else {
        command = [NSString stringWithFormat:
                   @"B='%@'; O='/var/jb/var/backups/k90tweak/%@/%@.orig'; if [ -f \"$O\" ]; then cp -p \"$O\" \"$B\" && ldid -S \"$B\"; else echo '没有找到原始二进制备份，请重装该 App 后再试'; exit 3; fi",
                   binary, bundle, app[@"exe"]];
    }

    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSDictionary *reply = [[K90 shared] request:command timeout:60.0];
        int status = [reply[@"status"] intValue];
        dispatch_async(dispatch_get_main_queue(), ^{
            [self->_busy removeObject:bundle];
            if (status != 0) {
                NSString *text = [reply[@"err"] length] ? reply[@"err"] : reply[@"out"];
                UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"操作失败"
                                                                               message:text ?: @""
                                                                        preferredStyle:UIAlertControllerStyleAlert];
                [alert addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
                [self presentViewController:alert animated:YES completion:nil];
            }
            [self loadApps];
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
    self.title = @"日志";
    self.view.backgroundColor = DPHexColor(0x06060C);
    _names = [[K90 shared] logNames];

    _picker = [[UISegmentedControl alloc] initWithItems:_names];
    _picker.selectedSegmentIndex = 0;
    _picker.selectedSegmentTintColor = DPPurple();
    _picker.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.06];
    [_picker setTitleTextAttributes:@{ NSForegroundColorAttributeName: [UIColor whiteColor] }
                           forState:UIControlStateSelected];
    [_picker setTitleTextAttributes:@{ NSForegroundColorAttributeName: DPDimColor() }
                           forState:UIControlStateNormal];
    [_picker addTarget:self action:@selector(reloadLog) forControlEvents:UIControlEventValueChanged];
    [self.view addSubview:_picker];

    _console = [[UITextView alloc] initWithFrame:CGRectZero];
    _console.backgroundColor = DPHexColor(0x0C0C14);
    _console.textColor = DPHexColor(0x9BE8B8);
    _console.font = [UIFont fontWithName:@"Menlo" size:11] ?: [UIFont monospacedSystemFontOfSize:11 weight:UIFontWeightRegular];
    _console.editable = NO;
    _console.textContainerInset = UIEdgeInsetsMake(10, 10, 10, 10);
    _console.layer.cornerRadius = 14;
    _console.layer.masksToBounds = YES;
    [self.view addSubview:_console];
}

- (void)viewWillAppear:(BOOL)animated
{
    [super viewWillAppear:animated];
    self.navigationController.navigationBarHidden = NO;
    [self reloadLog];
    _timer = [NSTimer scheduledTimerWithTimeInterval:2.0 target:self selector:@selector(reloadLog) userInfo:nil repeats:YES];
}

- (void)viewWillDisappear:(BOOL)animated
{
    [super viewWillDisappear:animated];
    [_timer invalidate];
    _timer = nil;
}

- (void)viewDidLayoutSubviews
{
    [super viewDidLayoutSubviews];
    CGFloat width = self.view.bounds.size.width;
    CGFloat top = self.view.safeAreaInsets.top + 10;
    _picker.frame = CGRectMake(16, top, width - 32, 34);
    _console.frame = CGRectMake(16, CGRectGetMaxY(_picker.frame) + 12, width - 32,
                                self.view.bounds.size.height - self.view.safeAreaInsets.bottom - CGRectGetMaxY(_picker.frame) - 22);
}

- (void)reloadLog
{
    NSInteger index = _picker.selectedSegmentIndex;
    if (index < 0 || index >= (NSInteger)[_names count])
        return;
    NSString *text = [[K90 shared] contentOfLog:_names[index]];
    if (![text length])
        text = @"（暂无日志）";
    BOOL atBottom = _console.contentOffset.y + _console.bounds.size.height >= _console.contentSize.height - 24;
    _console.text = text;
    if (atBottom) {
        NSRange end = NSMakeRange([text length], 0);
        [_console scrollRangeToVisible:end];
    }
}

@end
