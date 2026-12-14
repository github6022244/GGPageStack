//
//  UIViewController+GGPageStackPush.m
//  GeneralPurposeAppKit
//
//  Created by GG on 2020/9/5.
//  Copyright © 2020 ruikang. All rights reserved.
//

#import "UIViewController+GGPageStackPush.h"
#import "UIViewController+GGPageStackExtra.h"

@implementation UIViewController (GGPageStackPush)

- (void)gg_fullScreenPresentViewController:(UIViewController *)viewControllerToPresent animated:(BOOL)flag completion:(void (^)(void))completion {
    viewControllerToPresent.modalPresentationStyle = UIModalPresentationFullScreen;
    dispatch_async(dispatch_get_main_queue(), ^{
        [self presentViewController:viewControllerToPresent animated:flag completion:completion];
    });
}

- (void)gg_showControllerInSameWay:(UIViewController *)controller animated:(BOOL)animated preferPushIfHasNav:(BOOL)preferPushIfHasNav block:(void (^)(void))block {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (preferPushIfHasNav) {
            if (self.navigationController) {
                [self.navigationController pushViewController:controller animated:animated];
                if (block) block();
            } else {
                [self gg_fullScreenPresentViewController:controller animated:animated completion:block];
            }
        } else {
            if ([self gg_isPresentedContainer]) {
                [self gg_fullScreenPresentViewController:controller animated:animated completion:block];
            } else {
                if (self.navigationController) {
                    [self.navigationController pushViewController:controller animated:animated];
                    if (block) block();
                } else {
                    [self gg_fullScreenPresentViewController:controller animated:animated completion:block];
                }
            }
        }
    });
}

- (void)gg_showControllerInSameWay:(UIViewController *)controller animated:(BOOL)animated block:(void (^)(void))block {
    [self gg_showControllerInSameWay:controller animated:animated preferPushIfHasNav:YES block:block];
}

- (void)gg_showControllerInSameWay:(UIViewController *)controller {
    [self gg_showControllerInSameWay:controller animated:YES preferPushIfHasNav:YES block:nil];
}

@end
