#import <UIKit/UIKit.h>
#import <CoreImage/CoreImage.h>

// Original photo/video filters built as CIColorCube data at runtime.
// No third-party LUT files are bundled — each cube is generated from simple
// tone/color math so the look is ours and fully offline.
@interface MuseFilter : NSObject
@property (nonatomic, copy) NSString *name;
// Returns a CIFilter (CIColorCube) ready to apply, or nil for "Normal".
- (CIFilter *)makeCIFilter;
@end

@interface MuseFilterEngine : NSObject
+ (instancetype)shared;
- (NSArray<MuseFilter *> *)filters;              // ordered, first is "Normal"
- (CIImage *)apply:(MuseFilter *)filter to:(CIImage *)input; // nil filter -> input
// Convenience for still thumbnails in the filter picker.
- (UIImage *)previewForFilter:(MuseFilter *)filter fromImage:(UIImage *)image;
@end
