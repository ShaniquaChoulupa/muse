#import "MuseSong.h"

@implementation MuseSong

+ (instancetype)songWithTitle:(NSString *)title artist:(NSString *)artist {
    MuseSong *s = [MuseSong new];
    s.title = title;
    s.artist = artist;
    return s;
}

- (BOOL)isOffline {
    return self.bundledFile.length > 0 && self.previewURL.length == 0;
}

@end
