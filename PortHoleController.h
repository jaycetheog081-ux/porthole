#import <UIKit/UIKit.h>

@interface PortHoleController : NSObject

@property (nonatomic, readonly, getter=isAnimating) BOOL animating;

+ (instancetype)shared;

- (void)attachToHomeView:(UIView *)homeView;
- (void)layoutIfAttached;
- (void)detach;
- (void)cancelIfNeeded;

@end
