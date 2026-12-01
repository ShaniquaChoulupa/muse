#import <Foundation/Foundation.h>

// A song the user can lip-sync to. Either a bundled offline clip or an
// iTunes Search preview (30s). previewURL is nil for bundled songs.
@interface MuseSong : NSObject
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *artist;
@property (nonatomic, copy) NSString *artworkURL;   // remote, optional
@property (nonatomic, copy) NSString *previewURL;   // remote iTunes preview, optional
@property (nonatomic, copy) NSString *bundledFile;  // name in bundle, e.g. "demo1.m4a", optional
@property (nonatomic, copy) NSString *category;     // "lip-sync classic", etc.

+ (instancetype)songWithTitle:(NSString *)title artist:(NSString *)artist;
- (BOOL)isOffline;
@end
