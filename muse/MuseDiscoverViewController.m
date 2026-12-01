#import "MuseDiscoverViewController.h"
#import "MuseSongLibraryViewController.h"
#import "MuseTheme.h"

@interface MuseDiscoverViewController () <UISearchBarDelegate>
@end

@implementation MuseDiscoverViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"discover";
    self.view.backgroundColor = [UIColor colorWithWhite:0.96 alpha:1.0];

    UISearchBar *search = [[UISearchBar alloc] init];
    search.placeholder = @"search songs";
    search.delegate = self;
    [search sizeToFit];
    self.navigationItem.titleView = search;

    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:scroll];

    NSArray *tiles = @[@"popular now", @"leaderboard", @"song chart", @"live moments"];
    NSArray *glyphs = @[@"\U0001F525", @"\U0001F3C6", @"\U0001F4BF", @"∞"];
    CGFloat pad = 16, gap = 12;
    CGFloat w = (self.view.bounds.size.width - pad*2 - gap) / 2.0;
    CGFloat h = 110;
    for (NSInteger i = 0; i < tiles.count; i++) {
        CGFloat x = pad + (i % 2) * (w + gap);
        CGFloat y = 16 + (i / 2) * (h + gap);
        UIButton *tile = [UIButton buttonWithType:UIButtonTypeCustom];
        tile.frame = CGRectMake(x, y, w, h);
        tile.backgroundColor = [UIColor whiteColor];
        tile.layer.cornerRadius = 10;
        tile.tag = i;
        [tile setTitle:[NSString stringWithFormat:@"%@\n%@", glyphs[i], tiles[i]]
              forState:UIControlStateNormal];
        [tile setTitleColor:[MuseTheme ink] forState:UIControlStateNormal];
        tile.titleLabel.numberOfLines = 2;
        tile.titleLabel.textAlignment = NSTextAlignmentCenter;
        tile.titleLabel.font = [MuseTheme fontSemibold:17];
        [tile addTarget:self action:@selector(openLibrary) forControlEvents:UIControlEventTouchUpInside];
        [scroll addSubview:tile];
    }

    // Trending tags strip (decorative).
    NSArray *tags = @[@"#muse", @"#lipsync", @"#duet", @"#throwback"];
    NSArray *tagColors = @[[MuseTheme plus], [MuseTheme accent], [UIColor colorWithRed:0.2 green:0.6 blue:1 alpha:1], [UIColor colorWithWhite:0.2 alpha:1]];
    CGFloat ty = 16 + 2*(h+gap) + 12;
    UILabel *tl = [[UILabel alloc] initWithFrame:CGRectMake(pad, ty, 200, 20)];
    tl.text = @"trending tags";
    tl.textColor = [MuseTheme subtle];
    tl.font = [UIFont systemFontOfSize:13];
    [scroll addSubview:tl];
    ty += 26;
    for (NSInteger i = 0; i < tags.count; i++) {
        UILabel *tag = [[UILabel alloc] initWithFrame:CGRectMake(0, ty + i*48, self.view.bounds.size.width, 44)];
        tag.backgroundColor = tagColors[i];
        tag.textColor = [UIColor whiteColor];
        tag.font = [MuseTheme fontBold:20];
        tag.text = [@"   " stringByAppendingString:tags[i]];
        [scroll addSubview:tag];
    }
    scroll.contentSize = CGSizeMake(self.view.bounds.size.width, ty + tags.count*48 + 24);
}

- (void)openLibrary {
    MuseSongLibraryViewController *lib = [MuseSongLibraryViewController new];
    [self.navigationController pushViewController:lib animated:YES];
}

- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar {
    [searchBar resignFirstResponder];
    MuseSongLibraryViewController *lib = [MuseSongLibraryViewController new];
    lib.initialQuery = searchBar.text;
    [self.navigationController pushViewController:lib animated:YES];
}

@end
