#import <Foundation/Foundation.h>

// Manages all video persistence. Everything is local / offline.
//
// Posting flow (as requested):
//   * A finished recording is saved to the app's Documents directory with the
//     naming scheme musical1.mov, musical2.mov, musical3.mov …
//   * A copy is also written to the device Camera Roll (iOS 7 AssetsLibrary).
//   * The UI reports "Posted!" but nothing leaves the device — the profile grid
//     simply reads the musicalN.mov files back.
//
// Feed:
//   * The feed reads mfeed1.mov, mfeed2.mov … which ship inside the app bundle,
//     so the feed is populated out of the box and works with no network.
@interface MuseVideoStore : NSObject

+ (instancetype)shared;

// Documents directory where musicalN.mov live.
- (NSString *)documentsDirectory;

// Next available "musicalN.mov" absolute path (N = current count + 1).
- (NSString *)nextPostPath;

// Save a finished recording. Moves/copies `tempURL` to the next musicalN.mov,
// also writes a copy to the Camera Roll. Returns the musicalN.mov path.
// Completion is called on the main queue. `savedToCameraRoll` reflects whether
// the AssetsLibrary write succeeded (it may fail if Photos access is denied).
- (void)savePostFromURL:(NSURL *)tempURL
             completion:(void (^)(NSString *localPath, BOOL savedToCameraRoll, NSError *error))completion;

// Profile posts: absolute paths to musical1.mov … musicalN.mov, in order.
- (NSArray<NSString *> *)postPaths;

// Feed items: absolute paths to bundled mfeed1.mov … mfeedN.mov, in order.
- (NSArray<NSString *> *)feedPaths;

// A poster frame (first frame) for a given video path, or nil.
- (UIImage *)thumbnailForVideoAtPath:(NSString *)path;

@end
