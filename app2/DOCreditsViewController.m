//
//  DOCreditsViewController.m
//  Dopamine (HackiOS port)
//

#import "DOCreditsViewController.h"
#import "DOUIManager.h"

@implementation DOCreditsViewController

- (void)rebuildContent
{
    [self prepareRebuild];
    [self addTitle:DOLocalizedString(@"Menu_Credits_Title")];

    UIImageSymbolConfiguration *iconConfig = [DOGlobalAppearance smallIconImageConfiguration];

    [self addSectionWithActions:@[
        [UIAction actionWithTitle:@"opa334 · Dopamine" image:[UIImage systemImageNamed:@"heart.fill" withConfiguration:iconConfig] identifier:@"status-dopamine" handler:nil],
        [UIAction actionWithTitle:@"évelyne · ElleKit" image:[UIImage systemImageNamed:@"shippingbox.fill" withConfiguration:iconConfig] identifier:@"status-ellekit" handler:nil],
        [UIAction actionWithTitle:@"annibale · Root Channel" image:[UIImage systemImageNamed:@"terminal.fill" withConfiguration:iconConfig] identifier:@"status-annibale" handler:nil],
    ]];

    [self addSectionWithActions:@[
        [UIAction actionWithTitle:@"HackiOS on REDMI K90" image:[UIImage systemImageNamed:@"iphone.gen3" withConfiguration:iconConfig] identifier:@"status-device" handler:nil],
    ]];
}

- (BOOL)actionMenuShowsChevronForAction:(UIAction *)action
{
    return NO;
}

- (BOOL)actionMenuActionIsEnabled:(UIAction *)action
{
    return NO;
}

@end
