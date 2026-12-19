//
//  DOJailbreakButton.h
//  Dopamine (HackiOS port)
//
//  Upstream version expands into a full screen log view while jailbreaking.
//  This port keeps the same look but the action is a plain tap target.
//

#import <UIKit/UIKit.h>
#import "DOActionMenuButton.h"

NS_ASSUME_NONNULL_BEGIN

@interface DOJailbreakButton : UIView

@property (nonatomic) DOActionMenuButton *button;

- (instancetype)initWithAction:(UIAction *)action;

- (void)setEnabled:(BOOL)enabled;
- (BOOL)isEnabled;

@end

NS_ASSUME_NONNULL_END
