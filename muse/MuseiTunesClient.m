#import "MuseiTunesClient.h"

@implementation MuseiTunesClient

+ (instancetype)shared {
    static MuseiTunesClient *s;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ s = [MuseiTunesClient new]; });
    return s;
}

- (void)searchSongs:(NSString *)term
         completion:(void (^)(NSArray<MuseSong *> *, NSError *))completion {
    NSString *q = [term stringByAddingPercentEscapesUsingEncoding:NSUTF8StringEncoding];
    if (q.length == 0) q = @"pop";
    NSString *urlString = [NSString stringWithFormat:
        @"https://itunes.apple.com/search?media=music&entity=song&limit=50&term=%@", q];
    NSURL *url = [NSURL URLWithString:urlString];

    NSURLRequest *req = [NSURLRequest requestWithURL:url
                                        cachePolicy:NSURLRequestReturnCacheDataElseLoad
                                    timeoutInterval:15.0];

    // NSURLConnection is the iOS 7-era async API.
    [NSURLConnection sendAsynchronousRequest:req
                                       queue:[NSOperationQueue mainQueue]
                           completionHandler:^(NSURLResponse *resp, NSData *data, NSError *err) {
        if (err || !data) {
            if (completion) completion(nil, err);
            return;
        }
        NSError *jsonErr = nil;
        NSDictionary *root = [NSJSONSerialization JSONObjectWithData:data options:0 error:&jsonErr];
        if (![root isKindOfClass:[NSDictionary class]]) {
            if (completion) completion(nil, jsonErr);
            return;
        }
        NSMutableArray *songs = [NSMutableArray array];
        for (NSDictionary *item in root[@"results"]) {
            if (![item isKindOfClass:[NSDictionary class]]) continue;
            NSString *preview = item[@"previewUrl"];
            if (preview.length == 0) continue;
            MuseSong *s = [MuseSong songWithTitle:(item[@"trackName"] ?: @"Untitled")
                                           artist:(item[@"artistName"] ?: @"")];
            s.previewURL = preview;
            s.artworkURL = item[@"artworkUrl100"];
            s.category = @"online library";
            [songs addObject:s];
        }
        if (completion) completion(songs, nil);
    }];
}

@end
