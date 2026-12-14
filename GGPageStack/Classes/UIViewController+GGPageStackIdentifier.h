//
//  UIViewController+GGPageStackIdentifier.h
//  GeneralPurposeAppKit
//
//  Created by GG on 2020/9/5.
//  Copyright © 2020 ruikang. All rights reserved.
//

#import <UIKit/UIKit.h>

@interface UIViewController (GGPageStackIdentifier)
/// 页面栈唯一标识，用于GGPageStack按标识回退
@property (nonatomic, copy) NSString *gg_pageStackIdentifier;
@end
