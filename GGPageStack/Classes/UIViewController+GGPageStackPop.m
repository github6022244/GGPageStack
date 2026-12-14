//
//  UIViewController+GGPageStackPop.m
//  GeneralPurposeAppKit
//

#import "UIViewController+GGPageStackPop.h"
#import "UIViewController+GGPageStackExtra.h"
#import "UIViewController+GGPageStackIdentifier.h"
#import "GGPageStackMatcher.h"
#import "GGPageStackSeekResult.h"

@implementation UIViewController (GGPageStackPop)

- (void)exitController {
    [self exitControllerWithAnimated:YES completion:nil];
}

- (void)exitControllerWithAnimated:(BOOL)animated completion:(void (^)(void))completion {
    dispatch_async(dispatch_get_main_queue(), ^{
        if ([self gg_isPresentedRaw]) {
            [self dismissViewControllerAnimated:animated completion:completion];
        } else {
            if (!self.navigationController) {
                if (completion) completion();
                return;
            }
            BOOL isNavRoot = (self.navigationController.viewControllers.firstObject == self);
            if (isNavRoot && [self gg_isPresentedContainer]) {
                [self.navigationController dismissViewControllerAnimated:animated completion:completion];
            } else {
                [self.navigationController popViewControllerAnimated:animated];
                if (completion) completion();
            }
        }
    });
}

- (BOOL)gg_popToViewControllerWithMatcher:(GGPageStackMatcher *)matcher animated:(BOOL)animated completion:(void (^)(void))completion {
    if (!matcher) {
        NSLog(@"[GGPageStack] matcher is nil");
        if (completion) completion();
        return NO;
    }
    UIViewController *targetVC = [self gg_seekViewControllerWithMatcher:matcher];
    if (!targetVC) {
        NSLog(@"[GGPageStack] 未找到匹配的控制器");
        if (completion) completion();
        return NO;
    }
    // 终止条件：当前self就是目标，链路全部结束，回调
    if (targetVC == self) {
        NSLog(@"[GGPageStack] 自匹配命中，无需跳转");
        if (completion) completion();
        return YES;
    }

    // 新增跨nav回退前置判断
    UINavigationController *selfNav = self.navigationController;
    UINavigationController *targetNav = targetVC.navigationController;
    if (selfNav && targetNav != selfNav) {
        // 目标不在当前导航栈内：直接pop到当前nav根，不再逐层往前pop
        UIViewController *navRootVC = selfNav.viewControllers.firstObject;
        if (navRootVC && navRootVC != self) {
            NSLog(@"[GGPageStack] 跨导航栈回退，先pop到当前nav根：%@", navRootVC);
            void(^stepCompletion)(void) = ^{
                NSLog(@"[GGPageStack] stepCompletion nextStartVC: %@, identifier:%@", navRootVC, navRootVC.gg_pageStackIdentifier);
                UIViewController *reSeekTarget = [navRootVC gg_seekViewControllerWithMatcher:matcher];
                NSLog(@"[GGPageStack] reSeekTarget: %@", reSeekTarget);
                [navRootVC gg_popToViewControllerWithMatcher:matcher animated:animated completion:completion];
            };
            [selfNav popToViewController:navRootVC animated:animated];
            stepCompletion();
            return YES;
        }

        // 当前已经是nav根，并且nav容器本身是present出来的 → dismiss nav容器
        if (navRootVC == self && selfNav.presentingViewController) {
            UIViewController *presentingVC = selfNav.presentingViewController;
            NSLog(@"[GGPageStack] 当前已经是nav根，nav容器是present出来的，准备dismiss nav容器 %@, presenting=%@", selfNav, presentingVC);
            void(^stepCompletion)(void) = ^{
                // 如果presenting是UINavigationController，取topViewController作为搜寻起点
                UIViewController *realStartVC = presentingVC;
                if ([realStartVC isKindOfClass:[UINavigationController class]]) {
                    realStartVC = [(UINavigationController *)realStartVC topViewController];
                }
                NSLog(@"[GGPageStack] stepCompletion nextStartVC: %@, identifier:%@", realStartVC, realStartVC.gg_pageStackIdentifier);
                UIViewController *reSeekTarget = [realStartVC gg_seekViewControllerWithMatcher:matcher];
                NSLog(@"[GGPageStack] reSeekTarget: %@", reSeekTarget);
                [realStartVC gg_popToViewControllerWithMatcher:matcher animated:animated completion:completion];
            };
            [selfNav dismissViewControllerAnimated:animated completion:stepCompletion];
            return YES;
        }

    }

    // 拿到presenting后，如果是nav，取topVC作为下一轮搜寻起点
    UIViewController *nextStartVC = nil;
    BOOL isPresentRaw = [self gg_isPresentedRaw];
    if (isPresentRaw) {
        UIViewController *presenting = self.presentingViewController;
        if ([presenting isKindOfClass:[UINavigationController class]]) {
            UINavigationController *nav = (UINavigationController *)presenting;
            nextStartVC = nav.topViewController;
        } else {
            nextStartVC = presenting;
        }
    } else if (self.navigationController && self.navigationController.topViewController == self) {
        nextStartVC = [self gg_previousViewControllerInNav];
    }

    void(^stepCompletion)(void) = ^{
        if (!nextStartVC) {
            NSLog(@"[GGPageStack] stepCompletion nextStartVC == nil，递归终止");
            if (completion) completion();
            return;
        }
        NSLog(@"[GGPageStack] stepCompletion nextStartVC: %@, identifier:%@", nextStartVC, nextStartVC.gg_pageStackIdentifier);
        UIViewController *reSeekTarget = [nextStartVC gg_seekViewControllerWithMatcher:matcher];
        NSLog(@"[GGPageStack] reSeekTarget: %@", reSeekTarget);
        [nextStartVC gg_popToViewControllerWithMatcher:matcher animated:animated completion:completion];
    };

    // 分支1：同导航栈内，直接popTo
    if (self.navigationController && targetVC.navigationController == self.navigationController) {
        if ([self.navigationController.viewControllers containsObject:targetVC]) {
            [self.navigationController popToViewController:targetVC animated:animated];
            // popToViewController 自带动画回调缺陷：没有系统completion，这里同步执行stepCompletion符合原版行为
            stepCompletion();
            return YES;
        }
    }

    // 分支2：targetVC向下找presented子树，判断self是否在它的子树内
    UIViewController *needDismiss = nil;
    UIViewController *p = targetVC.presentedViewController;
    while (p) {
        BOOL hit = NO;
        UIViewController *scan = self;
        while (scan) {
            if (scan == p) {
                hit = YES;
                break;
            }
            if (scan.navigationController && scan.navigationController == p) {
                hit = YES;
                break;
            }
            scan = scan.presentedViewController;
            if (!scan) scan = scan.navigationController;
        }
        if (hit) {
            needDismiss = p;
            break;
        }
        p = p.presentedViewController;
    }

    if (needDismiss) {
        [needDismiss dismissViewControllerAnimated:animated completion:stepCompletion];
        return YES;
    }

    // 保留原有gg_locateViewController子树定位逻辑
    UIViewController *walk = self;
    while (walk) {
        UIViewController *presented = walk.presentedViewController;
        if (presented) {
            GGPageStackSeekResult *res = [self gg_locateViewController:targetVC inSubTree:presented visited:nil];
            if (res.type != GGPageStackSeekResultTypeNotFound) {
                if (res.type == GGPageStackSeekResultTypeIsContainer) {
                    [self gg_dismissToStopVC:presented animated:animated completion:stepCompletion];
                    return YES;
                } else if (res.type == GGPageStackSeekResultTypeInsideNav) {
                    UINavigationController *targetNav = (UINavigationController *)res.hitRoot;
                    [self gg_dismissToStopVC:targetNav animated:animated completion:^{
                        if ([targetNav.viewControllers containsObject:targetVC]) {
                            [targetNav popToViewController:targetVC animated:animated];
                        }
                        stepCompletion();
                    }];
                    return YES;
                } else if (res.type == GGPageStackSeekResultTypeDeepPresentChild) {
                    UIViewController *sender = [self gg_findDirectPresentSenderForTarget:targetVC root:presented];
                    if (sender) {
                        [sender dismissViewControllerAnimated:animated completion:stepCompletion];
                        return YES;
                    }
                }
            }
        }
        walk = walk.presentingViewController;
    }

    NSLog(@"[GGPageStack] 找到目标，但不在可回退present链路，无法回退");
    if (completion) completion();
    return NO;
}

- (GGPageStackSeekResult *)gg_locateViewController:(UIViewController *)targetVC inSubTree:(UIViewController *)subTreeRoot visited:(NSMutableSet<UIViewController *> *)visited {
    GGPageStackSeekResult *ret = [[GGPageStackSeekResult alloc] init];
    ret.type = GGPageStackSeekResultTypeNotFound;
    ret.targetVC = targetVC;
    ret.hitRoot = nil;

    if (!visited) visited = [NSMutableSet set];
    if ([visited containsObject:subTreeRoot]) return ret;
    [visited addObject:subTreeRoot];

    if (subTreeRoot == targetVC) {
        ret.type = GGPageStackSeekResultTypeIsContainer;
        ret.hitRoot = subTreeRoot;
        return ret;
    }

    if ([subTreeRoot isKindOfClass:[UINavigationController class]]) {
        UINavigationController *nav = (UINavigationController *)subTreeRoot;
        for (UIViewController *child in nav.viewControllers) {
            if (child == targetVC) {
                ret.type = GGPageStackSeekResultTypeInsideNav;
                ret.hitRoot = nav;
                return ret;
            }
            GGPageStackSeekResult *subRes = [self gg_locateViewController:targetVC inSubTree:child visited:visited];
            if (subRes.type != GGPageStackSeekResultTypeNotFound) {
                return subRes;
            }
        }
    }

    if (subTreeRoot.presentedViewController) {
        GGPageStackSeekResult *subRes = [self gg_locateViewController:targetVC inSubTree:subTreeRoot.presentedViewController visited:visited];
        if (subRes.type != GGPageStackSeekResultTypeNotFound) {
            if (subRes.type == GGPageStackSeekResultTypeIsContainer || subRes.type == GGPageStackSeekResultTypeDeepPresentChild) {
                ret.type = GGPageStackSeekResultTypeDeepPresentChild;
                ret.hitRoot = subTreeRoot.presentedViewController;
                return ret;
            }
            return subRes;
        }
    }
    return ret;
}

- (UIViewController *)gg_findDirectPresentSenderForTarget:(UIViewController *)targetVC root:(UIViewController *)root {
    if (root.presentedViewController == targetVC) {
        return root;
    }
    if ([root isKindOfClass:[UINavigationController class]]) {
        UINavigationController *nav = (UINavigationController *)root;
        for (UIViewController *c in nav.viewControllers) {
            UIViewController *r = [self gg_findDirectPresentSenderForTarget:targetVC root:c];
            if (r) return r;
        }
    }
    if (root.presentedViewController) {
        UIViewController *r = [self gg_findDirectPresentSenderForTarget:targetVC root:root.presentedViewController];
        if (r) return r;
    }
    return nil;
}

- (void)gg_dismissToStopVC:(UIViewController *)stopVC animated:(BOOL)animated completion:(void (^)(void))completion {
    if (!stopVC) {
        if (completion) completion();
        return;
    }
    UIViewController *childChainTop = stopVC.presentedViewController;
    if (!childChainTop) {
        if (completion) completion();
        return;
    }
    BOOL isChildChain = NO;
    UIViewController *cursor = childChainTop;
    while (cursor) {
        if (cursor == stopVC) {
            isChildChain = YES;
            break;
        }
        cursor = cursor.presentingViewController;
    }
    if (!isChildChain) {
        NSLog(@"[GGPageStack] gg_dismissToStopVC: stopVC不在当前top的present链上，终止");
        if (completion) completion();
        return;
    }
    [stopVC dismissViewControllerAnimated:animated completion:completion];
}

@end
