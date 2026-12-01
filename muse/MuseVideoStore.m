#import "MuseVideoStore.h"
#import <UIKit/UIKit.h>
#import <AVFoundation/AVFoundation.h>
#import <AssetsLibrary/AssetsLibrary.h>

@implementation MuseVideoStore

+ (instancetype)shared {
    static MuseVideoStore *s;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ s = [MuseVideoStore new]; });
    return s;
}

- (NSString *)documentsDirectory {
    return [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
}

- (NSInteger)currentPostCount {
    NSInteger n = 0;
    while (1) {
        NSString *p = [[self documentsDirectory] stringByAppendingPathComponent:
                       [NSString stringWithFormat:@"musical%ld.mov", (long)(n + 1)]];
        if ([[NSFileManager defaultManager] fileExistsAtPath:p]) { n++; } else { break; }
    }
    return n;
}

- (NSString *)nextPostPath {
    NSInteger next = [self currentPostCount] + 1;
    return [[self documentsDirectory] stringByAppendingPathComponent:
            [NSString stringWithFormat:@"musical%ld.mov", (long)next]];
}

- (void)savePostFromURL:(NSURL *)tempURL
             completion:(void (^)(NSString *, BOOL, NSError *))completion {
    NSString *dest = [self nextPostPath];
    NSError *copyErr = nil;
    [[NSFileManager defaultManager] removeItemAtPath:dest error:NULL];
    BOOL ok = [[NSFileManager defaultManager] copyItemAtURL:tempURL
                                                      toURL:[NSURL fileURLWithPath:dest]
                                                      error:&copyErr];
    if (!ok) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) completion(nil, NO, copyErr);
        });
        return;
    }

    // Also drop a copy into the Camera Roll (best effort).
    ALAssetsLibrary *lib = [[ALAssetsLibrary alloc] init];
    NSURL *fileURL = [NSURL fileURLWithPath:dest];
    if ([lib videoAtPathIsCompatibleWithSavedPhotosAlbum:fileURL]) {
        [lib writeVideoAtPathToSavedPhotosAlbum:fileURL
                               completionBlock:^(NSURL *assetURL, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (completion) completion(dest, (error == nil), nil);
            });
        }];
    } else {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) completion(dest, NO, nil);
        });
    }
}

- (NSArray<NSString *> *)postPaths {
    NSMutableArray *out = [NSMutableArray array];
    NSInteger count = [self currentPostCount];
    for (NSInteger i = 1; i <= count; i++) {
        [out addObject:[[self documentsDirectory] stringByAppendingPathComponent:
                        [NSString stringWithFormat:@"musical%ld.mov", (long)i]]];
    }
    return out;
}

- (NSArray<NSString *> *)feedPaths {
    NSMutableArray *out = [NSMutableArray array];
    NSInteger i = 1;
    while (1) {
        NSString *name = [NSString stringWithFormat:@"mfeed%ld", (long)i];
        NSString *p = [[NSBundle mainBundle] pathForResource:name ofType:@"mov"];
        if (p) { [out addObject:p]; i++; } else { break; }
    }
    return out;
}

- (UIImage *)thumbnailForVideoAtPath:(NSString *)path {
    if (!path) return nil;
    AVAsset *asset = [AVAsset assetWithURL:[NSURL fileURLWithPath:path]];
    AVAssetImageGenerator *gen = [AVAssetImageGenerator assetImageGeneratorWithAsset:asset];
    gen.appliesPreferredTrackTransform = YES;
    gen.maximumSize = CGSizeMake(640, 640);
    NSError *err = nil;
    CMTime t = CMTimeMakeWithSeconds(0.2, 600);
    CGImageRef cg = [gen copyCGImageAtTime:t actualTime:NULL error:&err];
    if (!cg) return nil;
    UIImage *img = [UIImage imageWithCGImage:cg];
    CGImageRelease(cg);
    return img;
}

@end
