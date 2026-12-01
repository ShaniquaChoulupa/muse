#import "MuseFeedViewController.h"
#import "MuseVideoStore.h"
#import "MuseTheme.h"
#import <AVFoundation/AVFoundation.h>

@interface MuseFeedViewController () <UIScrollViewDelegate>
@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) NSArray<NSString *> *paths;
@property (nonatomic, strong) AVPlayer *player;
@property (nonatomic, strong) AVPlayerLayer *playerLayer;
@property (nonatomic, assign) NSInteger currentIndex;
@end

@implementation MuseFeedViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [MuseTheme chrome];
    self.currentIndex = -1;

    self.scrollView = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    self.scrollView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.scrollView.pagingEnabled = YES;
    self.scrollView.showsVerticalScrollIndicator = NO;
    self.scrollView.delegate = self;
    [self.view addSubview:self.scrollView];

    self.player = [AVPlayer new];
    self.player.actionAtItemEnd = AVPlayerActionAtItemEndNone;
    self.playerLayer = [AVPlayerLayer playerLayerWithPlayer:self.player];
    self.playerLayer.videoGravity = AVLayerVideoGravityResizeAspectFill;

    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(loopVideo:)
                                                 name:AVPlayerItemDidPlayToEndTimeNotification
                                               object:nil];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self reload];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [self.player pause];
}

- (void)reload {
    NSMutableArray *all = [NSMutableArray array];
    [all addObjectsFromArray:[[MuseVideoStore shared] feedPaths]];
    // Surface the user's own posts in the feed too, newest first.
    NSArray *mine = [[MuseVideoStore shared] postPaths];
    for (NSString *p in [[mine reverseObjectEnumerator] allObjects]) [all addObject:p];
    self.paths = all;

    [self layoutPages];

    if (self.paths.count > 0 && self.currentIndex < 0) {
        self.currentIndex = -1;
        [self playPageAtIndex:0];
    } else if (self.paths.count == 0) {
        [self showEmptyState];
    }
}

- (void)layoutPages {
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    self.scrollView.contentSize = CGSizeMake(w, h * self.paths.count);

    // Lightweight overlays per page (song label, heart/comment counts).
    for (UIView *v in self.scrollView.subviews) [v removeFromSuperview];
    for (NSInteger i = 0; i < self.paths.count; i++) {
        UIView *page = [[UIView alloc] initWithFrame:CGRectMake(0, h*i, w, h)];
        page.tag = 5000 + i;
        [self decoratePage:page index:i];
        [self.scrollView addSubview:page];
    }
}

- (void)decoratePage:(UIView *)page index:(NSInteger)i {
    CGFloat w = page.bounds.size.width;
    CGFloat h = page.bounds.size.height;

    UILabel *song = [[UILabel alloc] initWithFrame:CGRectMake(16, h - 120, w - 110, 44)];
    song.numberOfLines = 2;
    song.textColor = [UIColor whiteColor];
    song.font = [MuseTheme fontSemibold:16];
    BOOL mine = [[page.superview class] isKindOfClass:[UIScrollView class]]; (void)mine;
    song.text = [NSString stringWithFormat:@"♪  Demo track %ld", (long)(i + 1)];
    song.layer.shadowColor = [UIColor blackColor].CGColor;
    song.layer.shadowOpacity = 0.6;
    song.layer.shadowRadius = 3;
    song.layer.shadowOffset = CGSizeZero;
    [page addSubview:song];

    // Right-hand action rail (hearts / comments) — decorative, offline.
    NSArray *glyphs = @[@"♥", @"○", @"…"];
    NSArray *counts = @[@"76", @"2", @""];
    for (NSInteger k = 0; k < glyphs.count; k++) {
        UILabel *g = [[UILabel alloc] initWithFrame:CGRectMake(w - 64, h - 240 + k*64, 48, 48)];
        g.textAlignment = NSTextAlignmentCenter;
        g.textColor = [UIColor whiteColor];
        g.font = [UIFont systemFontOfSize:26];
        g.text = glyphs[k];
        [page addSubview:g];
        UILabel *c = [[UILabel alloc] initWithFrame:CGRectMake(w - 64, h - 240 + k*64 + 34, 48, 16)];
        c.textAlignment = NSTextAlignmentCenter;
        c.textColor = [UIColor whiteColor];
        c.font = [UIFont systemFontOfSize:12];
        c.text = counts[k];
        [page addSubview:c];
    }
}

- (void)showEmptyState {
    UILabel *l = [[UILabel alloc] initWithFrame:self.view.bounds];
    l.textAlignment = NSTextAlignmentCenter;
    l.textColor = [UIColor whiteColor];
    l.numberOfLines = 0;
    l.text = @"No videos yet.\nTap + to make one.";
    [self.view addSubview:l];
}

- (void)playPageAtIndex:(NSInteger)index {
    if (index < 0 || index >= self.paths.count) return;
    if (index == self.currentIndex) return;
    self.currentIndex = index;

    NSString *path = self.paths[index];
    AVPlayerItem *item = [AVPlayerItem playerItemWithURL:[NSURL fileURLWithPath:path]];
    [self.player replaceCurrentItemWithPlayerItem:item];

    CGFloat h = self.view.bounds.size.height;
    self.playerLayer.frame = CGRectMake(0, h*index, self.view.bounds.size.width, h);
    if (self.playerLayer.superlayer != self.scrollView.layer) {
        [self.scrollView.layer insertSublayer:self.playerLayer atIndex:0];
    } else {
        self.playerLayer.frame = CGRectMake(0, h*index, self.view.bounds.size.width, h);
    }
    [self.player play];
}

- (void)loopVideo:(NSNotification *)note {
    AVPlayerItem *item = note.object;
    if (item == self.player.currentItem) {
        [item seekToTime:kCMTimeZero];
        [self.player play];
    }
}

- (void)scrollViewDidEndDecelerating:(UIScrollView *)scrollView {
    NSInteger page = (NSInteger)round(scrollView.contentOffset.y / self.view.bounds.size.height);
    [self playPageAtIndex:page];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

@end
