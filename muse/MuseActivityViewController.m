#import "MuseActivityViewController.h"
#import "MuseTheme.h"

@interface MuseActivityViewController () <UITableViewDataSource>
@property (nonatomic, strong) NSArray *rows;
@end

@implementation MuseActivityViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"activity";
    self.view.backgroundColor = [UIColor whiteColor];
    self.rows = @[ @"curly_kidd started following you",
                   @"jade loved your muse",
                   @"theo commented: \U0001F525\U0001F525",
                   @"your muse reached 100 hearts",
                   @"welcome to muse!" ];

    UITableView *tv = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStylePlain];
    tv.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    tv.dataSource = self;
    [self.view addSubview:tv];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.rows.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *cid = @"act";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:cid];
    if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:cid];
    cell.textLabel.text = self.rows[indexPath.row];
    cell.textLabel.font = [UIFont systemFontOfSize:15];
    cell.imageView.image = [self heart];
    return cell;
}

- (UIImage *)heart {
    CGSize s = CGSizeMake(28, 28);
    UIGraphicsBeginImageContextWithOptions(s, NO, 0);
    [[MuseTheme accent] setFill];
    UIBezierPath *p = [UIBezierPath bezierPathWithOvalInRect:CGRectMake(3, 3, 22, 22)];
    [p fill];
    UIImage *img = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return img;
}

@end
