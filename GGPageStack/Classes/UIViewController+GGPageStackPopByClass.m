//
//  UIViewController+GGPageStackPopByClass.m
//  GeneralPurposeAppKit
//
//  Created by GG on 2020/9/5.
//  Copyright © 2020 ruikang. All rights reserved.
//

#import "UIViewController+GGPageStackPopByClass.h"
#import "UIViewController+GGPageStackPop.h"
#import "GGPageStackClassMatcher.h"

@implementation UIViewController (GGPageStackPopByClass)

- (BOOL)gg_exitControllerWithClassName:(NSString *)className completion:(void (^)(void))completion {
    return [self gg_exitControllerWithClassName:className animated:YES completion:completion];
}

- (BOOL)gg_exitControllerWithClassName:(NSString *)className animated:(BOOL)animated completion:(void (^)(void))completion {
    GGPageStackClassMatcher *matcher = [[GGPageStackClassMatcher alloc] initWithClassName:className];
    return [self gg_popToViewControllerWithMatcher:matcher animated:animated completion:completion];
}

@end
