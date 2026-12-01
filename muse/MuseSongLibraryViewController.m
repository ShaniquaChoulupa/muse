#import "MuseSongLibraryViewController.h"
#import "MuseiTunesClient.h"
#import "MuseRecordViewController.h"
#import "MuseTheme.h"

@interface MuseSongLibraryViewController () <UITableViewDataSource, UITableViewDelegate, UISearchBarDelegate>
@property (nonatomic, strong) UISegmentedControl *segment;
@property (nonatomic, strong) UISearchBar *searchBar;
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) NSArray<MuseSong *> *onlineResults;
@property (nonatomic, strong) NSArray<MuseSong *> *bundledSongs;
@end

@implementation MuseSongLibraryViewController

- (NSArray<MuseSong *> *)bundledSongs {
    if (_bundledSongs) return _bundledSongs;
    // Offline demo tracks. The build bundles demo1.m4a … demoN.m4a;
    // titles here are generic so no third-party catalog is implied.
    NSMutableArray *songs = [NSMutableArray array];
    NSArray *titles = @[@"Sunrise Loop", @"Night Drive", @"Paper Hearts",
                        @"Glow", @"Downtown", @"Weightless"];
    for (NSInteger i = 0; i < titles.count; i++) {
        NSString *file = [NSString stringWithFormat:@"demo%ld", (long)(i+1)];
        if (![[NSBundle mainBundle] pathForResource:file ofType:@"m4a"]) continue;
        MuseSong *s = [MuseSong songWithTitle:titles[i] artist:@"muse demos"];
        s.bundledFile = [file stringByAppendingString:@".m4a"];
        s.category = @"my songs";
        [songs addObject:s];
    }
    // Guarantee at least something selectable even if no audio shipped.
    if (songs.count == 0) {
        MuseSong *s = [MuseSong songWithTitle:@"Silent take" artist:@"no audio"];
        s.category = @"my songs";
        [songs addObject:s];
    }
    _bundledSongs = songs;
    return _bundledSongs;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"library";
    self.view.backgroundColor = [UIColor whiteColor];

    self.segment = [[UISegmentedControl alloc] initWithItems:@[@"online library", @"my songs"]];
    self.segment.selectedSegmentIndex = 0;
    [self.segment addTarget:self action:@selector(segmentChanged) forControlEvents:UIControlEventValueChanged];
    self.navigationItem.titleView = self.segment;

    self.searchBar = [[UISearchBar alloc] initWithFrame:CGRectMake(0, 0, self.view.bounds.size.width, 44)];
    self.searchBar.placeholder = @"Search for a song…";
    self.searchBar.delegate = self;

    self.tableView = [[UITableView alloc] initWithFrame:CGRectMake(0, 44, self.view.bounds.size.width, self.view.bounds.size.height - 44)
                                                  style:UITableViewStylePlain];
    self.tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.tableView.tableHeaderView = self.searchBar;
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    self.tableView.frame = self.view.bounds;
    [self.view addSubview:self.tableView];

    self.spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleGray];
    self.spinner.center = self.view.center;
    self.spinner.hidesWhenStopped = YES;
    [self.view addSubview:self.spinner];

    self.statusLabel = [[UILabel alloc] initWithFrame:CGRectMake(20, 120, self.view.bounds.size.width - 40, 40)];
    self.statusLabel.textAlignment = NSTextAlignmentCenter;
    self.statusLabel.textColor = [MuseTheme subtle];
    self.statusLabel.hidden = YES;
    [self.view addSubview:self.statusLabel];

    if (self.initialQuery.length) {
        self.searchBar.text = self.initialQuery;
        [self runSearch:self.initialQuery];
    } else {
        [self runSearch:@"pop"];
    }
}

- (void)segmentChanged {
    self.statusLabel.hidden = YES;
    [self.tableView reloadData];
}

- (void)runSearch:(NSString *)term {
    self.segment.selectedSegmentIndex = 0;
    self.statusLabel.hidden = YES;
    [self.spinner startAnimating];
    __weak typeof(self) weak = self;
    [[MuseiTunesClient shared] searchSongs:term completion:^(NSArray<MuseSong *> *songs, NSError *error) {
        [weak.spinner stopAnimating];
        if (error || songs.count == 0) {
            // Offline / failed: fall back to bundled tracks, tell the user.
            weak.onlineResults = @[];
            weak.statusLabel.text = @"Offline — showing your songs";
            weak.statusLabel.hidden = NO;
            weak.segment.selectedSegmentIndex = 1;
        } else {
            weak.onlineResults = songs;
            weak.statusLabel.hidden = YES;
        }
        [weak.tableView reloadData];
    }];
}

- (NSArray<MuseSong *> *)currentSongs {
    return self.segment.selectedSegmentIndex == 0 ? (self.onlineResults ?: @[]) : self.bundledSongs;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return [self currentSongs].count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *cid = @"song";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:cid];
    if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:cid];
    MuseSong *s = [self currentSongs][indexPath.row];
    cell.textLabel.text = s.title;
    cell.detailTextLabel.text = s.artist;
    cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    MuseSong *s = [self currentSongs][indexPath.row];
    if (self.onPick) {
        self.onPick(s);
        if (self.navigationController.viewControllers.firstObject == self) {
            [self dismissViewControllerAnimated:YES completion:nil];
        } else {
            [self.navigationController popViewControllerAnimated:YES];
        }
    } else {
        MuseRecordViewController *rec = [MuseRecordViewController new];
        rec.song = s;
        [self.navigationController pushViewController:rec animated:YES];
    }
}

- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar {
    [searchBar resignFirstResponder];
    [self runSearch:searchBar.text];
}

@end
