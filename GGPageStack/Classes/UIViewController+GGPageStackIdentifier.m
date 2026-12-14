//
//  UIViewController+GGPageStackIdentifier.m
//  GeneralPurposeAppKit
//
//  Created by GG on 2020/9/5.
//  Copyright © 2020 ruikang. All rights reserved.
//

#import "UIViewController+GGPageStackIdentifier.h"
#import <objc/runtime.h>

static const void *kGGPageStackIdentifierKey = &kGGPageStackIdentifierKey;

@implementation UIViewController (GGPageStackIdentifier)
- (void)setGg_pageStackIdentifier:(NSString *)gg_pageStackIdentifier {
    objc_setAssociatedObject(self, kGGPageStackIdentifierKey, gg_pageStackIdentifier, OBJC_ASSOCIATION_COPY_NONATOMIC);
}
- (NSString *)gg_pageStackIdentifier {
    return objc_getAssociatedObject(self, kGGPageStackIdentifierKey);
}
@end
