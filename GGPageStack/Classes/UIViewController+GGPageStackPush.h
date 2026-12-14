//
//  UIViewController+GGPageStackPush.h
//  GeneralPurposeAppKit
//
//  Created by GG on 2020/9/5.
//  Copyright © 2020 ruikang. All rights reserved.
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/**
 UIViewController (GGPageStackPush)
 【GGPageStack组件 - 页面打开/向前入栈分类】
 职责：统一封装 push / fullScreen present 页面打开原语，只负责页面跳转展示，不包含回退、查找栈逻辑
 配套：UIViewController+GGPageStackExtra（依赖isPresented查询方法）
 约束：检索、跳转起点均为 self，不读取全局window，适配多Scene / iPad分屏
 */
@interface UIViewController (GGPageStackPush)

/**
 全屏present打开控制器，modalPresentationStyle强制设置为 UIModalPresentationFullScreen
 @param viewControllerToPresent 需要弹出的目标VC
 @param flag 是否开启动画
 @param completion present完成后的回调block，等价系统present的completion
 @discussion 内部自动切到主线程执行present；规避默认pageSheet样式，统一全屏
 */
- (void)gg_fullScreenPresentViewController:(UIViewController *)viewControllerToPresent animated:(BOOL)flag completion:(void (^ _Nullable)(void))completion;

/**
 以和当前VC环境一致的方式打开页面（核心接口）
 @param controller 待打开的目标控制器
 @param animated 是否开启动画
 @param preferPushIfHasNav 优先push开关：YES 只要self有导航栏就优先push；NO 走分支判断：如果当前VC是被present出来的，则继续present，否则有nav就push
 @param block 跳转完成回调，push场景是push执行后立刻回调；present场景作为completion回调
 @discussion
 1. 内部自动切主线程执行跳转
 2. 优先push分支：preferPushIfHasNav=YES，存在navigationController就push，否则fullScreenPresent
 3. 非优先push分支：preferPushIfHasNav=NO，判断[self gg_isPresentedContainer]，已present则继续present；未present，有nav就push，无nav则present
 4. 全部present逻辑统一使用 gg_fullScreenPresentViewController: 保证全屏
 */
- (void)gg_showControllerInSameWay:(UIViewController *)controller animated:(BOOL)animated preferPushIfHasNav:(BOOL)preferPushIfHasNav block:(void (^ _Nullable)(void))block;

/**
 便捷重载：默认 preferPushIfHasNav = YES
 @param controller 待打开的目标控制器
 @param animated 是否开启动画
 @param block 跳转完成回调
 */
- (void)gg_showControllerInSameWay:(UIViewController *)controller animated:(BOOL)animated block:(void (^ _Nullable)(void))block;

/**
 最简便捷重载：默认 animated = YES、preferPushIfHasNav = YES、无回调block
 @param controller 待打开的目标控制器
 */
- (void)gg_showControllerInSameWay:(UIViewController *)controller;

@end

NS_ASSUME_NONNULL_END
