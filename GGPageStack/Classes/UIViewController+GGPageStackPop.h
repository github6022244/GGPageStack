//
//  UIViewController+GGPageStackPop.h
//  GeneralPurposeAppKit
//
//  Created by GG on 2020/9/5.
//  Copyright © 2020 ruikang. All rights reserved.
//

#import <UIKit/UIKit.h>
@class GGPageStackMatcher;
@class GGPageStackSeekResult;

@interface UIViewController (GGPageStackPop)

/// 基础退出：退出自身
- (void)exitController;
- (void)exitControllerWithAnimated:(BOOL)animated completion:(void (^)(void))completion;

/// 【内核】按匹配器回退到目标VC，原版exitControllerWithClassName的通用抽象
- (BOOL)gg_popToViewControllerWithMatcher:(GGPageStackMatcher *)matcher animated:(BOOL)animated completion:(void (^)(void))completion;

/// 递归定位目标（原版locateVC:inSubTree:visited:）
- (GGPageStackSeekResult *)gg_locateViewController:(UIViewController *)target inSubTree:(UIViewController *)subTreeRoot visited:(NSMutableSet<UIViewController *> *)visited;

/// 查找紧贴target上方、直接present target的发送者
- (nullable UIViewController *)gg_findDirectPresentSenderForTarget:(UIViewController *)target root:(UIViewController *)root;

/// 清空 stopVC 向外present出去的整条子链，stopVC本身保留；一次dismiss完成，无多次动画
- (void)gg_dismissToStopVC:(UIViewController *)stopVC animated:(BOOL)animated completion:(void (^)(void))completion;

@end
