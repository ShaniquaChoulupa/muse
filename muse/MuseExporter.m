#import "MuseExporter.h"
#import "MuseFilterEngine.h"
#import <AVFoundation/AVFoundation.h>
#import <CoreImage/CoreImage.h>

@implementation MuseExporter

+ (void)exportRecording:(NSURL *)videoURL
              audioURL:(NSURL *)audioURL
                filter:(MuseFilter *)filter
                 toURL:(NSURL *)outURL
            completion:(void (^)(BOOL, NSError *))completion {

    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSError *error = nil;
        BOOL ok = [self runExport:videoURL audioURL:audioURL filter:filter toURL:outURL error:&error];
        if (!ok) {
            // Fallback: just copy the raw recording so the post still lands.
            [[NSFileManager defaultManager] removeItemAtURL:outURL error:NULL];
            NSError *copyErr = nil;
            ok = [[NSFileManager defaultManager] copyItemAtURL:videoURL toURL:outURL error:&copyErr];
            if (!ok) error = copyErr;
            else error = nil;
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) completion(ok, error);
        });
    });
}

+ (BOOL)runExport:(NSURL *)videoURL
         audioURL:(NSURL *)audioURL
           filter:(MuseFilter *)filter
            toURL:(NSURL *)outURL
            error:(NSError **)outError {

    AVAsset *videoAsset = [AVAsset assetWithURL:videoURL];
    AVAssetTrack *vTrack = [[videoAsset tracksWithMediaType:AVMediaTypeVideo] firstObject];
    if (!vTrack) return NO;

    [[NSFileManager defaultManager] removeItemAtURL:outURL error:NULL];

    // ---- Reader (video) ----
    AVAssetReader *reader = [AVAssetReader assetReaderWithAsset:videoAsset error:outError];
    if (!reader) return NO;
    NSDictionary *vSettings = @{ (id)kCVPixelBufferPixelFormatTypeKey : @(kCVPixelFormatType_32BGRA) };
    AVAssetReaderTrackOutput *vOut = [AVAssetReaderTrackOutput assetReaderTrackOutputWithTrack:vTrack
                                                                              outputSettings:vSettings];
    vOut.alwaysCopiesSampleData = NO;
    if ([reader canAddOutput:vOut]) [reader addOutput:vOut]; else return NO;

    // ---- Writer (video) ----
    AVAssetWriter *writer = [AVAssetWriter assetWriterWithURL:outURL fileType:AVFileTypeQuickTimeMovie error:outError];
    if (!writer) return NO;

    CGSize natural = vTrack.naturalSize;
    NSDictionary *wSettings = @{
        AVVideoCodecKey  : AVVideoCodecH264,
        AVVideoWidthKey  : @(natural.width),
        AVVideoHeightKey : @(natural.height)
    };
    AVAssetWriterInput *vIn = [AVAssetWriterInput assetWriterInputWithMediaType:AVMediaTypeVideo outputSettings:wSettings];
    vIn.expectsMediaDataInRealTime = NO;
    vIn.transform = vTrack.preferredTransform;
    AVAssetWriterInputPixelBufferAdaptor *adaptor =
        [AVAssetWriterInputPixelBufferAdaptor assetWriterInputPixelBufferAdaptorWithAssetWriterInput:vIn
                                                                       sourcePixelBufferAttributes:vSettings];
    if ([writer canAddInput:vIn]) [writer addInput:vIn]; else return NO;

    // ---- Audio input (optional) ----
    AVAssetReader *audioReader = nil;
    AVAssetReaderTrackOutput *aOut = nil;
    AVAssetWriterInput *aIn = nil;
    AVAsset *audioAsset = audioURL ? [AVAsset assetWithURL:audioURL] : videoAsset;
    AVAssetTrack *aTrack = [[audioAsset tracksWithMediaType:AVMediaTypeAudio] firstObject];
    if (aTrack) {
        audioReader = [AVAssetReader assetReaderWithAsset:audioAsset error:NULL];
        NSDictionary *aReadSettings = @{
            AVFormatIDKey           : @(kAudioFormatLinearPCM),
            AVSampleRateKey         : @(44100),
            AVNumberOfChannelsKey   : @(2),
            AVLinearPCMBitDepthKey  : @(16),
            AVLinearPCMIsFloatKey   : @(NO),
            AVLinearPCMIsBigEndianKey : @(NO)
        };
        aOut = [AVAssetReaderTrackOutput assetReaderTrackOutputWithTrack:aTrack outputSettings:aReadSettings];
        if ([audioReader canAddOutput:aOut]) [audioReader addOutput:aOut];

        NSDictionary *aWriteSettings = @{
            AVFormatIDKey         : @(kAudioFormatMPEG4AAC),
            AVSampleRateKey       : @(44100),
            AVNumberOfChannelsKey : @(2),
            AVEncoderBitRateKey   : @(128000)
        };
        aIn = [AVAssetWriterInput assetWriterInputWithMediaType:AVMediaTypeAudio outputSettings:aWriteSettings];
        aIn.expectsMediaDataInRealTime = NO;
        if ([writer canAddInput:aIn]) [writer addInput:aIn];
    }

    if (![reader startReading]) return NO;
    if (audioReader && ![audioReader startReading]) { audioReader = nil; aIn = nil; }
    if (![writer startWriting]) return NO;
    [writer startSessionAtTime:kCMTimeZero];

    MuseFilterEngine *engine = [MuseFilterEngine shared];
    CIContext *ciContext = [CIContext contextWithOptions:nil];

    // ---- Video pass ----
    dispatch_semaphore_t videoDone = dispatch_semaphore_create(0);
    dispatch_queue_t vQueue = dispatch_queue_create("muse.export.video", NULL);
    [vIn requestMediaDataWhenReadyOnQueue:vQueue usingBlock:^{
        while (vIn.isReadyForMoreMediaData) {
            CMSampleBufferRef sample = [vOut copyNextSampleBuffer];
            if (!sample) { [vIn markAsFinished]; dispatch_semaphore_signal(videoDone); break; }

            CMTime pts = CMSampleBufferGetPresentationTimeStamp(sample);
            CVPixelBufferRef srcPix = CMSampleBufferGetImageBuffer(sample);

            CVPixelBufferRef dstPix = NULL;
            CVPixelBufferPoolRef pool = adaptor.pixelBufferPool;
            if (pool) CVPixelBufferPoolCreatePixelBuffer(NULL, pool, &dstPix);

            if (dstPix && srcPix) {
                CIImage *img = [CIImage imageWithCVPixelBuffer:srcPix];
                if (filter) img = [engine apply:filter to:img];
                [ciContext render:img toCVPixelBuffer:dstPix];
                [adaptor appendPixelBuffer:dstPix withPresentationTime:pts];
                CVPixelBufferRelease(dstPix);
            }
            CMSampleBufferInvalidate(sample);
            CFRelease(sample);
        }
    }];
    dispatch_semaphore_wait(videoDone, DISPATCH_TIME_FOREVER);

    // ---- Audio pass ----
    if (aIn && aOut) {
        dispatch_semaphore_t audioDone = dispatch_semaphore_create(0);
        dispatch_queue_t aQueue = dispatch_queue_create("muse.export.audio", NULL);
        [aIn requestMediaDataWhenReadyOnQueue:aQueue usingBlock:^{
            while (aIn.isReadyForMoreMediaData) {
                CMSampleBufferRef sample = [aOut copyNextSampleBuffer];
                if (!sample) { [aIn markAsFinished]; dispatch_semaphore_signal(audioDone); break; }
                [aIn appendSampleBuffer:sample];
                CFRelease(sample);
            }
        }];
        dispatch_semaphore_wait(audioDone, DISPATCH_TIME_FOREVER);
    }

    dispatch_semaphore_t writeDone = dispatch_semaphore_create(0);
    [writer finishWritingWithCompletionHandler:^{ dispatch_semaphore_signal(writeDone); }];
    dispatch_semaphore_wait(writeDone, DISPATCH_TIME_FOREVER);

    if (writer.status != AVAssetWriterStatusCompleted) {
        if (outError) *outError = writer.error;
        return NO;
    }
    return YES;
}

@end
