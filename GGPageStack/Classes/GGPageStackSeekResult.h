//
//  GGPageStackSeekResult.h
//  GeneralPurposeAppKit
//

#import <UIKit/UIKit.h>

typedef NS_ENUM(NSInteger, GGPageStackSeekResultType) {
    GGPageStackSeekResultTypeNotFound,
    GGPageStackSeekResultTypeIsContainer,        // target == subTreeRoot
    GGPageStackSeekResultTypeInsideNav,          // target 在 subTreeRoot(UINavigationController).viewControllers
    GGPageStackSeekResultTypeDeepPresentChild    // target 在 subTreeRoot 深层 presented 子链
};

@interface GGPageStackSeekResult : NSObject
@property (nonatomic, assign) GGPageStackSeekResultType type;
@property (nonatomic, weak) UIViewController *hitRoot;
@property (nonatomic, weak) UIViewController *targetVC;
@end
