#import "MuseProfileViewController.h"
#import "MuseVideoStore.h"
#import "MuseTheme.h"
#import <AVFoundation/AVFoundation.h>

@interface MuseProfileViewController () <UICollectionViewDataSource, UICollectionViewDelegateFlowLayout>
@property (nonatomic, strong) UICollectionView *collectionView;
@property (nonatomic, strong) NSArray<NSString *> *posts;
@property (nonatomic, strong) AVPlayer *player;
@property (nonatomic, strong) AVPlayerLayer *playerLayer;
@end

@implementation MuseProfileViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"curly kidd";
    self.view.backgroundColor = [UIColor whiteColor];
    self.navigationItem.rightBarButtonItem =
        [[UIBarButtonItem alloc] initWithTitle:@"⚙" style:UIBarButtonItemStylePlain target:nil action:NULL];

    UICollectionViewFlowLayout *layout = [[UICollectionViewFlowLayout alloc] init];
    layout.minimumInteritemSpacing = 2;
    layout.minimumLineSpacing = 2;

    self.collectionView = [[UICollectionView alloc] initWithFrame:self.view.bounds collectionViewLayout:layout];
    self.collectionView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.collectionView.backgroundColor = [UIColor whiteColor];
    self.collectionView.dataSource = self;
    self.collectionView.delegate = self;
    [self.collectionView registerClass:[UICollectionViewCell class] forCellWithReuseIdentifier:@"cell"];
    [self.collectionView registerClass:[UICollectionReusableView class]
            forSupplementaryViewOfKind:UICollectionElementKindSectionHeader
                   withReuseIdentifier:@"header"];
    [self.view addSubview:self.collectionView];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    self.posts = [[MuseVideoStore shared] postPaths];
    [self.collectionView reloadData];
}

#pragma mark - Header

- (CGSize)collectionView:(UICollectionView *)cv layout:(UICollectionViewLayout *)layout
referenceSizeForHeaderInSection:(NSInteger)section {
    return CGSizeMake(cv.bounds.size.width, 300);
}

- (UICollectionReusableView *)collectionView:(UICollectionView *)cv
           viewForSupplementaryElementOfKind:(NSString *)kind
                                 atIndexPath:(NSIndexPath *)indexPath {
    UICollectionReusableView *header = [cv dequeueReusableSupplementaryViewOfKind:kind
                                                             withReuseIdentifier:@"header"
                                                                    forIndexPath:indexPath];
    for (UIView *v in header.subviews) [v removeFromSuperview];
    CGFloat w = header.bounds.size.width;

    CAGradientLayer *g = [MuseTheme brandGradientForBounds:CGRectMake(0, 0, w, 300)];
    [header.layer insertSublayer:g atIndex:0];

    // Avatar (neutral placeholder — no real-person photo bundled).
    CGFloat av = 96;
    UIView *avatar = [[UIView alloc] initWithFrame:CGRectMake((w-av)/2.0, 24, av, av)];
    avatar.backgroundColor = [UIColor colorWithWhite:1 alpha:0.9];
    avatar.layer.cornerRadius = av/2.0;
    avatar.layer.borderColor = [UIColor whiteColor].CGColor;
    avatar.layer.borderWidth = 3;
    UILabel *initial = [[UILabel alloc] initWithFrame:avatar.bounds];
    initial.text = @"C"; initial.textAlignment = NSTextAlignmentCenter;
    initial.font = [MuseTheme fontBold:40];
    initial.textColor = [MuseTheme accent];
    [avatar addSubview:initial];
    [header addSubview:avatar];

    UILabel *handle = [[UILabel alloc] initWithFrame:CGRectMake(0, 128, w, 24)];
    handle.textAlignment = NSTextAlignmentCenter;
    handle.textColor = [UIColor whiteColor];
    handle.font = [MuseTheme fontSemibold:18];
    handle.text = @"@curlykidd";
    [header addSubview:handle];

    // Stats row.
    NSArray *vals = @[@"34", @"446", @"1147"];
    NSArray *keys = @[@"following", @"fans", @"likes"];
    CGFloat cw = w / 3.0;
    for (NSInteger i = 0; i < 3; i++) {
        UILabel *num = [[UILabel alloc] initWithFrame:CGRectMake(cw*i, 164, cw, 26)];
        num.textAlignment = NSTextAlignmentCenter;
        num.textColor = [UIColor whiteColor];
        num.font = [MuseTheme fontBold:22];
        num.text = vals[i];
        [header addSubview:num];
        UILabel *key = [[UILabel alloc] initWithFrame:CGRectMake(cw*i, 190, cw, 18)];
        key.textAlignment = NSTextAlignmentCenter;
        key.textColor = [UIColor colorWithWhite:1 alpha:0.9];
        key.font = [UIFont systemFontOfSize:13];
        key.text = keys[i];
        [header addSubview:key];
    }

    UIButton *edit = [UIButton buttonWithType:UIButtonTypeCustom];
    edit.frame = CGRectMake((w-180)/2.0, 224, 180, 40);
    edit.layer.borderColor = [UIColor whiteColor].CGColor;
    edit.layer.borderWidth = 1.5;
    edit.layer.cornerRadius = 20;
    [edit setTitle:@"edit profile" forState:UIControlStateNormal];
    [edit setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [header addSubview:edit];

    UILabel *summary = [[UILabel alloc] initWithFrame:CGRectMake(0, 272, w, 20)];
    summary.textAlignment = NSTextAlignmentCenter;
    summary.textColor = [UIColor colorWithWhite:1 alpha:0.95];
    summary.font = [UIFont systemFontOfSize:14];
    summary.text = [NSString stringWithFormat:@"%lu muses", (unsigned long)self.posts.count];
    [header addSubview:summary];

    return header;
}

#pragma mark - Grid

- (NSInteger)collectionView:(UICollectionView *)cv numberOfItemsInSection:(NSInteger)section {
    return self.posts.count;
}

- (CGSize)collectionView:(UICollectionView *)cv layout:(UICollectionViewLayout *)layout
  sizeForItemAtIndexPath:(NSIndexPath *)indexPath {
    CGFloat w = (cv.bounds.size.width - 2*2) / 3.0; // 3 columns, 2pt gaps
    return CGSizeMake(floorf(w), floorf(w) * 1.3);
}

- (UICollectionViewCell *)collectionView:(UICollectionView *)cv cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    UICollectionViewCell *cell = [cv dequeueReusableCellWithReuseIdentifier:@"cell" forIndexPath:indexPath];
    for (UIView *v in cell.contentView.subviews) [v removeFromSuperview];
    cell.backgroundColor = [UIColor colorWithWhite:0.92 alpha:1];

    NSString *path = self.posts[indexPath.item];
    UIImageView *thumb = [[UIImageView alloc] initWithFrame:cell.contentView.bounds];
    thumb.contentMode = UIViewContentModeScaleAspectFill;
    thumb.clipsToBounds = YES;
    thumb.image = [[MuseVideoStore shared] thumbnailForVideoAtPath:path];
    [cell.contentView addSubview:thumb];
    return cell;
}

- (void)collectionView:(UICollectionView *)cv didSelectItemAtIndexPath:(NSIndexPath *)indexPath {
    NSString *path = self.posts[indexPath.item];
    [self playFullScreen:path];
}

- (void)playFullScreen:(NSString *)path {
    UIViewController *vc = [UIViewController new];
    vc.view.backgroundColor = [UIColor blackColor];
    self.player = [AVPlayer playerWithURL:[NSURL fileURLWithPath:path]];
    self.playerLayer = [AVPlayerLayer playerLayerWithPlayer:self.player];
    self.playerLayer.frame = vc.view.bounds;
    self.playerLayer.videoGravity = AVLayerVideoGravityResizeAspect;
    [vc.view.layer addSublayer:self.playerLayer];
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(dismissPlayer)];
    [vc.view addGestureRecognizer:tap];
    [self presentViewController:vc animated:YES completion:^{ [self.player play]; }];
}

- (void)dismissPlayer {
    [self.player pause];
    [self dismissViewControllerAnimated:YES completion:nil];
}

@end
