//
//  UIViewController+GGPageStackPopByClass.h
//  GeneralPurposeAppKit
//
//  Created by GG on 2020/9/5.
//  Copyright © 2020 ruikang. All rights reserved.
//

#import <UIKit/UIKit.h>

@interface UIViewController (GGPageStackPopByClass)
- (BOOL)gg_exitControllerWithClassName:(NSString *)className completion:(void (^)(void))completion;
- (BOOL)gg_exitControllerWithClassName:(NSString *)className animated:(BOOL)animated completion:(void (^)(void))completion;
@end
