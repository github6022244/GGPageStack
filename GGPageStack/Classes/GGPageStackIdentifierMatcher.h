//
//  GGPageStackIdentifierMatcher.h
//  GeneralPurposeAppKit
//
//  Created by GG on 2020/9/5.
//  Copyright © 2020 ruikang. All rights reserved.
//

#import "GGPageStackMatcher.h"

@interface GGPageStackIdentifierMatcher : GGPageStackMatcher
@property (nonatomic, copy, readonly) NSString *targetIdentifier;
- (instancetype)initWithIdentifier:(NSString *)identifier;
@end
