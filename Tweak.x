#import <UIKit/UIKit.h>
#import "PortHoleController.h"

@interface SBHomeScreenViewController : UIViewController
@end

%hook SBHomeScreenViewController

- (void)viewDidAppear:(BOOL)animated {
    %orig;
    if (@available(iOS 15.0, *)) {
        [[PortHoleController shared] attachToHomeView:self.view];
    }
}

- (void)viewDidLayoutSubviews {
    %orig;
    [[PortHoleController shared] layoutIfAttached];
}

- (void)viewWillDisappear:(BOOL)animated {
    %orig;
    [[PortHoleController shared] detach];
}

%end

%ctor {
    NSLog(@"[PortHole] loaded into SpringBoard");
}
