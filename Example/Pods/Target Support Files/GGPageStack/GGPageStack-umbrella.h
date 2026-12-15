#ifdef __OBJC__
#import <UIKit/UIKit.h>
#else
#ifndef FOUNDATION_EXPORT
#if defined(__cplusplus)
#define FOUNDATION_EXPORT extern "C"
#else
#define FOUNDATION_EXPORT extern
#endif
#endif
#endif

#import "GGPageStackClassMatcher.h"
#import "GGPageStackIdentifierMatcher.h"
#import "GGPageStackMatcher.h"
#import "GGPageStackSeekResult.h"
#import "UIViewController+GGPageStack.h"
#import "UIViewController+GGPageStackExtra.h"
#import "UIViewController+GGPageStackIdentifier.h"
#import "UIViewController+GGPageStackPop.h"
#import "UIViewController+GGPageStackPopByClass.h"
#import "UIViewController+GGPageStackPopByIdentifier.h"
#import "UIViewController+GGPageStackPush.h"

FOUNDATION_EXPORT double GGPageStackVersionNumber;
FOUNDATION_EXPORT const unsigned char GGPageStackVersionString[];

