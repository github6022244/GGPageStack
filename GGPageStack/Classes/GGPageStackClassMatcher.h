//
//  GGPageStackClassMatcher.h
//  GeneralPurposeAppKit
//
//  Created by GG on 2020/9/5.
//  Copyright © 2020 ruikang. All rights reserved.
//

#import "GGPageStackMatcher.h"

@interface GGPageStackClassMatcher : GGPageStackMatcher
@property (nonatomic, copy, readonly) NSString *targetClassName;
- (instancetype)initWithClassName:(NSString *)className;
@end
