#import <Foundation/Foundation.h>
#import "MuseFilterEngine.h"

@class MuseFilter;

// Post-processes a raw recording into the final musicalN.mov:
//   * applies the chosen color filter to every video frame (CoreImage), and
//   * replaces the audio with the chosen song when a local audio file is given
//     (falls back to the recorded audio otherwise).
// Everything runs locally with AVAssetReader/Writer — no network, iOS 7-safe.
// On any failure it falls back to copying the raw recording unchanged so the
// post always succeeds.
@interface MuseExporter : NSObject
+ (void)exportRecording:(NSURL *)videoURL
              audioURL:(NSURL *)audioURL      // optional local song audio
                filter:(MuseFilter *)filter   // optional
                 toURL:(NSURL *)outURL
            completion:(void (^)(BOOL ok, NSError *error))completion;
@end
