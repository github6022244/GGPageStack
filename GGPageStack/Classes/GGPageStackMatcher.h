//
//  GGPageStackMatcher.h
//  GeneralPurposeAppKit
//
//  Created by GG on 2020/9/5.
//  Copyright © 2020 ruikang. All rights reserved.
//

#import <UIKit/UIKit.h>

@protocol GGPageStackMatcherProtocol <NSObject>
- (BOOL)matchViewController:(UIViewController *)vc;
@end

/// 抽象匹配器基类
@interface GGPageStackMatcher : NSObject <GGPageStackMatcherProtocol>
- (BOOL)matchViewController:(UIViewController *)vc;
@end
