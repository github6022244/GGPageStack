//
//  UIViewController+GGPageStackPopByIdentifier.m
//  GeneralPurposeAppKit
//
//  Created by GG on 2020/9/5.
//  Copyright © 2020 ruikang. All rights reserved.
//

#import "UIViewController+GGPageStackPopByIdentifier.h"
#import "UIViewController+GGPageStackPop.h"
#import "GGPageStackIdentifierMatcher.h"

@implementation UIViewController (GGPageStackPopByIdentifier)

- (BOOL)gg_exitControllerWithIdentifier:(NSString *)identifier completion:(void (^)(void))completion {
    return [self gg_exitControllerWithIdentifier:identifier animated:YES completion:completion];
}

- (BOOL)gg_exitControllerWithIdentifier:(NSString *)identifier animated:(BOOL)animated completion:(void (^)(void))completion {
    GGPageStackIdentifierMatcher *matcher = [[GGPageStackIdentifierMatcher alloc] initWithIdentifier:identifier];
    return [self gg_popToViewControllerWithMatcher:matcher animated:animated completion:completion];
}

@end
