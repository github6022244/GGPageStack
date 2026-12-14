//
//  GGPageStackIdentifierMatcher.m
//  GeneralPurposeAppKit
//
//  Created by GG on 2020/9/5.
//  Copyright © 2020 ruikang. All rights reserved.
//

#import "GGPageStackIdentifierMatcher.h"
#import "UIViewController+GGPageStackIdentifier.h"

@interface GGPageStackIdentifierMatcher ()
@property (nonatomic, copy) NSString *targetIdentifier;
@end

@implementation GGPageStackIdentifierMatcher
- (instancetype)initWithIdentifier:(NSString *)identifier {
    self = [super init];
    if (self) {
        _targetIdentifier = [identifier copy];
    }
    return self;
}

- (BOOL)matchViewController:(UIViewController *)vc {
    if (!vc || !self.targetIdentifier) return NO;
    return [vc.gg_pageStackIdentifier isEqualToString:self.targetIdentifier];
}
@end
