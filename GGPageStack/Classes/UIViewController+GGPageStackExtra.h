//
//  UIViewController+GGPageStackExtra.h
//  GeneralPurposeAppKit
//

#import <UIKit/UIKit.h>
@class GGPageStackMatcher;

@interface UIViewController (GGPageStackExtra)

#pragma mark - 新推荐接口
/// 原版isPresented语义：仅nav的root被present时返回YES
- (BOOL)gg_isPresentedContainer;
/// 当前VC无nav，直接present弹出
- (BOOL)gg_isPresentedRaw;

/// 返回所属导航栈根VC
- (UIViewController *)gg_navRootViewController;
/// present链路整条链的根页面
- (UIViewController *)gg_stackRootViewController;

/// 仅self是nav栈顶时，返回nav内前一个页面，其余nil
- (UIViewController *)gg_previousViewControllerInNav;
/// 单步回退目标（旧lastViewController）
- (UIViewController *)gg_stepBackTargetViewController;

/// 查询：当前分支栈顶topVC，仅调试/查询，pop递归不要用它做起点
- (UIViewController *)gg_topViewControllerInCurrentChain;

/// 页面栈搜寻，起点self，向上追溯nav+present
- (UIViewController *)gg_seekViewControllerWithMatcher:(GGPageStackMatcher *)matcher;

/// 删除导航栈中两个匹配页面中间的页面，首尾保留；present页面禁止调用
- (BOOL)gg_deleteControllerInNavigationStackAtFirstClassName:(NSString *)firstClassName lastClassName:(NSString *)lastClassName;
- (BOOL)gg_deleteControllerInNavigationStackAtFirstIdentifier:(NSString *)firstIdentifier lastIdentifier:(NSString *)lastIdentifier;

@end
