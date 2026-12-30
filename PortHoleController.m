#import "PortHoleController.h"
#import <QuartzCore/QuartzCore.h>
#import <CoreGraphics/CoreGraphics.h>
#import <objc/runtime.h>

static NSString *const kPortHoleLog = @"[PortHole]";
static NSInteger const kPortHoleButtonTag = 0x504F5254; // 'PORT'

#pragma mark - Button

@interface PortHoleButton : UIButton
@end

@implementation PortHoleButton

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor colorWithWhite:0.06 alpha:0.92];
        self.layer.cornerRadius = frame.size.width / 2.0;
        self.layer.borderWidth = 1.0;
        self.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.22].CGColor;
        self.layer.shadowColor = [UIColor colorWithRed:0.45 green:0.65 blue:1.0 alpha:1.0].CGColor;
        self.layer.shadowOpacity = 0.55;
        self.layer.shadowRadius = 12.0;
        self.layer.shadowOffset = CGSizeZero;
        [self buildIcon];
        self.accessibilityLabel = @"Spawn black hole";
        self.accessibilityHint = @"Sucks in Home Screen apps and spits them back out";
    }
    return self;
}

- (void)buildIcon {
    // Dark core + glowing accretion ring, drawn with Core Animation so no image asset is needed.
    CGRect b = self.bounds;
    CGFloat s = b.size.width;
    CALayer *core = [CALayer layer];
    core.frame = CGRectInset(b, s * 0.27, s * 0.27);
    core.cornerRadius = core.frame.size.width / 2.0;
    core.backgroundColor = [UIColor blackColor].CGColor;
    core.shadowColor = [UIColor colorWithRed:0.45 green:0.72 blue:1.0 alpha:1.0].CGColor;
    core.shadowOpacity = 0.95;
    core.shadowRadius = s * 0.12;
    core.shadowOffset = CGSizeZero;
    core.name = @"core";
    [self.layer addSublayer:core];

    CAShapeLayer *ring = [CAShapeLayer layer];
    ring.frame = self.bounds;
    UIBezierPath *p = [UIBezierPath bezierPathWithOvalInRect:CGRectInset(b, s * 0.18, s * 0.18)];
    ring.path = p.CGPath;
    ring.fillColor = [UIColor clearColor].CGColor;
    ring.strokeColor = [UIColor colorWithRed:0.95 green:0.55 blue:0.35 alpha:0.95].CGColor;
    ring.lineWidth = MAX(2.0, s * 0.055);
    ring.lineCap = kCALineCapRound;
    ring.strokeStart = 0.04;
    ring.strokeEnd = 0.72;
    ring.name = @"ring";
    [self.layer addSublayer:ring];

    CAShapeLayer *inner = [CAShapeLayer layer];
    inner.frame = self.bounds;
    inner.path = [UIBezierPath bezierPathWithOvalInRect:CGRectInset(b, s * 0.30, s * 0.30)].CGPath;
    inner.fillColor = [UIColor clearColor].CGColor;
    inner.strokeColor = [UIColor colorWithRed:0.42 green:0.70 blue:1.0 alpha:0.8].CGColor;
    inner.lineWidth = MAX(1.5, s * 0.032);
    inner.lineCap = kCALineCapRound;
    inner.strokeStart = 0.15;
    inner.strokeEnd = 0.6;
    inner.name = @"inner";
    [self.layer addSublayer:inner];

    CABasicAnimation *spin = [CABasicAnimation animationWithKeyPath:@"transform.rotation.z"];
    spin.fromValue = @0.0;
    spin.toValue = @(M_PI * 2.0);
    spin.duration = 7.0;
    spin.repeatCount = HUGE_VALF;
    [ring addAnimation:spin forKey:@"port.ring.spin"];

    CABasicAnimation *spin2 = [CABasicAnimation animationWithKeyPath:@"transform.rotation.z"];
    spin2.fromValue = @0.0;
    spin2.toValue = @(-M_PI * 2.0);
    spin2.duration = 4.5;
    spin2.repeatCount = HUGE_VALF;
    [inner addAnimation:spin2 forKey:@"port.inner.spin"];
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    self.alpha = highlighted ? 0.72 : 1.0;
    self.transform = highlighted ? CGAffineTransformMakeScale(0.94, 0.94) : CGAffineTransformIdentity;
}

@end

#pragma mark - Black hole view

@interface PortHoleView : UIView
@property (nonatomic, strong) CAGradientLayer *glowLayer;
@property (nonatomic, strong) CAShapeLayer *ringLayer;
@property (nonatomic, strong) CAShapeLayer *ring2Layer;
@property (nonatomic, strong) NSMutableArray<CALayer *> *particles;
- (void)startAnimations;
- (void)stopAnimations;
@end

@implementation PortHoleView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.userInteractionEnabled = NO;
        self.layer.masksToBounds = NO;

        self.glowLayer = [CAGradientLayer layer];
        self.glowLayer.type = kCAGradientLayerRadial;
        self.glowLayer.startPoint = CGPointMake(0.5, 0.5);
        self.glowLayer.endPoint = CGPointMake(1.0, 1.0);
        self.glowLayer.colors = @[
            (id)[UIColor colorWithRed:0.0 green:0.0 blue:0.0 alpha:1.0].CGColor,
            (id)[UIColor colorWithRed:0.42 green:0.18 blue:0.62 alpha:0.92].CGColor,
            (id)[UIColor colorWithRed:0.20 green:0.52 blue:0.95 alpha:0.72].CGColor,
            (id)[UIColor colorWithRed:0.90 green:0.42 blue:0.25 alpha:0.32].CGColor,
            (id)[UIColor clearColor].CGColor
        ];
        self.glowLayer.locations = @[@0.0, @0.25, @0.47, @0.68, @1.0];
        [self.layer addSublayer:self.glowLayer];

        self.ringLayer = [CAShapeLayer layer];
        self.ringLayer.fillColor = [UIColor clearColor].CGColor;
        self.ringLayer.strokeColor = [UIColor colorWithRed:1.0 green:0.64 blue:0.42 alpha:0.92].CGColor;
        self.ringLayer.lineWidth = 4.0;
        self.ringLayer.lineCap = kCALineCapRound;
        self.ringLayer.strokeStart = 0.02;
        self.ringLayer.strokeEnd = 0.76;
        [self.layer addSublayer:self.ringLayer];

        self.ring2Layer = [CAShapeLayer layer];
        self.ring2Layer.fillColor = [UIColor clearColor].CGColor;
        self.ring2Layer.strokeColor = [UIColor colorWithRed:0.55 green:0.75 blue:1.0 alpha:0.82].CGColor;
        self.ring2Layer.lineWidth = 2.4;
        self.ring2Layer.lineCap = kCALineCapRound;
        self.ring2Layer.strokeStart = 0.2;
        self.ring2Layer.strokeEnd = 0.62;
        [self.layer addSublayer:self.ring2Layer];

        self.particles = [NSMutableArray array];
        for (int i = 0; i < 14; i++) {
            CAShapeLayer *p = [CAShapeLayer layer];
            CGFloat r = (i % 3 == 0) ? 2.0 : 1.2;
            p.path = [UIBezierPath bezierPathWithOvalInRect:CGRectMake(-r, -r, r * 2, r * 2)].CGPath;
            p.fillColor = (i % 2 == 0)
                ? [UIColor colorWithRed:0.65 green:0.85 blue:1.0 alpha:0.85].CGColor
                : [UIColor colorWithRed:1.0 green:0.68 blue:0.48 alpha:0.75].CGColor;
            [self.layer addSublayer:p];
            [self.particles addObject:p];
        }
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.glowLayer.frame = self.bounds;
    CGRect ringRect = CGRectInset(self.bounds, 10.0, 10.0);
    self.ringLayer.frame = self.bounds;
    self.ringLayer.path = [UIBezierPath bezierPathWithOvalInRect:ringRect].CGPath;
    self.ring2Layer.frame = self.bounds;
    self.ring2Layer.path = [UIBezierPath bezierPathWithOvalInRect:CGRectInset(self.bounds, 24.0, 24.0)].CGPath;
    // Particles on two counter-rotating orbits around the center.
    CGFloat cx = self.bounds.size.width / 2.0;
    CGFloat cy = self.bounds.size.height / 2.0;
    for (NSUInteger i = 0; i < self.particles.count; i++) {
        CALayer *p = self.particles[i];
        CGFloat angle = (CGFloat)i * (M_PI * 2.0 / (CGFloat)self.particles.count);
        CGFloat radius = (i % 2 == 0) ? self.bounds.size.width * 0.45 : self.bounds.size.width * 0.34;
        p.position = CGPointMake(cx + cos(angle) * radius, cy + sin(angle) * radius);
    }
}

- (void)startAnimations {
    CABasicAnimation *a = [CABasicAnimation animationWithKeyPath:@"transform.rotation.z"];
    a.fromValue = @0.0; a.toValue = @(M_PI * 2.0); a.duration = 2.2; a.repeatCount = HUGE_VALF;
    [self.ringLayer addAnimation:a forKey:@"port.hole.ring"];

    CABasicAnimation *b = [CABasicAnimation animationWithKeyPath:@"transform.rotation.z"];
    b.fromValue = @0.0; b.toValue = @(-M_PI * 2.0); b.duration = 1.35; b.repeatCount = HUGE_VALF;
    [self.ring2Layer addAnimation:b forKey:@"port.hole.ring2"];

    for (NSUInteger i = 0; i < self.particles.count; i++) {
        CALayer *p = self.particles[i];
        CABasicAnimation *orbit = [CABasicAnimation animationWithKeyPath:@"position"];
        // Circular orbit around the hole's center via a keyframe path.
        CGFloat cx = self.bounds.size.width / 2.0;
        CGFloat cy = self.bounds.size.height / 2.0;
        CGFloat radius = (i % 2 == 0) ? self.bounds.size.width * 0.45 : self.bounds.size.width * 0.34;
        UIBezierPath *path = [UIBezierPath bezierPathWithArcCenter:CGPointMake(cx, cy) radius:radius startAngle:(CGFloat)i * 0.45 endAngle:(CGFloat)i * 0.45 + (CGFloat)M_PI * 2.0 clockwise:(i % 2 == 0)];
        CAKeyframeAnimation *k = [CAKeyframeAnimation animationWithKeyPath:@"position"];
        k.path = path.CGPath;
        k.duration = (i % 2 == 0) ? 2.4 : 1.7;
        k.repeatCount = HUGE_VALF;
        k.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionLinear];
        [p addAnimation:k forKey:@"port.particle.orbit"];
    }

    CABasicAnimation *pulse = [CABasicAnimation animationWithKeyPath:@"transform.scale"];
    pulse.fromValue = @(0.97); pulse.toValue = @(1.03); pulse.duration = 0.65;
    pulse.autoreverses = YES; pulse.repeatCount = HUGE_VALF;
    [self.glowLayer addAnimation:pulse forKey:@"port.hole.pulse"];
}

- (void)stopAnimations {
    [self.layer removeAllAnimations];
    [self.ringLayer removeAllAnimations];
    [self.ring2Layer removeAllAnimations];
    [self.glowLayer removeAllAnimations];
    for (CALayer *p in self.particles) [p removeAllAnimations];
}

@end

#pragma mark - Controller

@interface PortHoleController ()
@property (nonatomic, weak) UIView *homeView;
@property (nonatomic, weak) UIButton *button;
@end

@implementation PortHoleController {
    BOOL _animating;
    UIView *_overlay;
    NSMutableArray<UIView *> *_hiddenIcons;
    NSMutableArray<UIView *> *_snapshots;
}

+ (instancetype)shared {
    static PortHoleController *shared;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ shared = [[self alloc] init]; });
    return shared;
}

- (BOOL)isAnimating { return _animating; }

- (void)attachToHomeView:(UIView *)homeView {
    if (!homeView || !homeView.window) return;
    self.homeView = homeView;
    if (self.button && self.button.superview == homeView) {
        [self layoutIfAttached];
        return;
    }
    [self.button removeFromSuperview];

    CGFloat size = 50.0;
    PortHoleButton *b = [[PortHoleButton alloc] initWithFrame:CGRectMake(0, 0, size, size)];
    b.tag = kPortHoleButtonTag;
    b.translatesAutoresizingMaskIntoConstraints = YES;
    b.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleTopMargin;
    b.enabled = !_animating;
    [b addTarget:self action:@selector(buttonTapped:) forControlEvents:UIControlEventTouchUpInside];
    [homeView addSubview:b];
    self.button = b;
    [self layoutIfAttached];

    // Gentle entrance so it feels part of the Home Screen.
    b.alpha = 0.0;
    b.transform = CGAffineTransformMakeScale(0.6, 0.6);
    [UIView animateWithDuration:0.35 delay:0.15 usingSpringWithDamping:0.72 initialSpringVelocity:0.5 options:0 animations:^{
        b.alpha = 1.0;
        b.transform = CGAffineTransformIdentity;
    } completion:nil];
    NSLog(@"%@ attached Home Screen button", kPortHoleLog);
}

- (void)layoutIfAttached {
    UIView *home = self.homeView;
    UIButton *b = self.button;
    if (!home || !b || b.superview != home) return;
    CGSize s = b.bounds.size;
    CGFloat x = home.bounds.size.width - s.width - 18.0;
    CGFloat bottomSafe = 0.0;
    if (@available(iOS 11.0, *)) bottomSafe = home.safeAreaInsets.bottom;
    CGFloat y = home.bounds.size.height - bottomSafe - s.height - 142.0;
    if (y < 90.0) y = 90.0;
    b.frame = CGRectMake(round(x), round(y), s.width, s.height);
}

- (void)detach {
    [self cancelIfNeeded];
    [self.button removeFromSuperview];
    self.button = nil;
    self.homeView = nil;
}

- (void)buttonTapped:(UIButton *)sender {
    if (_animating) return; // hard guarantee: only one black hole at a time
    UIView *window = sender.window ?: self.homeView.window;
    if (!window) return;
    CGPoint spawn = [sender convertPoint:CGPointMake(sender.bounds.size.width / 2.0, sender.bounds.size.height / 2.0) toView:window];
    [self spawnInWindow:window spawnPoint:spawn];
}

- (void)cancelIfNeeded {
    if (!_overlay) return;
    _animating = NO;
    [_overlay.layer removeAllAnimations];
    [_overlay removeFromSuperview];
    _overlay = nil;
    [self restoreIcons];
    if (self.button) self.button.enabled = YES;
}

- (void)restoreIcons {
    for (UIView *icon in _hiddenIcons) {
        icon.layer.removeAllAnimations();
        icon.alpha = 1.0;
                    icon.transform = CGAffineTransformIdentity;
    }
    [_hiddenIcons removeAllObjects];
    for (UIView *snap in _snapshots) {
        [snap.layer removeAllAnimations];
        [snap removeFromSuperview];
    }
    [_snapshots removeAllObjects];
}

- (NSArray<UIView *> *)visibleIconViewsInWindow:(UIWindow *)window homeView:(UIView *)homeView {
    NSMutableArray<UIView *> *result = [NSMutableArray array];
    if (!homeView) return result;
    NSMutableArray<UIView *> *stack = [NSMutableArray arrayWithObject:homeView];
    while (stack.count > 0) {
        UIView *v = stack.lastObject;
        [stack removeLastObject];
        if (v.hidden || v.alpha < 0.05) continue;
        NSString *cls = NSStringFromClass(v.class);
        if ([cls containsString:@"SBIconView"]) {
            CGSize s = v.bounds.size;
            if (s.width >= 30.0 && s.width <= 110.0 && s.height >= 30.0 && s.height <= 110.0) {
                CGRect inWindow = [v convertRect:v.bounds toView:window];
                if (!CGRectIsEmpty(inWindow) && CGRectIntersectsRect(inWindow, window.bounds)) {
                    [result addObject:v];
                }
                continue; // don't collect nested label/badge views
            }
        }
        for (UIView *sub in v.subviews) [stack addObject:sub];
    }
    return result;
}

- (void)spawnInWindow:(UIWindow *)window spawnPoint:(CGPoint)spawnPoint {
    if (_animating) return;
    _animating = YES;
    if (self.button) self.button.enabled = NO;

    CGRect bounds = window.bounds;
    UIView *overlay = [[UIView alloc] initWithFrame:bounds];
    overlay.backgroundColor = [UIColor clearColor];
    overlay.userInteractionEnabled = NO;
    overlay.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [window addSubview:overlay];
    _overlay = overlay;
    _hiddenIcons = [NSMutableArray array];
    _snapshots = [NSMutableArray array];

    CGFloat holeDiameter = MIN(bounds.size.width, bounds.size.height) * 0.62;
    if (holeDiameter < 240.0) holeDiameter = 240.0;
    CGRect holeFrame = CGRectMake(0, 0, holeDiameter, holeDiameter);
    PortHoleView *hole = [[PortHoleView alloc] initWithFrame:holeFrame];
    CGPoint finalCenter = CGPointMake(CGRectGetMidX(bounds), CGRectGetMidY(bounds) + 12.0);
    hole.center = spawnPoint;
    hole.transform = CGAffineTransformMakeScale(0.05, 0.05);
    hole.alpha = 0.0;
    [overlay addSubview:hole];

    // Snapshot every visible icon before hiding it, then animate the snapshot into the hole.
    UIView *homeView = self.homeView;
    NSArray<UIView *> *icons = [self visibleIconViewsInWindow:window homeView:homeView];
    // Animate icons from the farthest to the nearest for a spiral feel.
    NSArray<UIView *> *ordered = [icons sortedArrayUsingComparator:^NSComparisonResult(UIView *a, UIView *b) {
        CGRect ra = [a convertRect:a.bounds toView:window];
        CGRect rb = [b convertRect:b.bounds toView:window];
        CGFloat da = hypot(CGRectGetMidX(ra) - finalCenter.x, CGRectGetMidY(ra) - finalCenter.y);
        CGFloat db = hypot(CGRectGetMidX(rb) - finalCenter.x, CGRectGetMidY(rb) - finalCenter.y);
        if (da > db) return NSOrderedAscending;
        if (da < db) return NSOrderedDescending;
        return NSOrderedSame;
    }];

    NSMutableArray<UIView *> *snaps = [NSMutableArray array];
    for (UIView *icon in ordered) {
        CGRect frameInWindow = [icon convertRect:icon.bounds toView:window];
        UIView *snap = [icon snapshotViewAfterScreenUpdates:NO];
        if (!snap) continue;
        snap.frame = frameInWindow;
        snap.userInteractionEnabled = NO;
        objc_setAssociatedObject(snap, "port.origin", [NSValue valueWithCGPoint:snap.center], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [overlay insertSubview:snap belowSubview:hole];
        [snaps addObject:snap];
        [_snapshots addObject:snap];
        icon.alpha = 0.0;
        [_hiddenIcons addObject:icon];
    }

    [hole startAnimations];
    [UIView animateWithDuration:0.38 delay:0.0 usingSpringWithDamping:0.68 initialSpringVelocity:0.7 options:UIViewAnimationOptionBeginFromCurrentState animations:^{
        hole.alpha = 1.0;
        hole.transform = CGAffineTransformIdentity;
        hole.center = finalCenter;
    } completion:^(BOOL finished) {
        // 1) Suck every snapshot into the hole along a curved path.
        [CATransaction begin];
        [CATransaction setCompletionBlock:^{
            // 2) Brief hold, then spit them back out with a springy bounce.
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.22 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                [self spitBackSnapshots:snaps toCenter:finalCenter hole:hole window:window overlay:overlay];
            });
        }];
        NSUInteger i = 0;
        for (UIView *snap in snaps) {
            CGPoint start = snap.center;
            CGPoint end = finalCenter;
            CGFloat dist = hypot(end.x - start.x, end.y - start.y);
            UIBezierPath *path = [UIBezierPath bezierPath];
            [path moveToPoint:start];
            // Sideways control point makes the icon spiral in rather than slide straight.
            CGFloat swirl = MAX(44.0, dist * 0.28) * ((i % 2 == 0) ? 1.0 : -1.0);
            CGPoint c1 = CGPointMake((start.x + end.x) / 2.0 - (end.y - start.y) / MAX(dist, 1.0) * swirl,
                                     (start.y + end.y) / 2.0 + (end.x - start.x) / MAX(dist, 1.0) * swirl);
            [path addQuadCurveToPoint:end controlPoint:c1];

            CAKeyframeAnimation *move = [CAKeyframeAnimation animationWithKeyPath:@"position"];
            move.path = path.CGPath;
            move.duration = 0.62;
            move.beginTime = CACurrentMediaTime() + MIN(0.55, 0.018 * i);
            move.fillMode = kCAFillModeBackwards;
            move.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseIn];

            CABasicAnimation *scale = [CABasicAnimation animationWithKeyPath:@"transform.scale"];
            scale.fromValue = @(1.0);
            scale.toValue = @(0.04);
            scale.duration = move.duration;
            scale.beginTime = move.beginTime;
            scale.fillMode = kCAFillModeBackwards;
            scale.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseIn];

            CABasicAnimation *spin = [CABasicAnimation animationWithKeyPath:@"transform.rotation.z"];
            spin.fromValue = @0.0;
            spin.toValue = @(M_PI * 2.0 * ((i % 2 == 0) ? 1.0 : -1.0));
            spin.duration = move.duration;
            spin.beginTime = move.beginTime;
            spin.fillMode = kCAFillModeBackwards;

            CAAnimationGroup *g = [CAAnimationGroup animation];
            g.animations = @[move, scale, spin];
            g.duration = move.duration + MIN(0.55, 0.018 * i);
            g.beginTime = CACurrentMediaTime();
            g.fillMode = kCAFillModeBoth;
            g.removedOnCompletion = NO;
            snap.layer.position = end;
            snap.layer.transform = CATransform3DMakeScale(0.04, 0.04, 1.0);
            g.delegate = (id)self;
            [snap.layer addAnimation:g forKey:@"port.suck"];
            i++;
        }
        [CATransaction commit];
    }];
}

- (void)spitBackSnapshots:(NSArray<UIView *> *)snaps toCenter:(CGPoint)center hole:(PortHoleView *)hole window:(UIWindow *)window overlay:(UIView *)overlay {
    // Expand the hole again for the "spit" moment.
    [UIView animateWithDuration:0.22 delay:0.0 options:UIViewAnimationOptionCurveEaseOut animations:^{
        hole.transform = CGAffineTransformMakeScale(1.08, 1.08);
    } completion:nil];

    NSUInteger i = 0;
    CGFloat total = 0.0;
    for (UIView *snap in snaps) {
        NSValue *origValue = objc_getAssociatedObject(snap, "port.origin");
        CGPoint origin = origValue ? origValue.CGPointValue : center;
        CGPoint start = center;
        CGFloat dist = hypot(origin.x - start.x, origin.y - start.y);
        UIBezierPath *path = [UIBezierPath bezierPath];
        [path moveToPoint:start];
        CGFloat swirl = MAX(40.0, dist * 0.24) * ((i % 2 == 0) ? -1.0 : 1.0);
        CGPoint c1 = CGPointMake((origin.x + start.x) / 2.0 - (start.y - origin.y) / MAX(dist, 1.0) * swirl,
                                 (origin.y + start.y) / 2.0 + (origin.x - start.x) / MAX(dist, 1.0) * swirl);
        [path addQuadCurveToPoint:origin controlPoint:c1];

        CAKeyframeAnimation *move = [CAKeyframeAnimation animationWithKeyPath:@"position"];
        move.path = path.CGPath;
        move.duration = 0.7;
        move.beginTime = CACurrentMediaTime() + MIN(0.65, 0.02 * i);
        move.fillMode = kCAFillModeBackwards;
        move.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];

        CAKeyframeAnimation *scale = [CAKeyframeAnimation animationWithKeyPath:@"transform.scale"];
        scale.values = @[@0.04, @1.12, @1.0];
        scale.keyTimes = @[@0.0, @0.78, @1.0];
        scale.duration = move.duration;
        scale.beginTime = move.beginTime;
        scale.fillMode = kCAFillModeBackwards;

        CAKeyframeAnimation *spin = [CAKeyframeAnimation animationWithKeyPath:@"transform.rotation.z"];
        spin.fromValue = @(M_PI * 2.0 * ((i % 2 == 0) ? 1.0 : -1.0));
        spin.toValue = @0.0;
        spin.duration = move.duration;
        spin.beginTime = move.beginTime;
        spin.fillMode = kCAFillModeBackwards;

        CAAnimationGroup *g = [CAAnimationGroup animation];
        g.animations = @[move, scale, spin];
        g.duration = move.duration + MIN(0.65, 0.02 * i);
        g.beginTime = CACurrentMediaTime();
        g.fillMode = kCAFillModeBoth;
        g.removedOnCompletion = NO;
        snap.layer.position = origin;
        snap.layer.transform = CATransform3DIdentity;
        [snap.layer addAnimation:g forKey:@"port.spit"];
        total = MAX(total, move.beginTime - CACurrentMediaTime() + move.duration);
        i++;
    }

    // Shrink the hole away while the apps fly back.
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.28 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [UIView animateWithDuration:0.36 delay:0.0 options:UIViewAnimationOptionCurveEaseIn animations:^{
            hole.transform = CGAffineTransformMakeScale(0.02, 0.02);
            hole.alpha = 0.0;
        } completion:^(BOOL finished) {
            [hole stopAnimations];
            [hole removeFromSuperview];
        }];
    });

    // Restore real icons and remove the overlay when the last app lands.
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)((total + 0.42) * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [UIView animateWithDuration:0.18 animations:^{
            overlay.alpha = 0.0;
        } completion:^(BOOL finished) {
            [overlay removeFromSuperview];
            if (self->_overlay == overlay) self->_overlay = nil;
            [self restoreIcons];
            self->_animating = NO;
            if (self.button) self.button.enabled = YES;
            NSLog(@"%@ finished, removed", kPortHoleLog);
        }];
    });
}

@end
