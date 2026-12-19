//
//  DOMenuPageViewController.m
//  Dopamine (HackiOS port)
//

#import "DOMenuPageViewController.h"

@implementation DOMenuPageViewController

- (void)viewDidLoad
{
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor clearColor];

    self.scrollView = [[UIScrollView alloc] init];
    self.scrollView.translatesAutoresizingMaskIntoConstraints = NO;
    self.scrollView.showsVerticalScrollIndicator = NO;
    self.scrollView.alwaysBounceVertical = YES;
    [self.view addSubview:self.scrollView];

    [NSLayoutConstraint activateConstraints:@[
        [self.scrollView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.scrollView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.scrollView.topAnchor constraintEqualToAnchor:self.view.topAnchor],
        [self.scrollView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
    ]];

    self.stackView = [[UIStackView alloc] init];
    self.stackView.axis = UILayoutConstraintAxisVertical;
    self.stackView.spacing = 22;
    self.stackView.translatesAutoresizingMaskIntoConstraints = NO;
    [self.scrollView addSubview:self.stackView];

    [NSLayoutConstraint activateConstraints:@[
        [self.stackView.leadingAnchor constraintEqualToAnchor:self.scrollView.contentLayoutGuide.leadingAnchor],
        [self.stackView.trailingAnchor constraintEqualToAnchor:self.scrollView.contentLayoutGuide.trailingAnchor],
        [self.stackView.topAnchor constraintEqualToAnchor:self.scrollView.contentLayoutGuide.topAnchor constant:20],
        [self.stackView.bottomAnchor constraintEqualToAnchor:self.scrollView.contentLayoutGuide.bottomAnchor constant:-20],
        [self.stackView.widthAnchor constraintEqualToAnchor:self.scrollView.frameLayoutGuide.widthAnchor],
    ]];

    [self rebuildContent];
}

- (void)viewWillAppear:(BOOL)animated
{
    [super viewWillAppear:animated];
    [self rebuildContent];
}

- (void)rebuildContent
{
}

- (void)prepareRebuild
{
    for (UIView *view in [self.stackView.arrangedSubviews copy]) {
        [self.stackView removeArrangedSubview:view];
        [view removeFromSuperview];
    }
}

- (UILabel *)titleLabel:(NSString *)text
{
    UILabel *label = [[UILabel alloc] init];
    label.text = text;
    label.textColor = [UIColor whiteColor];
    label.font = [UIFont systemFontOfSize:22 weight:UIFontWeightBold];
    label.translatesAutoresizingMaskIntoConstraints = NO;
    return label;
}

- (void)addSectionWithActions:(NSArray<UIAction *> *)actions
{
    if (![actions count])
        return;

    DOActionMenuView *menu = [[DOActionMenuView alloc] initWithActions:actions delegate:self];
    menu.translatesAutoresizingMaskIntoConstraints = NO;
    [self.stackView addArrangedSubview:menu];

    CGFloat padding = [DOGlobalAppearance isSmallDevice] ? 16 : 20;
    [NSLayoutConstraint activateConstraints:@[
        [menu.leadingAnchor constraintEqualToAnchor:self.stackView.leadingAnchor constant:padding],
        [menu.trailingAnchor constraintEqualToAnchor:self.stackView.trailingAnchor constant:-padding],
    ]];
}

- (void)addTitle:(NSString *)title
{
    UILabel *label = [self titleLabel:title];
    [self.stackView addArrangedSubview:label];
    CGFloat padding = [DOGlobalAppearance isSmallDevice] ? 16 : 20;
    [NSLayoutConstraint activateConstraints:@[
        [label.leadingAnchor constraintEqualToAnchor:self.stackView.leadingAnchor constant:padding + 4],
        [label.trailingAnchor constraintEqualToAnchor:self.stackView.trailingAnchor constant:-padding],
    ]];
}

#pragma mark - DOActionMenuDelegate

- (BOOL)actionMenuShowsChevronForAction:(UIAction *)action
{
    return NO;
}

- (BOOL)actionMenuActionIsEnabled:(UIAction *)action
{
    return YES;
}

@end
