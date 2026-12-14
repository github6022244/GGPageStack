//
//  GGPageStackClassMatcher.m
//  GeneralPurposeAppKit
//
//  Created by GG on 2020/9/5.
//  Copyright © 2020 ruikang. All rights reserved.
//

#import "GGPageStackClassMatcher.h"

@interface GGPageStackClassMatcher ()
@property (nonatomic, copy) NSString *targetClassName;
@end

@implementation GGPageStackClassMatcher

- (instancetype)initWithClassName:(NSString *)className {
    self = [super init];
    if (self) {
        _targetClassName = [className copy];
    }
    return self;
}

- (BOOL)matchViewController:(UIViewController *)vc {
    if (!vc || !self.targetClassName) return NO;
    // 原版逻辑：严格类名字符串全等，不匹配子类
    return [NSStringFromClass(vc.class) isEqualToString:self.targetClassName];
}

@end
