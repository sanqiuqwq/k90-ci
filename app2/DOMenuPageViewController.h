//
//  DOMenuPageViewController.h
//  Dopamine (HackiOS port)
//
//  Tiny base class for the list style pages: a scroll view holding a
//  Dopamine action menu per section.
//

#import <UIKit/UIKit.h>
#import "DOActionMenuView.h"
#import "DOGlobalAppearance.h"
#import "DOThemeManager.h"

@interface DOMenuPageViewController : UIViewController <DOActionMenuDelegate>

@property (nonatomic) UIScrollView *scrollView;
@property (nonatomic) UIStackView *stackView;

- (void)rebuildContent;
- (void)prepareRebuild;
- (void)addTitle:(NSString *)title;
- (void)addSectionWithActions:(NSArray<UIAction *> *)actions;

@end
