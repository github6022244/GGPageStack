//
//  UIViewController+GGPageStackExtra.m
//  GeneralPurposeAppKit
//

#import "UIViewController+GGPageStackExtra.h"
#import "GGPageStackClassMatcher.h"
#import "GGPageStackIdentifierMatcher.h"
#import "GGPageStackSeekResult.h"

@implementation UIViewController (GGPageStackExtra)

#pragma mark - 基础状态查询（新接口，语义清晰）

/**
 原版契约：仅当【当前是nav的root，并且这个nav是present上来的】返回YES
 不是“这个vc被present”，不要和isPresentedWithoutNavigationController混淆
 */
- (BOOL)gg_isPresentedContainer {
    UIViewController *judgeVC = self;
    if (self.navigationController) {
        if (self.navigationController.viewControllers.firstObject != self) {
            return NO;
        }
        judgeVC = self.navigationController;
    }
    return judgeVC.presentingViewController != nil;
}

/**
 当前VC无导航控制器，直接被present弹出
 */
- (BOOL)gg_isPresentedRaw {
    if (self.navigationController) return NO;
    return self.presentingViewController != nil;
}

/**
 返回所属导航栈的根VC
 */
- (UIViewController *)gg_navRootViewController {
    return self.navigationController.viewControllers.firstObject;
}

/**
 沿着present向上整条链路，找到这条链最根部（不再有presenting）的VC
 */
- (UIViewController *)gg_stackRootViewController {
    if ([self gg_isPresentedContainer]) {
        UIViewController *father = self.presentingViewController;
        while (father) {
            if (!father.presentingViewController) {
                return father;
            }
            father = father.presentingViewController;
        }
    } else {
        return [self gg_navRootViewController];
    }
    return nil;
}

/**
 仅当self是当前nav的栈顶时，返回nav栈内前一个页面；其它情况返回nil
 原版行为保留：nav:A->B->C，C调用返回B；B调用返回nil
 */
- (UIViewController *)gg_previousViewControllerInNav {
    UINavigationController *nav = self.navigationController;
    if (!nav) return nil;
    if (nav.viewControllers.count <= 1) return nil;
    if (nav.topViewController != self) return nil;
    
    NSUInteger idx = nav.viewControllers.count - 2;
    return nav.viewControllers[idx];
}

/**
 单步回退目标页面（原版lastViewController真实语义）
 1. 无nav、直接present上来 → presentingViewController
 2. 在nav内且是栈顶 → nav前一个vc
 3. 其余情况 nil
 */
- (UIViewController *)gg_stepBackTargetViewController {
    if ([self gg_isPresentedRaw]) {
        return self.presentingViewController;
    } else {
        return [self gg_previousViewControllerInNav];
    }
}

/**
 【查询用，禁止在pop递归内核作为下一步起点】
 以self为起点，向下顺着presentedViewController找到当前分支栈顶topVC
 不碰全局keyWindow，只在当前present分支内遍历
 */
- (UIViewController *)gg_topViewControllerInCurrentChain {
    UIViewController *cur = self;
    while (YES) {
        if (cur.presentedViewController) {
            cur = cur.presentedViewController;
        } else if ([cur isKindOfClass:[UINavigationController class]]) {
            UINavigationController *nav = (UINavigationController *)cur;
            if (nav.topViewController) {
                cur = nav.topViewController;
            } else {
                break;
            }
        } else {
            break;
        }
    }
    return cur;
}

#pragma mark - 存量兼容旧接口【Deprecated，新代码禁止调用】
- (BOOL)isPresented __attribute__((deprecated("请使用 gg_isPresentedContainer"))) {
    return [self gg_isPresentedContainer];
}

- (BOOL)isPresentedWithoutNavigationController __attribute__((deprecated("请使用 gg_isPresentedRaw"))) {
    return [self gg_isPresentedRaw];
}

- (UIViewController *)rootViewControllerInNavigation __attribute__((deprecated("请使用 gg_navRootViewController"))) {
    return [self gg_navRootViewController];
}

- (UIViewController *)rootViewControllerInStack __attribute__((deprecated("请使用 gg_stackRootViewController"))) {
    return [self gg_stackRootViewController];
}

- (UIViewController *)previousViewController __attribute__((deprecated("请使用 gg_previousViewControllerInNav"))) {
    return [self gg_previousViewControllerInNav];
}

- (UIViewController *)lastViewController __attribute__((deprecated("命名歧义！真实语义是单步回退目标，不是栈顶top；请使用 gg_stepBackTargetViewController"))) {
    return [self gg_stepBackTargetViewController];
}

#pragma mark - 核心搜寻（原样保留，逻辑稳定不动）
- (UIViewController *)gg_seekViewControllerWithMatcher:(GGPageStackMatcher *)matcher {
    if (!matcher) return nil;
    // 优先判断起点self本身（修复自匹配用例）
    if ([matcher matchViewController:self]) {
        return self;
    }

    // 第一步：先搜索当前self所在导航栈（栈顶倒序，最近优先，原版行为）
    UINavigationController *selfNav = self.navigationController;
    if (selfNav) {
        NSInteger idx = (NSInteger)selfNav.viewControllers.count - 1;
        for (; idx >= 0; idx--) {
            UIViewController *vc = selfNav.viewControllers[idx];
            if ([matcher matchViewController:vc]) {
                return vc;
            }
        }
    }

    // 第二步：导航栈没找到，沿着 presentingViewController 向上整条链搜寻
    UIViewController *p = self.presentingViewController;
    while (p) {
        // 先匹配这个 presenting 节点自身
        if ([matcher matchViewController:p]) {
            return p;
        }
        // 如果这个节点是导航容器，遍历它内部栈
        if ([p isKindOfClass:[UINavigationController class]]) {
            UINavigationController *nav = (UINavigationController *)p;
            for (UIViewController *vc in nav.viewControllers.reverseObjectEnumerator) {
                if ([matcher matchViewController:vc]) {
                    return vc;
                }
            }
        }
        // 继续向上追溯
        p = p.presentingViewController;
    }

    return nil;
}

#pragma mark - Private 通用内核（栈删除）
- (BOOL)gg_deleteNavStackBetweenFirstMatcher:(GGPageStackMatcher *)firstMatcher lastMatcher:(GGPageStackMatcher *)lastMatcher {
    // 同步前置校验（主线，必须在async外面）
    if ([self gg_isPresentedContainer]) {
        NSLog(@"[GGPageStack] present上来的控制器不能执行栈删除");
        return NO;
    }
    if (!self.navigationController) {
        NSLog(@"[GGPageStack] 当前无导航控制器，无法执行栈删除");
        return NO;
    }
    
    UIViewController *firVC = [self gg_seekViewControllerWithMatcher:firstMatcher];
    UIViewController *lasVC = [self gg_seekViewControllerWithMatcher:lastMatcher];
    if (!firVC || !lasVC) {
        NSLog(@"[GGPageStack] 未找到首尾匹配页面，取消栈删除");
        return NO;
    }
    if (firVC == lasVC) {
        NSLog(@"[GGPageStack] 首尾是同一个页面，无需删除");
        return NO;
    }
    if (firVC.navigationController != self.navigationController || lasVC.navigationController != self.navigationController) {
        NSLog(@"[GGPageStack] 匹配到的页面不属于当前导航栈，禁止删除");
        return NO;
    }
    
    NSMutableArray<UIViewController *> *vcArr = [NSMutableArray arrayWithArray:self.navigationController.viewControllers];
    NSInteger firIdx = [vcArr indexOfObject:firVC];
    NSInteger lasIdx = [vcArr indexOfObject:lasVC];
    if (firIdx == NSNotFound || lasIdx == NSNotFound) {
        NSLog(@"[GGPageStack] 首尾VC不在导航数组内，取消栈删除");
        return NO;
    }
    if (lasIdx <= firIdx + 1) {
        NSLog(@"[GGPageStack] 首尾中间没有可删除页面，取消栈删除");
        return NO;
    }

    // 全部校验通过，异步执行修改导航栈
    __weak UIViewController *weakFirVC = firVC;
    __weak UIViewController *weakLasVC = lasVC;
    __weak UINavigationController *weakNav = self.navigationController;

    dispatch_async(dispatch_get_main_queue(), ^{
        UINavigationController *nav = weakNav;
        UIViewController *firVC = weakFirVC;
        UIViewController *lasVC = weakLasVC;
        if (!nav || !firVC || !lasVC) {
            return;
        }
        NSMutableArray<UIViewController *> *newArr = [NSMutableArray arrayWithArray:nav.viewControllers];
        NSInteger fIdx = [newArr indexOfObject:firVC];
        NSInteger lIdx = [newArr indexOfObject:lasVC];
        if (fIdx == NSNotFound || lIdx == NSNotFound || lIdx <= fIdx + 1) {
            return;
        }
        [newArr removeObjectsInRange:NSMakeRange(fIdx + 1, lIdx - fIdx - 1)];
        nav.viewControllers = newArr;
    });

    return YES;
}

#pragma mark - Public 栈删除公开接口（原样保留）
- (BOOL)gg_deleteControllerInNavigationStackAtFirstClassName:(NSString *)firstClassName lastClassName:(NSString *)lastClassName {
    GGPageStackClassMatcher *m1 = [[GGPageStackClassMatcher alloc] initWithClassName:firstClassName];
    GGPageStackClassMatcher *m2 = [[GGPageStackClassMatcher alloc] initWithClassName:lastClassName];
    return [self gg_deleteNavStackBetweenFirstMatcher:m1 lastMatcher:m2];
}

- (BOOL)gg_deleteControllerInNavigationStackAtFirstIdentifier:(NSString *)firstIdentifier lastIdentifier:(NSString *)lastIdentifier {
    GGPageStackIdentifierMatcher *m1 = [[GGPageStackIdentifierMatcher alloc] initWithIdentifier:firstIdentifier];
    GGPageStackIdentifierMatcher *m2 = [[GGPageStackIdentifierMatcher alloc] initWithIdentifier:lastIdentifier];
    return [self gg_deleteNavStackBetweenFirstMatcher:m1 lastMatcher:m2];
}

@end
