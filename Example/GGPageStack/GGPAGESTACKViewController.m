//
//  GGPAGESTACKViewController.m
//  GGPageStack
//
//  Created by github6022244 on 12/14/2026.
//  Copyright (c) 2026 github6022244. All rights reserved.
//
//  改造说明：
//  1. 两级页面：首页【场景选择】→ 二级【场景测试详情页】
//  2. present 的 Nav 容器自动添加返回按钮，点击调用 exitController 回退
//  3. 状态面板固定在二级页第一组，操作按场景归类，消除杂乱
//  4. 所有API依然使用GGPageStack公开接口，不绕过组件逻辑
//  5. 日志页、dump、清空日志放在二级详情页

#import "GGPAGESTACKViewController.h"
#import "UIViewController+GGPageStack.h"
//#import "UIViewController+GGPageStackIdentifier.h"
//#import "UIViewController+GGPageStackPop.h"
//#import "UIViewController+GGPageStackPopByClass.h"
//#import "UIViewController+GGPageStackPopByIdentifier.h"

static NSString *const kGGTestCellId = @"GGTestCell";

#pragma mark - 工具函数
static void GGTestAfter(NSTimeInterval delay, dispatch_block_t block) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay * NSEC_PER_SEC)), dispatch_get_main_queue(), block);
}

/// 描述一个控制器：类名(identifier)
static NSString *GGTestDescribe(UIViewController *vc) {
    if (!vc) return @"nil";
    NSString *identifier = vc.gg_pageStackIdentifier;
    if (identifier.length) {
        return [NSString stringWithFormat:@"%@(%@)", NSStringFromClass(vc.class), identifier];
    }
    return NSStringFromClass(vc.class);
}

/// 读取外观适配颜色
static UIColor *GGTestColorBackground(void) {
    if (@available(iOS 13.0, *)) {
        return [UIColor systemBackgroundColor];
    }
    return [UIColor whiteColor];
}
static UIColor *GGTestColorCellBackground(void) {
    if (@available(iOS 13.0, *)) {
        return [UIColor secondarySystemBackgroundColor];
    }
    return [UIColor whiteColor];
}
static UIColor *GGTestColorTextNormal(void) {
    if (@available(iOS 13.0, *)) {
        return [UIColor labelColor];
    }
    return [UIColor blackColor];
}
static UIColor *GGTestColorTextDim(void) {
    if (@available(iOS 13.0, *)) {
        return [UIColor secondaryLabelColor];
    }
    return [UIColor darkGrayColor];
}

/// 当前页面只读状态，用于 TableView 第一组
static NSArray<NSString *> *GGTestInfoLines(UIViewController *vc) {
    NSMutableArray<NSString *> *lines = [NSMutableArray array];
    [lines addObject:[NSString stringWithFormat:@"类名：%@", NSStringFromClass(vc.class)]];
    [lines addObject:[NSString stringWithFormat:@"gg_pageStackIdentifier：%@", vc.gg_pageStackIdentifier ?: @"nil"]];
    [lines addObject:[NSString stringWithFormat:@"isPresented：%@", [vc gg_isPresentedContainer] ? @"YES" : @"NO"]];
    [lines addObject:[NSString stringWithFormat:@"isPresentedWithoutNavigationController：%@", [vc gg_isPresentedRaw] ? @"YES" : @"NO"]];
    [lines addObject:[NSString stringWithFormat:@"previousViewController：%@", GGTestDescribe([vc gg_previousViewControllerInNav])]];
    [lines addObject:[NSString stringWithFormat:@"lastViewController：%@", GGTestDescribe([vc gg_stepBackTargetViewController])]];
    [lines addObject:[NSString stringWithFormat:@"rootViewControllerInNavigation：%@", GGTestDescribe([vc gg_navRootViewController])]];
    [lines addObject:[NSString stringWithFormat:@"rootViewControllerInStack：%@", GGTestDescribe([vc gg_stackRootViewController])]];
    NSUInteger navDepth = vc.navigationController.viewControllers.count;
    [lines addObject:[NSString stringWithFormat:@"导航栈深度：%lu", (unsigned long)navDepth]];
    return lines;
}

#pragma mark - 日志
@interface GGTestLog : NSObject
+ (void)logLine:(NSString *)format, ...;
+ (NSArray<NSString *> *)lines;
+ (void)clear;
@end

@implementation GGTestLog
static NSMutableArray<NSString *> *_logLines = nil;
+ (NSMutableArray<NSString *> *)storage {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        _logLines = [NSMutableArray array];
    });
    return _logLines;
}
+ (void)logLine:(NSString *)format, ... {
    va_list args;
    va_start(args, format);
    NSString *text = [[NSString alloc] initWithFormat:format arguments:args];
    va_end(args);
    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    formatter.dateFormat = @"HH:mm:ss.SSS";
    NSString *line = [NSString stringWithFormat:@"[%@] %@", [formatter stringFromDate:[NSDate date]], text];
    NSLog(@"[GGPageStackTest] %@", line);
    @synchronized(self) {
        [[self storage] addObject:line];
    }
}
+ (NSArray<NSString *> *)lines {
    @synchronized(self) {
        return [[self storage] copy];
    }
}
+ (void)clear {
    @synchronized(self) {
        [[self storage] removeAllObjects];
    }
}
@end

#pragma mark - 日志页
@interface GGTestLogViewController : UIViewController
@end
@implementation GGTestLogViewController {
    UITextView *_textView;
    NSTimer *_refreshTimer;
}
- (instancetype)init {
    self = [super init];
    if (self) {
        self.title = @"测试日志";
        self.gg_pageStackIdentifier = @"page_test_log";
    }
    return self;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = GGTestColorBackground();
    _textView = [[UITextView alloc] initWithFrame:self.view.bounds];
    _textView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _textView.editable = NO;
    _textView.alwaysBounceVertical = YES;
    _textView.font = [UIFont fontWithName:@"Menlo" size:11] ?: [UIFont systemFontOfSize:11];
    _textView.textColor = GGTestColorTextNormal();
    _textView.backgroundColor = GGTestColorCellBackground();
    [self.view addSubview:_textView];
    self.navigationItem.rightBarButtonItems = @[
        [[UIBarButtonItem alloc] initWithTitle:@"清空" style:UIBarButtonItemStylePlain target:self action:@selector(clearLogs)],
        [[UIBarButtonItem alloc] initWithTitle:@"刷新" style:UIBarButtonItemStylePlain target:self action:@selector(refresh)]
    ];
    [self refresh];
}
- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if (!_refreshTimer) {
        __weak typeof(self) weakSelf = self;
        _refreshTimer = [NSTimer scheduledTimerWithTimeInterval:0.5 repeats:YES block:^(NSTimer *timer) {
            [weakSelf refresh];
        }];
    }
}
- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [_refreshTimer invalidate];
    _refreshTimer = nil;
}
- (void)refresh {
    NSString *text = [[GGTestLog lines] componentsJoinedByString:@"\n"];
    if (![text isEqualToString:_textView.text]) {
        _textView.text = text;
        if (text.length > 0) {
            [_textView scrollRangeToVisible:NSMakeRange(_textView.text.length - 1, 1)];
        }
    }
}
- (void)clearLogs {
    [GGTestLog clear];
    _textView.text = @"";
    [GGTestLog logLine:@"日志已清空"];
}
@end

#pragma mark - 场景编排工具（共享分类，精简）
@interface UIViewController (GGTestStackCompose)
- (void)ggtest_logStatus;
- (void)ggtest_dumpPageStack;
- (void)ggtest_dumpTreeNode:(UIViewController *)vc depth:(NSInteger)depth;
- (void)ggtest_pushPages:(NSArray<UIViewController *> *)pages;
- (void)ggtest_presentChain:(NSArray<UIViewController *> *)pages;
- (void)ggtest_presentNavWithRoot:(UIViewController *)root innerPages:(NSArray<UIViewController *> *)pages;
- (void)ggtest_pushPages:(NSArray<UIViewController *> *)pages toNavigationController:(UINavigationController *)nav;
- (void)ggtest_openLog;
@end
@implementation UIViewController (GGTestStackCompose)
- (void)ggtest_logStatus {
    [GGTestLog logLine:@"── 状态：%@ ──", GGTestDescribe(self)];
    [GGTestLog logLine:@"isPresented：%@", [self gg_isPresentedContainer] ? @"YES" : @"NO"];
    [GGTestLog logLine:@"isPresentedWithoutNavigationController：%@", [self gg_isPresentedRaw] ? @"YES" : @"NO"];
    [GGTestLog logLine:@"previousViewController：%@", GGTestDescribe([self gg_previousViewControllerInNav])];
    [GGTestLog logLine:@"lastViewController：%@", GGTestDescribe([self gg_stepBackTargetViewController])];
    [GGTestLog logLine:@"rootViewControllerInNavigation：%@", GGTestDescribe([self gg_navRootViewController])];
    [GGTestLog logLine:@"rootViewControllerInStack：%@", GGTestDescribe([self gg_stackRootViewController])];
}
- (void)ggtest_dumpPageStack {
    [GGTestLog logLine:@"==== 页面树 dump（自当前 %@ 向上回溯）====", GGTestDescribe(self)];
    [self ggtest_dumpBackward:self depth:0];
    [GGTestLog logLine:@"==== dump 结束 ===="];
}

/// 和GGPageStack搜寻方向一致：从传入vc向上回溯导航栈 + presenting链
- (void)ggtest_dumpBackward:(UIViewController *)vc depth:(NSInteger)depth {
    if (!vc) return;
    NSString *indent = [@"" stringByPaddingToLength:depth * 4 withString:@" " startingAtIndex:0];
    [GGTestLog logLine:@"%@%@", indent, GGTestDescribe(vc)];

    if ([vc isKindOfClass:[UINavigationController class]]) {
        // nav不再继续展开全部数组；nav的上一级走 presenting
        UIViewController *p = vc.presentingViewController;
        [self ggtest_dumpBackward:p depth:depth+1];
        return;
    }

    UINavigationController *nav = vc.navigationController;
    if (nav) {
        NSArray *allVCs = nav.viewControllers;
        NSInteger idx = [allVCs indexOfObject:vc];
        if (idx > 0) {
            // 取前一个页面
            UIViewController *prevVC = allVCs[idx - 1];
            [self ggtest_dumpBackward:prevVC depth:depth + 1];
        } else {
            // 当前是nav栈第一个，往上走nav容器
            [self ggtest_dumpBackward:nav depth:depth + 1];
        }
    } else {
        // 没有nav，直接走presenting
        [self ggtest_dumpBackward:vc.presentingViewController depth:depth + 1];
    }
}

- (void)ggtest_pushPages:(NSArray<UIViewController *> *)pages {
    if (pages.count == 0) return;
    UINavigationController *nav = self.navigationController;
    if (!nav) {
        [GGTestLog logLine:@"【错误】找不到导航控制器，终止批量push"];
        return;
    }
    UIViewController *first = pages.firstObject;
    NSArray<UIViewController *> *rest = pages.count > 1 ? [pages subarrayWithRange:NSMakeRange(1, pages.count - 1)] : @[];
    [GGTestLog logLine:@"push → %@（剩余 %lu 层）", GGTestDescribe(first), (unsigned long)rest.count];
    [nav pushViewController:first animated:NO];
    [GGTestLog logLine:@"push 完成：%@", GGTestDescribe(first)];
    if (rest.count > 0) {
        GGTestAfter(0.25, ^{
            [GGTestLog logLine:@"准备递归继续push剩余页面：%@", rest];
            [first ggtest_pushPages:rest];
        });
    }
}
- (void)ggtest_presentChain:(NSArray<UIViewController *> *)pages {
    if (pages.count == 0) return;
    UIViewController *first = pages.firstObject;
    NSArray<UIViewController *> *rest = pages.count > 1 ? [pages subarrayWithRange:NSMakeRange(1, pages.count - 1)] : @[];
    [GGTestLog logLine:@"present → %@（剩余 %lu 层）", GGTestDescribe(first), (unsigned long)rest.count];
    [self gg_fullScreenPresentViewController:first animated:YES completion:^{
        [GGTestLog logLine:@"present 完成：%@", GGTestDescribe(first)];
        if (rest.count > 0) {
            [first ggtest_presentChain:rest];
        }
    }];
}
- (void)ggtest_presentNavWithRoot:(UIViewController *)root innerPages:(NSArray<UIViewController *> *)pages {
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:root];
    nav.gg_pageStackIdentifier = @"nav_container";
    // present出来的Nav，根页面自动添加返回按钮，调用GGPageStack exitController
    root.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"返回" style:UIBarButtonItemStylePlain target:root action:@selector(ggtest_navBackAction)];
    [GGTestLog logLine:@"present UINavigationController(root=%@)", GGTestDescribe(root)];
    [GGTestLog logLine:@"present 完成后会依次 push %lu 个页面", (unsigned long)pages.count];
    [self gg_fullScreenPresentViewController:nav animated:YES completion:^{
        [GGTestLog logLine:@"present nav 完成"];
        [nav ggtest_pushPages:pages toNavigationController:nav];
    }];
}
- (void)ggtest_pushPages:(NSArray<UIViewController *> *)pages toNavigationController:(UINavigationController *)nav {
    if (pages.count == 0) return;
    UIViewController *first = pages.firstObject;
    NSArray<UIViewController *> *rest = pages.count > 1 ? [pages subarrayWithRange:NSMakeRange(1, pages.count - 1)] : @[];
    GGTestAfter(0.45, ^{
        [GGTestLog logLine:@"nav push → %@", GGTestDescribe(first)];
        [nav pushViewController:first animated:YES];
        [nav ggtest_pushPages:rest toNavigationController:nav];
    });
}
- (void)ggtest_openLog {
    GGTestLogViewController *logVC = [[GGTestLogViewController alloc] init];
    [self gg_showControllerInSameWay:logVC];
}
@end

#pragma mark - 给Nav根页面增加返回按钮Action
@interface UIViewController (GGTestNavBack)
- (void)ggtest_navBackAction;
@end
@implementation UIViewController (GGTestNavBack)
- (void)ggtest_navBackAction {
    [GGTestLog logLine:@"[导航返回按钮] 触发 exitController，VC=%@", GGTestDescribe(self)];
    [self exitController];
}
@end

#pragma mark - TableView 控制器（复用，二级页面使用）
typedef void (^GGTestActionBlock)(void);
@protocol GGTestSectionBuilder <NSObject>
- (void)addSection:(NSString *)title footer:(NSString *)footer;
- (void)addAction:(NSString *)title block:(GGTestActionBlock)block;
@end
@interface GGTestActionTableController : NSObject <UITableViewDataSource, UITableViewDelegate, GGTestSectionBuilder>
@property (nonatomic, weak) UIViewController *host;
- (void)attachToHost:(UIViewController *)host;
- (void)reload;
@end
@implementation GGTestActionTableController {
    UITableView *_tableView;
    NSArray<NSString *> *_infoLines;
    NSMutableArray<NSString *> *_sectionTitles;
    NSMutableArray<NSString *> *_sectionFooters;
    NSMutableArray<NSMutableArray<NSString *> *> *_actionTitles;
    NSMutableArray<NSMutableArray<GGTestActionBlock> *> *_actionBlocks;
}
- (instancetype)init {
    self = [super init];
    if (self) {
        _infoLines = @[];
        _sectionTitles = [NSMutableArray array];
        _sectionFooters = [NSMutableArray array];
        _actionTitles = [NSMutableArray array];
        _actionBlocks = [NSMutableArray array];
    }
    return self;
}
- (void)attachToHost:(UIViewController *)host {
    self.host = host;
    _tableView = [[UITableView alloc] initWithFrame:host.view.bounds style:UITableViewStyleGrouped];
    _tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _tableView.dataSource = self;
    _tableView.delegate = self;
    _tableView.allowsMultipleSelection = NO;
    _tableView.rowHeight = UITableViewAutomaticDimension;
    _tableView.estimatedRowHeight = 44.0;
    _tableView.backgroundColor = GGTestColorBackground();
    _tableView.separatorColor = [UIColor separatorColor];
    [_tableView registerClass:[UITableViewCell class] forCellReuseIdentifier:kGGTestCellId];
    [host.view addSubview:_tableView];
}
- (void)addSection:(NSString *)title footer:(NSString *)footer {
    [_sectionTitles addObject:title ?: @"操作"];
    [_sectionFooters addObject:footer ?: @""];
    [_actionTitles addObject:[NSMutableArray array]];
    [_actionBlocks addObject:[NSMutableArray array]];
}
- (void)addAction:(NSString *)title block:(GGTestActionBlock)block {
    if (_sectionTitles.count == 0) {
        [self addSection:@"操作" footer:@""];
    }
    GGTestActionBlock copiedBlock = block;
    if (!copiedBlock) copiedBlock = ^{};
    [_actionTitles.lastObject addObject:title ?: @"未命名操作"];
    [_actionBlocks.lastObject addObject:copiedBlock];
}
- (void)reload {
    _infoLines = GGTestInfoLines(self.host);
    [_tableView reloadData];
}
#pragma mark UITableViewDataSource
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 1 + (NSInteger)_sectionTitles.count;
}
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section == 0) return (NSInteger)_infoLines.count;
    return (NSInteger)[[_actionTitles objectAtIndex:(NSUInteger)(section - 1)] count];
}
- (nullable NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (section == 0) return @"当前页面状态";
    return [_sectionTitles objectAtIndex:(NSUInteger)(section - 1)];
}
- (nullable NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    if (section == 0) return @"此组为只读状态，方便对照每一步操作前后的变化。";
    NSString *footer = [_sectionFooters objectAtIndex:(NSUInteger)(section - 1)];
    return footer.length > 0 ? footer : nil;
}
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:kGGTestCellId forIndexPath:indexPath];
    cell.textLabel.numberOfLines = 0;
    cell.backgroundColor = GGTestColorCellBackground();
    if (indexPath.section == 0) {
        cell.textLabel.font = [UIFont fontWithName:@"Menlo" size:11] ?: [UIFont systemFontOfSize:11];
        cell.textLabel.textColor = GGTestColorTextDim();
        cell.textLabel.text = [_infoLines objectAtIndex:(NSUInteger)indexPath.row];
        cell.accessoryType = UITableViewCellAccessoryNone;
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    } else {
        cell.textLabel.font = [UIFont systemFontOfSize:14];
        cell.textLabel.textColor = GGTestColorTextNormal();
        cell.textLabel.text = [[_actionTitles objectAtIndex:(NSUInteger)(indexPath.section - 1)] objectAtIndex:(NSUInteger)indexPath.row];
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    }
    return cell;
}
#pragma mark UITableViewDelegate
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section == 0) return;
    GGTestActionBlock block = [[_actionBlocks objectAtIndex:(NSUInteger)(indexPath.section - 1)] objectAtIndex:(NSUInteger)indexPath.row];
    if (block) block();
    [self reload];
}
@end

#pragma mark - 测试页基类（保持不变）
@protocol GGTestSectionBuilder;
@interface GGTestBasePageViewController : UIViewController <GGTestSectionBuilder>
@property (nonatomic, copy) NSString *testTitle;
@property (nonatomic, copy) NSString *testIdentifier;
- (instancetype)initWithPageTitle:(NSString *)title identifier:(NSString *)identifier;
- (void)buildSections;
- (void)addSection:(NSString *)title footer:(NSString *)footer;
- (void)addAction:(NSString *)title block:(GGTestActionBlock)block;
@end
static void GGTestAddEntryActions(id<GGTestSectionBuilder> builder, UIViewController *vc);
@implementation GGTestBasePageViewController {
    GGTestActionTableController *_table;
}
- (instancetype)initWithPageTitle:(NSString *)title identifier:(NSString *)identifier {
    self = [super init];
    if (self) {
        self.testTitle = title;
        self.testIdentifier = identifier;
    }
    return self;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = self.testTitle;
    self.gg_pageStackIdentifier = self.testIdentifier;
    
    self.view.backgroundColor = GGTestColorBackground();
    _table = [[GGTestActionTableController alloc] init];
    [_table attachToHost:self];
    [self buildSections];
    [_table reload];
}
- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [_table reload];
}
- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [GGTestLog logLine:@"▶ 进入页面 %@", GGTestDescribe(self)];
}
- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    if (self.isMovingFromParentViewController || self.isBeingDismissed) {
        [GGTestLog logLine:@"◀ 离开页面 %@", GGTestDescribe(self)];
    }
}
- (void)buildSections {
    GGTestAddEntryActions(self, self);
}
- (void)addSection:(NSString *)title footer:(NSString *)footer {
    [_table addSection:title footer:footer];
}
- (void)addAction:(NSString *)title block:(GGTestActionBlock)block {
    [_table addAction:title block:block];
}
@end

#pragma mark - 各个测试子页面 A/B/C/D/E/Root/RootB（保留原有逻辑）
@interface GGTestPageAViewController : GGTestBasePageViewController
@end
@implementation GGTestPageAViewController
- (instancetype)init {
    return [self initWithPageTitle:@"测试页 A" identifier:@"page_a"];
}
- (void)buildSections {
    [super buildSections];
    __weak typeof(self) weakSelf = self;
    [self addSection:@"本页专属：同名类多实例" footer:@"验证 seek 从当前起点self向下遍历，取栈内最近匹配；popTo 停在最近的A。"];
    [self addAction:@"push 另一个 A（同名类第二个实例）" block:^{
        [weakSelf ggtest_pushPages:@[[GGTestPageAViewController new]]];
    }];
    [self addAction:@"按类名回退到 A（两个 A 都在栈里时，预期停在最近的那个 A）" block:^{
        NSString *targetCls = NSStringFromClass(GGTestPageAViewController.class);
        [GGTestLog logLine:@"[诊断] 开始按类名回退，目标类：%@，当前VC：%@", targetCls, GGTestDescribe(weakSelf)];
        BOOL ok = [weakSelf gg_exitControllerWithClassName:targetCls completion:^{
            [GGTestLog logLine:@"[诊断] 回退到 A 的 completion 已回调"];
        }];
        [GGTestLog logLine:@"[诊断] gg_exitControllerWithClassName:A 返回值：%@", ok ? @"YES(命中)" : @"NO(未找到匹配)"];
        if (!ok) {
            [GGTestLog logLine:@"[诊断提示] 未找到匹配：检查遍历起点self、导航栈、present子树是否包含该类"];
        }
    }];
}
@end

@interface GGTestPageBViewController : GGTestBasePageViewController
@end
@implementation GGTestPageBViewController
- (instancetype)init {
    return [self initWithPageTitle:@"测试页 B" identifier:@"page_b"];
}
- (void)buildSections {
    [super buildSections];
    __weak typeof(self) weakSelf = self;
    [self addSection:@"本页专属：present 链" footer:@"多层present场景，从本页回退A，按GGPageStack契约：从self出发向上present链查找匹配。"];
    [self addAction:@"present 一个新的 B（嵌套 present 同名类）" block:^{
        [weakSelf ggtest_presentChain:@[[GGTestPageBViewController new]]];
    }];
}
@end

@interface GGTestPageCViewController : GGTestBasePageViewController
@end
@implementation GGTestPageCViewController
- (instancetype)init {
    return [self initWithPageTitle:@"测试页 C" identifier:@"page_c"];
}
- (void)buildSections {
    [super buildSections];
    __weak typeof(self) weakSelf = self;
    [self addSection:@"本页专属：栈顶自匹配" footer:@"目标就是检索起点self本身：契约返回YES，无任何页面跳转。"];
    [self addAction:@"按类名回退到 C 自身（预期 YES + 无跳转）" block:^{
        NSString *targetCls = NSStringFromClass(GGTestPageCViewController.class);
        [GGTestLog logLine:@"[诊断] 自匹配测试，目标类：%@，当前VC：%@", targetCls, GGTestDescribe(weakSelf)];
        BOOL ok = [weakSelf gg_exitControllerWithClassName:targetCls animated:NO completion:^{
            [GGTestLog logLine:@"[诊断] 回退到自身的 completion 已回调"];
        }];
        [GGTestLog logLine:@"[诊断] gg_exitControllerWithClassName:C 返回值：%@", ok ? @"YES(自匹配命中，不跳转)" : @"NO(异常，自匹配必须命中)"];
        if (!ok) {
            [GGTestLog logLine:@"[诊断提示] 严重异常：自匹配失败，请检查matcher或seek逻辑"];
        }
    }];
}
@end

@interface GGTestPageDViewController : GGTestBasePageViewController
@end
@implementation GGTestPageDViewController
- (instancetype)init {
    return [self initWithPageTitle:@"测试页 D" identifier:@"page_d"];
}
- (void)buildSections {
    [super buildSections];
    __weak typeof(self) weakSelf = self;
    [self addSection:@"本页专属：无导航 present" footer:@"D被全屏present、不在nav内；isPresentedWithoutNavigationController == YES，exit走直接dismiss分支。"];
    [self addAction:@"present 另一个 D（同名类嵌套 present）" block:^{
        [weakSelf ggtest_presentChain:@[[GGTestPageDViewController new]]];
    }];
    [self addAction:@"确认 isPresentedWithoutNavigationController 分支" block:^{
        BOOL flag = [weakSelf gg_isPresentedRaw];
        [GGTestLog logLine:@"[诊断] isPresentedWithoutNavigationController：%@（预期 YES，无导航present）", flag ? @"YES" : @"NO"];
        if (!flag) {
            [GGTestLog logLine:@"[诊断提示] 预期不匹配：当前D不在UINavigationController中且由present弹出，该值应为YES"];
        }
    }];
}
@end

@interface GGTestPageEViewController : GGTestBasePageViewController
@end
@implementation GGTestPageEViewController
- (instancetype)init {
    return [self initWithPageTitle:@"测试页 E" identifier:@"page_e"];
}
@end

@interface GGTestRootPageViewController : GGTestBasePageViewController
@end
@implementation GGTestRootPageViewController
- (instancetype)init {
    return [self initWithPageTitle:@"导航根页" identifier:@"page_root"];
}
- (void)buildSections {
    [super buildSections];
    __weak typeof(self) weakSelf = self;
    [self addSection:@"本页专属：present 出来的 nav 根" footer:@"本页是present出来UINavigationController的root，exit契约：dismiss整条nav，而不是pop。"];
    [self addAction:@"退出当前页（预期 dismiss 整个 nav）" block:^{
        UIViewController *page = weakSelf;
        if (!page) return;
        BOOL isNavRoot = (page.navigationController.viewControllers.firstObject == page);
        BOOL navPresented = (page.navigationController.presentingViewController != nil);
        [GGTestLog logLine:@"[诊断] isNavRoot：%@ / nav 被 present：%@", isNavRoot ? @"YES" : @"NO", navPresented ? @"YES" : @"NO"];
        if (isNavRoot && navPresented) {
            [GGTestLog logLine:@"[诊断预期] 命中nav根present分支，将dismiss整个UINavigationController"];
        } else {
            [GGTestLog logLine:@"[诊断预期] 不命中nav根present分支，走常规exit逻辑"];
        }
        [page exitController];
    }];
}
@end

@interface GGTestRootBPageViewController : GGTestBasePageViewController
@end
@implementation GGTestRootBPageViewController
- (instancetype)init {
    return [self initWithPageTitle:@"导航根页 B" identifier:@"page_root_b"];
}
- (void)buildSections {
    [super buildSections];
    __weak typeof(self) weakSelf = self;
    [self addSection:@"本页专属：深层嵌套" footer:@"场景：nav1 → A → nav2(root=B) → B页 → C页；从C按标识回退page_root：在self(C)起点向上查找page_root，找到后执行对应回退。"];
    [self addAction:@"按标识回退 page_root" block:^{
        NSString *targetId = @"page_root";
        [GGTestLog logLine:@"[诊断] 按标识回退，目标id=%@，起点=%@", targetId, GGTestDescribe(weakSelf)];
        BOOL ok = [weakSelf gg_exitControllerWithIdentifier:targetId completion:nil];
        [GGTestLog logLine:@"[诊断] gg_exitControllerWithIdentifier:page_root 返回值：%@", ok ? @"YES(找到并执行回退)" : @"NO(未找到匹配)"];
        if (!ok) {
            [GGTestLog logLine:@"[诊断提示] 未匹配：从当前self向上present/nav栈，不存在gg_pageStackIdentifier=page_root的VC"];
        }
    }];
}
@end

#pragma mark - 通用操作分组（子页面共用）
static void GGTestAddEntryActions(id<GGTestSectionBuilder> builder, UIViewController *vc) {
    __weak UIViewController *weakVC = vc;
    // ---------------- 向前打开 ----------------
    [builder addSection:@"向前打开（Push / Present）"
                 footer:@"有导航栈时默认 push；无导航栈时全屏 present。每一步的细节请到目标页面继续操作，本页日志会同步记录。"];
    [builder addAction:@"push 页面 A（gg_showControllerInSameWay: 默认）" block:^{
        [weakVC ggtest_pushPages:@[[GGTestPageAViewController new]]];
    }];
    [builder addAction:@"push 页面 B（preferPushIfHasNav:NO）" block:^{
        UIViewController *page = [GGTestPageBViewController new];
        [GGTestLog logLine:@"gg_showControllerInSameWay:preferPushIfHasNav:NO → %@", GGTestDescribe(page)];
        [weakVC gg_showControllerInSameWay:page animated:YES preferPushIfHasNav:NO block:^{
            [GGTestLog logLine:@"打开完成：%@", GGTestDescribe(page)];
        }];
    }];
    [builder addAction:@"push 页面 C 并打印 completion" block:^{
        UIViewController *page = [GGTestPageCViewController new];
        [weakVC gg_showControllerInSameWay:page animated:YES block:^{
            [GGTestLog logLine:@"push 完成回调：%@", GGTestDescribe(page)];
        }];
    }];
    [builder addAction:@"present 页面 D（全屏、无导航）" block:^{
        UIViewController *page = [GGTestPageDViewController new];
        [GGTestLog logLine:@"fullScreenPresentViewController → %@", GGTestDescribe(page)];
        [weakVC gg_fullScreenPresentViewController:page animated:YES completion:^{
            [GGTestLog logLine:@"present 完成：%@（isPresentedWithoutNavigationController 预期 YES）", GGTestDescribe(page)];
        }];
    }];
    [builder addAction:@"present 页面 C（验证无导航 present）" block:^{
        [weakVC ggtest_presentChain:@[[GGTestPageCViewController new]]];
    }];
    [builder addAction:@"present 导航容器(root=根页) 并 push A、B（跨栈回退）" block:^{
        [weakVC ggtest_presentNavWithRoot:[GGTestRootPageViewController new]
                                  innerPages:@[[GGTestPageAViewController new], [GGTestPageBViewController new]]];
        [GGTestLog logLine:@"预期：在 B 上按类名回退 A → nav 内部 popTo A，nav 本身保留"];
    }];
    [builder addAction:@"present 三层链 D→A→B（一次 dismiss 整条子链）" block:^{
        [weakVC ggtest_presentChain:@[[GGTestPageDViewController new],
                                      [GGTestPageAViewController new],
                                      [GGTestPageBViewController new]]];
        [GGTestLog logLine:@"预期：在 B 上按标识回退 page_d → A、B 一起被关闭，回到 D"];
    }];
    [builder addAction:@"push 同栈链 A→B→C（停在 C，供回退/删除测试）" block:^{
        [weakVC ggtest_pushPages:@[[GGTestPageAViewController new],
                                   [GGTestPageBViewController new],
                                   [GGTestPageCViewController new]]];
    }];
    // ---------------- 回退 ----------------
    [builder addAction:@"🔙 返回测试台(page_test_home)" block:^{
        [GGTestLog logLine:@"【测试】从 %@ 发起回退到测试台（id:page_test_home）", NSStringFromClass(weakVC.class)];
        [GGTestLog logLine:@"==== 当前导航栈所有vc的identifier ===="];
        UINavigationController *nav = weakVC.navigationController;
        for (UIViewController *vc in nav.viewControllers) {
            [GGTestLog logLine:@"%@ : %@", NSStringFromClass(vc.class), vc.gg_pageStackIdentifier];
        }
        BOOL ok = [weakVC gg_exitControllerWithIdentifier:@"page_test_home" completion:^{
            [GGTestLog logLine:@"[诊断] 按标识回退 测试台 的 completion 已回调"];
        }];
        [GGTestLog logLine:@"[诊断] 退出到 测试台 返回值：%@", ok ? @"YES" : @"NO"];
        if (!ok) [GGTestLog logLine:@"[诊断提示] 未找到 测试台：检查链上VC的gg_pageStackIdentifier"];
    }];
    [builder addSection:@"回退（Pop）"
                 footer:@"按类名 / 按标识两个入口最终都走同一个 gg_popToViewControllerWithMatcher: 内核，这里分别覆盖同栈、跨 present、未命中三种结果。"];
    [builder addAction:@"退出当前页（exitController）" block:^{
        [GGTestLog logLine:@"[诊断] exitController：%@", GGTestDescribe(weakVC)];
        [weakVC exitController];
    }];
    [builder addAction:@"退出当前页（exitControllerWithAnimated:NO）" block:^{
        [GGTestLog logLine:@"[诊断] exitControllerWithAnimated:NO：%@", GGTestDescribe(weakVC)];
        [weakVC exitControllerWithAnimated:NO completion:^{
            [GGTestLog logLine:@"[诊断] 退出完成回调"];
        }];
    }];
    [builder addAction:@"按类名回退到 B" block:^{
        NSString *clsName = NSStringFromClass(GGTestPageBViewController.class);
        [GGTestLog logLine:@"[诊断] 回退目标类 %@，起点 %@", clsName, GGTestDescribe(weakVC)];
        BOOL ok = [weakVC gg_exitControllerWithClassName:clsName completion:^{
            [GGTestLog logLine:@"[诊断] 回退 B 的 completion 已回调"];
        }];
        [GGTestLog logLine:@"[诊断] 退出到 B 返回值：%@（同栈预期 YES）", ok ? @"YES" : @"NO"];
        if (!ok) [GGTestLog logLine:@"[诊断提示] 未找到B：检查从self出发的nav栈/present链是否包含GGTestPageBViewController"];
    }];
    [builder addAction:@"按类名回退到 A" block:^{
        NSString *clsName = NSStringFromClass(GGTestPageAViewController.class);
        [GGTestLog logLine:@"[诊断] 回退目标类 %@，起点 %@", clsName, GGTestDescribe(weakVC)];
        BOOL ok = [weakVC gg_exitControllerWithClassName:clsName animated:YES completion:^{
            [GGTestLog logLine:@"[诊断] 回退 A 的 completion 已回调"];
        }];
        [GGTestLog logLine:@"[诊断] 退出到 A 返回值：%@", ok ? @"YES" : @"NO"];
        if (!ok) [GGTestLog logLine:@"[诊断提示] 未找到A：检查从self出发的nav栈/present链"];
    }];
    [builder addAction:@"按类名回退到不存在的类（预期 NO）" block:^{
        NSString *fakeCls = @"GGNotExistViewController";
        [GGTestLog logLine:@"[诊断] 回退不存在类 %@，起点 %@", fakeCls, GGTestDescribe(weakVC)];
        BOOL ok = [weakVC gg_exitControllerWithClassName:fakeCls completion:^{
            [GGTestLog logLine:@"[诊断] 未命中时 completion 仍然回调（预期行为）"];
        }];
        [GGTestLog logLine:@"[诊断] 退出到不存在类 返回值：%@（预期 NO）", ok ? @"YES(异常命中)" : @"NO(符合预期)"];
        if (ok) [GGTestLog logLine:@"[诊断提示] 严重异常：匹配器命中不存在类，请检查GGPageStackClassMatcher全等逻辑"];
    }];
    [builder addAction:@"按类名回退到 UINavigationController（容器类名边界）" block:^{
        NSString *clsName = NSStringFromClass([UINavigationController class]);
        [GGTestLog logLine:@"[诊断] 回退目标类 UINavigationController，起点 %@", GGTestDescribe(weakVC)];
        BOOL ok = [weakVC gg_exitControllerWithClassName:clsName completion:^{
            [GGTestLog logLine:@"[诊断] 容器类名回退 completion 已回调"];
        }];
        [GGTestLog logLine:@"[诊断] 退出到 UINavigationController 返回值：%@（观察是否命中 present 链上的 nav）", ok ? @"YES" : @"NO"];
    }];
    [builder addAction:@"按标识回退 page_a" block:^{
        NSString *tid = @"page_a";
        [GGTestLog logLine:@"[诊断] 回退标识 %@，起点 %@", tid, GGTestDescribe(weakVC)];
        BOOL ok = [weakVC gg_exitControllerWithIdentifier:tid completion:^{
            [GGTestLog logLine:@"[诊断] 按标识回退 page_a 的 completion 已回调"];
        }];
        [GGTestLog logLine:@"[诊断] 退出到 page_a 返回值：%@", ok ? @"YES" : @"NO"];
        if (!ok) [GGTestLog logLine:@"[诊断提示] 未找到page_a：检查链上VC的gg_pageStackIdentifier"];
    }];
    [builder addAction:@"按标识回退 page_root" block:^{
        NSString *tid = @"page_root";
        [GGTestLog logLine:@"[诊断] 回退标识 %@，起点 %@", tid, GGTestDescribe(weakVC)];
        BOOL ok = [weakVC gg_exitControllerWithIdentifier:tid animated:YES completion:nil];
        [GGTestLog logLine:@"[诊断] 退出到 page_root 返回值：%@", ok ? @"YES" : @"NO"];
    }];
    [builder addAction:@"按标识回退 page_root_b" block:^{
        NSString *tid = @"page_root_b";
        [GGTestLog logLine:@"[诊断] 回退标识 %@，起点 %@", tid, GGTestDescribe(weakVC)];
        BOOL ok = [weakVC gg_exitControllerWithIdentifier:tid completion:nil];
        [GGTestLog logLine:@"[诊断] 退出到 page_root_b 返回值：%@", ok ? @"YES" : @"NO"];
    }];
    [builder addAction:@"按标识回退不存在的标识（预期 NO）" block:^{
        NSString *fakeId = @"page_not_exist";
        [GGTestLog logLine:@"[诊断] 回退不存在标识 %@，起点 %@", fakeId, GGTestDescribe(weakVC)];
        BOOL ok = [weakVC gg_exitControllerWithIdentifier:fakeId animated:YES completion:^{
            [GGTestLog logLine:@"[诊断] 标识未命中时 completion 仍然回调（预期行为）"];
        }];
        [GGTestLog logLine:@"[诊断] 退出到不存在标识 返回值：%@（预期 NO）", ok ? @"YES(异常命中)" : @"NO(符合预期)"];
        if (ok) [GGTestLog logLine:@"[诊断提示] 严重异常：GGPageStackIdentifierMatcher匹配错误"];
    }];
    [builder addAction:@"matcher 传 nil（内核防御，预期 NO）" block:^{
        [GGTestLog logLine:@"[诊断] 直接调用gg_popToViewControllerWithMatcher:nil，起点 %@", GGTestDescribe(weakVC)];
        BOOL ok = [weakVC gg_popToViewControllerWithMatcher:nil animated:YES completion:^{
            [GGTestLog logLine:@"[诊断] matcher nil 时 completion 已回调"];
        }];
        [GGTestLog logLine:@"[诊断] matcher nil 返回值：%@（预期 NO）", ok ? @"YES(异常)" : @"NO(符合防御逻辑)"];
        if (ok) [GGTestLog logLine:@"[诊断提示] 内核防御失效，gg_popToViewControllerWithMatcher必须判空返回NO"];
    }];
    // ---------------- 栈删除 ----------------
    [builder addSection:@"栈内删除（gg_deleteControllerInNavigationStackAtFirstClassName:lastClassName:）"
                 footer:@"仅同导航栈有效，present 状态下直接返回 NO。建议先用上面的「push 同栈链 A→B→C」或测试台的五层链构造数据。"];
    [builder addAction:@"删除 A 与 C 之间（预期移除 B）" block:^{
        NSString *clsA = NSStringFromClass(GGTestPageAViewController.class);
        NSString *clsC = NSStringFromClass(GGTestPageCViewController.class);
        [GGTestLog logLine:@"[诊断] 删除区间：first=%@ last=%@，起点VC=%@", clsA, clsC, GGTestDescribe(weakVC)];
        BOOL ok = [weakVC gg_deleteControllerInNavigationStackAtFirstClassName:clsA
                                                                lastClassName:clsC];
        [GGTestLog logLine:@"[诊断] 删除 A~C 之间 返回值：%@（同栈、A在C前预期 YES，B被移除）", ok ? @"YES" : @"NO"];
        if (!ok) [GGTestLog logLine:@"[诊断提示] 删除失败：检查当前是否在present、栈内是否同时存在A和C、A索引 < C索引、中间至少1个VC"];
        [weakVC ggtest_dumpPageStack];
    }];
    [builder addAction:@"删除 A 与 B（相邻，预期 NO）" block:^{
        NSString *clsA = NSStringFromClass(GGTestPageAViewController.class);
        NSString *clsB = NSStringFromClass(GGTestPageBViewController.class);
        [GGTestLog logLine:@"[诊断] 删除区间：first=%@ last=%@，相邻无中间节点，预期NO", clsA, clsB];
        BOOL ok = [weakVC gg_deleteControllerInNavigationStackAtFirstClassName:clsA
                                                                lastClassName:clsB];
        [GGTestLog logLine:@"[诊断] 删除 A~B（相邻）返回值：%@（预期 NO）", ok ? @"YES(异常)" : @"NO(符合预期)"];
    }];
    [builder addAction:@"删除 A 与 A（首尾相同，预期 NO）" block:^{
        NSString *clsA = NSStringFromClass(GGTestPageAViewController.class);
        [GGTestLog logLine:@"[诊断] 删除区间：first=last=%@，预期NO", clsA];
        BOOL ok = [weakVC gg_deleteControllerInNavigationStackAtFirstClassName:clsA
                                                                lastClassName:clsA];
        [GGTestLog logLine:@"[诊断] 删除 A~A 返回值：%@（预期 NO）", ok ? @"YES(异常)" : @"NO(符合预期)"];
    }];
    [builder addAction:@"删除 不存在类 与 C（预期 NO）" block:^{
        NSString *fakeCls = @"GGNotExistViewController";
        NSString *clsC = NSStringFromClass(GGTestPageCViewController.class);
        [GGTestLog logLine:@"[诊断] 删除区间 first=%@ last=%@，first不存在，预期NO", fakeCls, clsC];
        BOOL ok = [weakVC gg_deleteControllerInNavigationStackAtFirstClassName:fakeCls
                                                                lastClassName:clsC];
        [GGTestLog logLine:@"[诊断] 删除 不存在类~C 返回值：%@（预期 NO）", ok ? @"YES(异常)" : @"NO(符合预期)"];
    }];
    [builder addAction:@"删除 A 与 E（预期移除 B、C、D）" block:^{
        NSString *clsA = NSStringFromClass(GGTestPageAViewController.class);
        NSString *clsE = NSStringFromClass(GGTestPageEViewController.class);
        [GGTestLog logLine:@"[诊断] 删除区间：first=%@ last=%@，预期移除B/C/D，保留A、E", clsA, clsE];
        BOOL ok = [weakVC gg_deleteControllerInNavigationStackAtFirstClassName:clsA
                                                                lastClassName:clsE];
        [GGTestLog logLine:@"[诊断] 删除 A~E 返回值：%@（五层链上预期 YES）", ok ? @"YES" : @"NO"];
        if (!ok) [GGTestLog logLine:@"[诊断提示] 删除失败：确认栈内同时有A、E，A在E前面，中间存在多个VC，当前不在present"];
        [weakVC ggtest_dumpPageStack];
    }];
    // ---------------- 查询 / 日志 ----------------
    [builder addSection:@"查询与日志" footer:nil];
    [builder addAction:@"打印当前页面状态" block:^{
        [weakVC ggtest_logStatus];
    }];
    [builder addAction:@"dump 完整页面树（nav + present 递归）" block:^{
        [weakVC ggtest_dumpPageStack];
    }];
    [builder addAction:@"打开实时日志" block:^{
        [weakVC ggtest_openLog];
    }];
    [builder addAction:@"清空日志" block:^{
        [GGTestLog clear];
        [GGTestLog logLine:@"日志已清空"];
    }];
}

#pragma mark - 二级详情页面：GGTestSceneDetailViewController（新！每个场景进入这个页面，执行场景初始化）
@interface GGTestSceneDetailViewController : GGTestBasePageViewController
@property (nonatomic, copy) void (^sceneSetupBlock)(UIViewController *hostVC);
@property (nonatomic, copy) NSString *sceneDesc;
@end
@implementation GGTestSceneDetailViewController
- (instancetype)initWithTitle:(NSString *)title identifier:(NSString *)identifier sceneBlock:(void(^)(UIViewController *host))block sceneDesc:(NSString *)desc {
    self = [super initWithPageTitle:title identifier:identifier];
    if (self) {
        _sceneSetupBlock = block;
        _sceneDesc = [desc copy];
    }
    return self;
}

//- (void)viewDidAppear:(BOOL)animated {
//    [super viewDidAppear:animated];
//    if (self.sceneSetupBlock) {
//        [GGTestLog logLine:@"==== 开始构建场景：%@ ====", self.sceneDesc];
//        self.sceneSetupBlock(self);
//    }
//}

- (void)viewDidLoad {
    [super viewDidLoad];
    
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (self.sceneSetupBlock) {
            [GGTestLog logLine:@"==== 开始构建场景：%@ ====", self.sceneDesc];
            self.sceneSetupBlock(self);
        }
    });
}

- (void)buildSections {
    [super buildSections];
    __weak typeof(self) weakSelf = self;
    // 在栈删除分组追加【按标识删除】配套测试项
    [self addSection:@"栈内删除（按 gg_pageStackIdentifier）"
                 footer:@"仅同导航栈有效，present 状态直接拒绝。首尾标识保留，中间全部移除。"];

    [self addAction:@"删除 page_a 与 page_c 之间（预期移除 B）" block:^{
        NSString *idA = @"page_a";
        NSString *idC = @"page_c";
        [GGTestLog logLine:@"[诊断] 按标识删除区间：first=%@ last=%@，起点VC=%@", idA, idC, GGTestDescribe(weakSelf)];
        BOOL ok = [weakSelf gg_deleteControllerInNavigationStackAtFirstIdentifier:idA
                                                                lastIdentifier:idC];
        [GGTestLog logLine:@"[诊断] 删除 page_a ~ page_c 之间 返回值：%@（同栈、A在C前预期 YES，B被移除）", ok ? @"YES" : @"NO"];
        if (!ok) [GGTestLog logLine:@"[诊断提示] 删除失败：检查是否present、栈内同时存在page_a/page_c、索引顺序合法"];
        [weakSelf ggtest_dumpPageStack];
    }];

    [self addAction:@"删除 page_a 与 page_b（相邻，预期 NO）" block:^{
        NSString *idA = @"page_a";
        NSString *idB = @"page_b";
        [GGTestLog logLine:@"[诊断] 按标识删除区间：first=%@ last=%@，相邻无中间节点，预期NO", idA, idB];
        BOOL ok = [weakSelf gg_deleteControllerInNavigationStackAtFirstIdentifier:idA
                                                                lastIdentifier:idB];
        [GGTestLog logLine:@"[诊断] 删除 page_a ~ page_b（相邻）返回值：%@（预期 NO）", ok ? @"YES(异常)" : @"NO(符合预期)"];
    }];

    [self addAction:@"删除 page_a 与 page_a（首尾相同，预期 NO）" block:^{
        NSString *idA = @"page_a";
        [GGTestLog logLine:@"[诊断] 按标识删除区间：first=last=%@，预期NO", idA];
        BOOL ok = [weakSelf gg_deleteControllerInNavigationStackAtFirstIdentifier:idA
                                                                lastIdentifier:idA];
        [GGTestLog logLine:@"[诊断] 删除 page_a ~ page_a 返回值：%@（预期 NO）", ok ? @"YES(异常)" : @"NO(符合预期)"];
    }];

    [self addAction:@"删除 page_a 与 page_e（预期移除 B、C、D）" block:^{
        NSString *idA = @"page_a";
        NSString *idE = @"page_e";
        [GGTestLog logLine:@"[诊断] 按标识删除区间：first=%@ last=%@，预期移除B/C/D，保留A、E", idA, idE];
        BOOL ok = [weakSelf gg_deleteControllerInNavigationStackAtFirstIdentifier:idA
                                                                lastIdentifier:idE];
        [GGTestLog logLine:@"[诊断] 删除 page_a ~ page_e 返回值：%@（五层链上预期 YES）", ok ? @"YES" : @"NO"];
        if (!ok) [GGTestLog logLine:@"[诊断提示] 删除失败：确认栈内有page_a、page_e，顺序正确，不在present"];
        [weakSelf ggtest_dumpPageStack];
    }];

    [self addAction:@"删除不存在标识与 page_c（预期 NO）" block:^{
        NSString *fakeId = @"page_not_exist";
        NSString *idC = @"page_c";
        [GGTestLog logLine:@"[诊断] 按标识删除区间 first=%@ last=%@，first不存在，预期NO", fakeId, idC];
        BOOL ok = [weakSelf gg_deleteControllerInNavigationStackAtFirstIdentifier:fakeId
                                                                lastIdentifier:idC];
        [GGTestLog logLine:@"[诊断] 删除 不存在id ~ page_c 返回值：%@（预期 NO）", ok ? @"YES(异常)" : @"NO(符合预期)"];
    }];
}

@end

#pragma mark - 首页【场景选择总入口】
@interface GGPAGESTACKViewController ()
@property (nonatomic, strong) GGTestActionTableController *table;
@end
@implementation GGPAGESTACKViewController

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [GGTestLog logLine:@"▶ 进入页面 %@", GGTestDescribe(self)];
}
- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    if (self.isMovingFromParentViewController || self.isBeingDismissed) {
        [GGTestLog logLine:@"◀ 离开页面 %@", GGTestDescribe(self)];
    }
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"GGPageStack 场景选择";
    self.gg_pageStackIdentifier = @"page_test_home";
    
    self.view.backgroundColor = GGTestColorBackground();
    _table = [[GGTestActionTableController alloc] init];
    [_table attachToHost:self];
    [self buildSceneList];
    [_table reload];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [_table reload];
}

- (void)buildSceneList {
    __weak typeof(self) weakSelf = self;
    [_table addSection:@"场景列表" footer:@"点击进入，自动构造页面栈，然后在详情页执行回退、删除等API测试"];

    [_table addAction:@"场景1：导航链 A→B→C（测试pop、类名删除、标识删除）" block:^{
        GGTestSceneDetailViewController *sceneVC = [[GGTestSceneDetailViewController alloc] initWithTitle:@"场景 A→B→C" identifier:@"scene_abc" sceneBlock:^(UIViewController *host) {
            [host ggtest_pushPages:@[
                [GGTestPageAViewController new],
                [GGTestPageBViewController new],
                [GGTestPageCViewController new]
            ]];
        } sceneDesc:@"导航栈 A → B → C"];
        [weakSelf gg_showControllerInSameWay:sceneVC];
    }];

    [_table addAction:@"场景2：present Nav容器（root=Root）内部A→B" block:^{
        GGTestSceneDetailViewController *sceneVC = [[GGTestSceneDetailViewController alloc] initWithTitle:@"present Nav容器" identifier:@"scene_present_nav" sceneBlock:^(UIViewController *host) {
            [host ggtest_presentNavWithRoot:[GGTestRootPageViewController new] innerPages:@[
                [GGTestPageAViewController new],
                [GGTestPageBViewController new]
            ]];
        } sceneDesc:@"present UINavigationController，root(Root) push A,B"];
        [weakSelf gg_showControllerInSameWay:sceneVC];
    }];

    [_table addAction:@"场景3：多层present D→A→B" block:^{
        GGTestSceneDetailViewController *sceneVC = [[GGTestSceneDetailViewController alloc] initWithTitle:@"多层present D→A→B" identifier:@"scene_present_chain" sceneBlock:^(UIViewController *host) {
            [host ggtest_presentChain:@[
                [GGTestPageDViewController new],
                [GGTestPageAViewController new],
                [GGTestPageBViewController new]
            ]];
        } sceneDesc:@"全屏present链式 D → A → B，无导航"];
        [weakSelf gg_showControllerInSameWay:sceneVC];
    }];

    [_table addAction:@"场景4：五层导航链 A→B→C→D→E（删除A-E中间）" block:^{
        GGTestSceneDetailViewController *sceneVC = [[GGTestSceneDetailViewController alloc] initWithTitle:@"五层导航链A-B-C-D-E" identifier:@"scene_abcde" sceneBlock:^(UIViewController *host) {
            [host ggtest_pushPages:@[
                [GGTestPageAViewController new],
                [GGTestPageBViewController new],
                [GGTestPageCViewController new],
                [GGTestPageDViewController new],
                [GGTestPageEViewController new]
            ]];
        } sceneDesc:@"导航栈 A B C D E，用于A-E区间删除测试"];
        [weakSelf gg_showControllerInSameWay:sceneVC];
    }];

    [_table addSection:@"工具" footer:nil];
    [_table addAction:@"打开实时日志" block:^{
        [weakSelf ggtest_openLog];
    }];
    [_table addAction:@"清空日志" block:^{
        [GGTestLog clear];
        [GGTestLog logLine:@"首页清空日志"];
    }];
}

@end

