#import <UIKit/UIKit.h>

typedef NS_ENUM(NSInteger, DPRingState) {
    DPRingStateUnknown = 0,
    DPRingStateOnline,
    DPRingStateOffline,
};

UIColor *DPHexColor(NSUInteger rgb);
UIColor *DPDimColor(void);
UIColor *DPPurple(void);
UIColor *DPGreen(void);

@interface DPBackdropView : UIView
@end

@interface DPRingButton : UIControl

@property (nonatomic, assign) DPRingState ringState;
@property (nonatomic, assign, getter=isBusy) BOOL busy;
@property (nonatomic, copy) NSString *statusText;
@property (nonatomic, copy) NSString *detailText;

@end

@interface DPPillButton : UIButton

+ (instancetype)buttonWithTitle:(NSString *)title filled:(BOOL)filled;

@end

@interface DPCell : UITableViewCell
@end

UIImage *DPResizedImage(UIImage *image, CGSize size);
