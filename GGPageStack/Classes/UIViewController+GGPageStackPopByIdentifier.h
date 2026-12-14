//
//  UIViewController+GGPageStackPopByIdentifier.h
//  GeneralPurposeAppKit
//
//  Created by GG on 2020/9/5.
//  Copyright © 2020 ruikang. All rights reserved.
//

#import <UIKit/UIKit.h>

@interface UIViewController (GGPageStackPopByIdentifier)
- (BOOL)gg_exitControllerWithIdentifier:(NSString *)identifier completion:(void (^)(void))completion;
- (BOOL)gg_exitControllerWithIdentifier:(NSString *)identifier animated:(BOOL)animated completion:(void (^)(void))completion;
@end
