#import "MuseTabBarController.h"
#import "MuseTheme.h"
#import "MuseFeedViewController.h"
#import "MuseDiscoverViewController.h"
#import "MuseActivityViewController.h"
#import "MuseProfileViewController.h"
#import "MuseRecordViewController.h"

@interface MuseTabBarController () <UITabBarControllerDelegate>
@property (nonatomic, strong) UIButton *plusButton;
@end

@implementation MuseTabBarController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.delegate = self;

    self.tabBar.barTintColor = [MuseTheme chrome];
    self.tabBar.tintColor = [UIColor whiteColor];
    self.tabBar.translucent = NO;

    MuseFeedViewController *feed = [MuseFeedViewController new];
    feed.tabBarItem = [[UITabBarItem alloc] initWithTitle:nil
                                                    image:[self dot]
                                            selectedImage:nil];
    feed.tabBarItem.title = @"home";

    MuseDiscoverViewController *discover = [MuseDiscoverViewController new];
    discover.tabBarItem.title = @"discover";

    UIViewController *placeholder = [UIViewController new]; // center slot
    placeholder.tabBarItem.enabled = NO;

    MuseActivityViewController *activity = [MuseActivityViewController new];
    activity.tabBarItem.title = @"activity";

    MuseProfileViewController *profile = [MuseProfileViewController new];
    profile.tabBarItem.title = @"me";

    UINavigationController *discoverNav = [[UINavigationController alloc] initWithRootViewController:discover];
    UINavigationController *profileNav  = [[UINavigationController alloc] initWithRootViewController:profile];
    [self styleNav:discoverNav];
    [self styleNav:profileNav];

    self.viewControllers = @[ feed, discoverNav, placeholder, activity, profileNav ];

    [self addPlusButton];
}

- (void)styleNav:(UINavigationController *)nav {
    nav.navigationBar.barTintColor = [MuseTheme accent];
    nav.navigationBar.tintColor = [UIColor whiteColor];
    nav.navigationBar.translucent = NO;
}

- (UIImage *)dot {
    // minimal square glyph so items render without bundled icons
    CGSize s = CGSizeMake(26, 26);
    UIGraphicsBeginImageContextWithOptions(s, NO, 0);
    [[UIColor whiteColor] setFill];
    UIBezierPath *p = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(4, 4, 18, 18) cornerRadius:4];
    [p fill];
    UIImage *img = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return [img imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
}

- (void)addPlusButton {
    CGFloat d = 62.0;
    self.plusButton = [UIButton buttonWithType:UIButtonTypeCustom];
    self.plusButton.frame = CGRectMake(0, 0, d, d);
    self.plusButton.backgroundColor = [MuseTheme plus];
    self.plusButton.layer.cornerRadius = d / 2.0;
    self.plusButton.layer.shadowColor = [UIColor blackColor].CGColor;
    self.plusButton.layer.shadowOpacity = 0.25;
    self.plusButton.layer.shadowOffset = CGSizeMake(0, 2);
    self.plusButton.layer.shadowRadius = 4;
    [self.plusButton setTitle:@"+" forState:UIControlStateNormal];
    [self.plusButton setTitleColor:[MuseTheme chrome] forState:UIControlStateNormal];
    self.plusButton.titleLabel.font = [MuseTheme fontLight:40];
    [self.plusButton addTarget:self action:@selector(openRecorder) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.plusButton];
    [self positionPlusButton];
}

- (void)positionPlusButton {
    CGFloat d = self.plusButton.bounds.size.width;
    self.plusButton.center = CGPointMake(CGRectGetMidX(self.tabBar.frame),
                                         CGRectGetMinY(self.tabBar.frame) + self.tabBar.frame.size.height/2.0 - 6);
    (void)d;
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self positionPlusButton];
}

- (void)openRecorder {
    MuseRecordViewController *rec = [MuseRecordViewController new];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:rec];
    [self styleNav:nav];
    [self presentViewController:nav animated:YES completion:nil];
}

// Block selection of the disabled center placeholder.
- (BOOL)tabBarController:(UITabBarController *)tabBarController
shouldSelectViewController:(UIViewController *)viewController {
    return viewController != self.viewControllers[2];
}

@end
