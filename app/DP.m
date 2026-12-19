#import "DP.h"
#import <math.h>

UIColor *DPHexColor(NSUInteger rgb)
{
    return [UIColor colorWithRed:((rgb >> 16) & 0xFF) / 255.0
                           green:((rgb >> 8) & 0xFF) / 255.0
                            blue:(rgb & 0xFF) / 255.0
                           alpha:1.0];
}

UIColor *DPDimColor(void)
{
    return [UIColor colorWithWhite:1.0 alpha:0.52];
}

UIColor *DPPurple(void)
{
    return DPHexColor(0x7C5CFF);
}

UIColor *DPGreen(void)
{
    return DPHexColor(0x3DDC97);
}

UIImage *DPResizedImage(UIImage *image, CGSize size)
{
    if (!image)
        return nil;
    UIGraphicsBeginImageContextWithOptions(size, NO, 0);
    [image drawInRect:CGRectMake(0, 0, size.width, size.height)];
    UIImage *result = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return result;
}

#pragma mark - backdrop

@implementation DPBackdropView {
    CAGradientLayer *_base;
    UIView *_glowTop;
    UIView *_glowBottom;
}

- (instancetype)initWithFrame:(CGRect)frame
{
    self = [super initWithFrame:frame];
    if (!self)
        return nil;
    self.userInteractionEnabled = NO;

    _base = [CAGradientLayer layer];
    _base.colors = @[ (id)DPHexColor(0x06060C).CGColor,
                      (id)DPHexColor(0x12122A).CGColor,
                      (id)DPHexColor(0x08080F).CGColor ];
    _base.locations = @[ @0.0, @0.52, @1.0 ];
    [self.layer addSublayer:_base];

    _glowTop = [self glowWithColor:DPHexColor(0x6A4BFF) diameter:560];
    _glowBottom = [self glowWithColor:DPHexColor(0xFF3D8B) diameter:480];
    [self addSubview:_glowTop];
    [self addSubview:_glowBottom];

    for (UIView *glow in @[ _glowTop, _glowBottom ]) {
        CABasicAnimation *pulse = [CABasicAnimation animationWithKeyPath:@"opacity"];
        pulse.fromValue = @0.65;
        pulse.toValue = @1.0;
        pulse.duration = 4.5;
        pulse.autoreverses = YES;
        pulse.repeatCount = HUGE_VALF;
        [glow.layer addAnimation:pulse forKey:@"pulse"];
    }
    return self;
}

- (UIView *)glowWithColor:(UIColor *)color diameter:(CGFloat)diameter
{
    UIView *view = [[UIView alloc] initWithFrame:CGRectMake(0, 0, diameter, diameter)];
    view.userInteractionEnabled = NO;
    CAGradientLayer *gradient = [CAGradientLayer layer];
    gradient.type = kCAGradientLayerRadial;
    gradient.colors = @[ (id)[color colorWithAlphaComponent:0.50].CGColor,
                         (id)[color colorWithAlphaComponent:0.0].CGColor ];
    gradient.locations = @[ @0.0, @1.0 ];
    gradient.startPoint = CGPointMake(0.5, 0.5);
    gradient.endPoint = CGPointMake(1.0, 1.0);
    gradient.frame = view.bounds;
    [view.layer addSublayer:gradient];
    return view;
}

- (void)layoutSubviews
{
    [super layoutSubviews];
    _base.frame = self.bounds;
    CGSize size = self.bounds.size;
    _glowTop.center = CGPointMake(size.width * 0.12, size.height * 0.16);
    _glowBottom.center = CGPointMake(size.width * 0.96, size.height * 0.92);
}

@end

#pragma mark - ring button

@implementation DPRingButton {
    CAGradientLayer *_ring;
    CAShapeLayer *_ringMask;
    UIView *_inner;
    UILabel *_title;
    UILabel *_sub;
    CAShapeLayer *_spinner;
}

- (instancetype)initWithFrame:(CGRect)frame
{
    self = [super initWithFrame:frame];
    if (!self)
        return nil;

    _ring = [CAGradientLayer layer];
    _ring.type = kCAGradientLayerConic;
    _ring.startPoint = CGPointMake(0.5, 0.5);
    _ring.endPoint = CGPointMake(0.5, 0.0);
    _ring.locations = @[ @0.0, @0.2, @0.4, @0.6, @0.8, @1.0 ];
    [self.layer addSublayer:_ring];

    _ringMask = [CAShapeLayer layer];
    _ringMask.fillColor = [UIColor clearColor].CGColor;
    _ringMask.strokeColor = [UIColor whiteColor].CGColor;
    _ringMask.lineWidth = 9.0;
    _ring.mask = _ringMask;

    _inner = [[UIView alloc] initWithFrame:CGRectZero];
    _inner.backgroundColor = [UIColor colorWithWhite:0.045 alpha:0.94];
    _inner.userInteractionEnabled = NO;
    [self addSubview:_inner];

    _title = [[UILabel alloc] initWithFrame:CGRectZero];
    _title.textAlignment = NSTextAlignmentCenter;
    _title.textColor = [UIColor whiteColor];
    _title.font = [UIFont systemFontOfSize:29 weight:UIFontWeightBold];
    _title.adjustsFontSizeToFitWidth = YES;
    _title.minimumScaleFactor = 0.6;
    [self addSubview:_title];

    _sub = [[UILabel alloc] initWithFrame:CGRectZero];
    _sub.textAlignment = NSTextAlignmentCenter;
    _sub.textColor = DPDimColor();
    _sub.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
    [self addSubview:_sub];

    _spinner = [CAShapeLayer layer];
    _spinner.fillColor = [UIColor clearColor].CGColor;
    _spinner.strokeColor = [UIColor colorWithWhite:1.0 alpha:0.55].CGColor;
    _spinner.lineWidth = 3.0;
    _spinner.strokeStart = 0.0;
    _spinner.strokeEnd = 0.18;
    _spinner.hidden = YES;
    [self.layer addSublayer:_spinner];

    self.layer.shadowColor = DPPurple().CGColor;
    self.layer.shadowOpacity = 0.45;
    self.layer.shadowRadius = 26;
    self.layer.shadowOffset = CGSizeZero;

    [self addTarget:self action:@selector(pressDown) forControlEvents:UIControlEventTouchDown];
    [self addTarget:self action:@selector(pressUp) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];

    [self applyState];
    return self;
}

- (void)layoutSubviews
{
    [super layoutSubviews];
    CGRect bounds = self.bounds;
    CGFloat lineWidth = 9.0;
    CGRect oval = CGRectInset(bounds, lineWidth / 2.0 + 0.5, lineWidth / 2.0 + 0.5);
    _ring.frame = bounds;
    _ringMask.frame = bounds;
    _ringMask.lineWidth = lineWidth;
    _ringMask.path = [UIBezierPath bezierPathWithOvalInRect:oval].CGPath;

    _inner.frame = CGRectInset(bounds, 17, 17);
    _inner.layer.cornerRadius = _inner.bounds.size.width / 2.0;

    _title.frame = CGRectMake(10, bounds.size.height / 2.0 - 38, bounds.size.width - 20, 44);
    _sub.frame = CGRectMake(10, bounds.size.height / 2.0 + 8, bounds.size.width - 20, 18);

    _spinner.frame = bounds;
    _spinner.path = [UIBezierPath bezierPathWithOvalInRect:CGRectInset(bounds, 40, 40)].CGPath;

    self.layer.shadowPath = [UIBezierPath bezierPathWithOvalInRect:bounds].CGPath;
}

- (void)setRingState:(DPRingState)ringState
{
    _ringState = ringState;
    [self applyState];
}

- (void)applyState
{
    NSArray *colors = nil;
    switch (_ringState) {
        case DPRingStateOnline:
            colors = @[ DPHexColor(0x35F0C0), DPHexColor(0x3B82F6), DPHexColor(0xA855F7),
                        DPHexColor(0xEC4899), DPHexColor(0x35F0C0) ];
            self.layer.shadowColor = DPPurple().CGColor;
            self.layer.shadowOpacity = 0.45;
            break;
        case DPRingStateOffline:
            colors = @[ DPHexColor(0xFF6B6B), DPHexColor(0xB91C1C), DPHexColor(0x7F1D1D),
                        DPHexColor(0xB91C1C), DPHexColor(0xFF6B6B) ];
            self.layer.shadowColor = DPHexColor(0xFF6B6B).CGColor;
            self.layer.shadowOpacity = 0.30;
            break;
        default:
            colors = @[ DPHexColor(0x4B5563), DPHexColor(0x374151), DPHexColor(0x4B5563),
                        DPHexColor(0x374151), DPHexColor(0x4B5563) ];
            self.layer.shadowColor = DPHexColor(0x4B5563).CGColor;
            self.layer.shadowOpacity = 0.22;
            break;
    }
    NSMutableArray *cg = [NSMutableArray array];
    for (UIColor *color in colors)
        [cg addObject:(id)color.CGColor];
    _ring.colors = cg;
    if (_ringState == DPRingStateOnline) {
        if (![_ring animationForKey:@"drift"]) {
            CABasicAnimation *drift = [CABasicAnimation animationWithKeyPath:@"transform.rotation.z"];
            drift.fromValue = @0.0;
            drift.toValue = @(M_PI * 2.0);
            drift.duration = 18.0;
            drift.repeatCount = HUGE_VALF;
            [_ring addAnimation:drift forKey:@"drift"];
        }
    } else {
        [_ring removeAnimationForKey:@"drift"];
    }
}

- (void)setBusy:(BOOL)busy
{
    _busy = busy;
    _spinner.hidden = !busy;
    if (busy) {
        CABasicAnimation *spin = [CABasicAnimation animationWithKeyPath:@"transform.rotation.z"];
        spin.fromValue = @0.0;
        spin.toValue = @(M_PI * 2.0);
        spin.duration = 1.1;
        spin.repeatCount = HUGE_VALF;
        [_spinner addAnimation:spin forKey:@"spin"];
    } else {
        [_spinner removeAnimationForKey:@"spin"];
    }
}

- (void)setStatusText:(NSString *)statusText
{
    _statusText = [statusText copy];
    _title.text = statusText;
}

- (void)setDetailText:(NSString *)detailText
{
    _detailText = [detailText copy];
    _sub.text = detailText;
}

- (void)pressDown
{
    [UIView animateWithDuration:0.12 animations:^{
        self.transform = CGAffineTransformMakeScale(0.965, 0.965);
    }];
}

- (void)pressUp
{
    [UIView animateWithDuration:0.22 animations:^{
        self.transform = CGAffineTransformIdentity;
    }];
}

@end

#pragma mark - pill button

@implementation DPPillButton

+ (instancetype)buttonWithTitle:(NSString *)title filled:(BOOL)filled
{
    DPPillButton *button = [self buttonWithType:UIButtonTypeCustom];
    [button setTitle:title forState:UIControlStateNormal];
    button.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    button.layer.cornerRadius = 23;
    button.layer.masksToBounds = YES;
    if (filled) {
        button.backgroundColor = DPPurple();
        [button setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    } else {
        button.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.07];
        button.layer.borderWidth = 1.0;
        button.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.14].CGColor;
        [button setTitleColor:DPHexColor(0xEDEDF5) forState:UIControlStateNormal];
    }
    return button;
}

@end

#pragma mark - cell

@implementation DPCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier
{
    self = [super initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:reuseIdentifier];
    if (!self)
        return nil;
    self.backgroundColor = DPHexColor(0x16161F);
    self.textLabel.textColor = [UIColor whiteColor];
    self.textLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightMedium];
    self.detailTextLabel.textColor = DPDimColor();
    self.detailTextLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
    self.detailTextLabel.numberOfLines = 2;
    UIView *selected = [[UIView alloc] initWithFrame:CGRectZero];
    selected.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.06];
    self.selectedBackgroundView = selected;
    return self;
}

@end
