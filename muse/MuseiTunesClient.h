#import <Foundation/Foundation.h>
#import "MuseSong.h"

// Thin wrapper over the public iTunes Search API (no key, no login).
// Returns 30-second preview URLs. This is the ONLY part of the app that
// touches the network; everything else is offline. Callbacks run on main.
@interface MuseiTunesClient : NSObject
+ (instancetype)shared;
- (void)searchSongs:(NSString *)term
         completion:(void (^)(NSArray<MuseSong *> *songs, NSError *error))completion;
@end
