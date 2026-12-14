//
//  SceneDelegate.m
//  GGPageStack_Example
//
//  Created by GG on 2026/12/14.
//  Copyright © 2026 github6022244. All rights reserved.
//

#import "SceneDelegate.h"

@implementation SceneDelegate

- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)connectionOptions {
    // 只要你在Info填了UISceneStoryboardFile，系统自动构建window+rootVC
    // 这里大部分情况空着就行；如果需要拿到window，可以这样拿
    if ([scene isKindOfClass:[UIWindowScene class]]) {
        UIWindowScene *winScene = (UIWindowScene *)scene;
        self.window = winScene.windows.firstObject;
    }
}

- (void)sceneDidDisconnect:(UIScene *)scene {}
- (void)sceneDidBecomeActive:(UIScene *)scene {}
- (void)sceneWillResignActive:(UIScene *)scene {}
- (void)sceneWillEnterForeground:(UIScene *)scene {}
- (void)sceneDidEnterBackground:(UIScene *)scene {}

@end


