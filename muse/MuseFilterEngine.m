#import "MuseFilterEngine.h"

typedef struct { CGFloat r, g, b; } MuseRGB;
// A tone function maps a normalized channel triple -> adjusted triple.
typedef MuseRGB (^MuseToneBlock)(CGFloat r, CGFloat g, CGFloat b);

static inline CGFloat clamp01(CGFloat v) { return v < 0 ? 0 : (v > 1 ? 1 : v); }

@interface MuseFilter ()
@property (nonatomic, copy) MuseToneBlock tone; // nil == Normal
@end

@implementation MuseFilter

- (CIFilter *)makeCIFilter {
    if (!self.tone) return nil;

    const int dim = 16; // 16^3 cube — plenty for video, light on memory
    const int size = dim * dim * dim * 4;
    float *cube = malloc(sizeof(float) * size);
    int offset = 0;
    for (int b = 0; b < dim; b++) {
        for (int g = 0; g < dim; g++) {
            for (int r = 0; r < dim; r++) {
                CGFloat rr = (CGFloat)r / (dim - 1);
                CGFloat gg = (CGFloat)g / (dim - 1);
                CGFloat bb = (CGFloat)b / (dim - 1);
                MuseRGB out = self.tone(rr, gg, bb);
                cube[offset++] = (float)clamp01(out.r);
                cube[offset++] = (float)clamp01(out.g);
                cube[offset++] = (float)clamp01(out.b);
                cube[offset++] = 1.0f; // premultiplied alpha
            }
        }
    }
    NSData *data = [NSData dataWithBytesNoCopy:cube length:sizeof(float) * size freeWhenDone:YES];
    CIFilter *f = [CIFilter filterWithName:@"CIColorCube"];
    [f setValue:@(dim) forKey:@"inputCubeDimension"];
    [f setValue:data forKey:@"inputCubeData"];
    return f;
}

@end

@implementation MuseFilterEngine {
    CIContext *_context;
    NSArray<MuseFilter *> *_filters;
}

+ (instancetype)shared {
    static MuseFilterEngine *s;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ s = [MuseFilterEngine new]; });
    return s;
}

- (CIContext *)context {
    if (!_context) {
        // Software/GPU context; default works on iPad 4 / iOS 7.
        _context = [CIContext contextWithOptions:nil];
    }
    return _context;
}

static MuseFilter *F(NSString *name, MuseToneBlock tone) {
    MuseFilter *f = [MuseFilter new];
    f.name = name;
    f.tone = tone;
    return f;
}

- (NSArray<MuseFilter *> *)filters {
    if (_filters) return _filters;

    MuseFilter *normal = F(@"Normal", nil);

    // "Haze" — lifted blacks, soft warm fade.
    MuseFilter *haze = F(@"Haze", ^MuseRGB(CGFloat r, CGFloat g, CGFloat b) {
        CGFloat lift = 0.06;
        r = lift + r * (1.0 - lift) + 0.03;
        g = lift + g * (1.0 - lift);
        b = lift + b * (1.0 - lift) - 0.02;
        return (MuseRGB){r, g, b};
    });

    // "Bloom" — pushed highlights, pink bias (on-brand).
    MuseFilter *bloom = F(@"Bloom", ^MuseRGB(CGFloat r, CGFloat g, CGFloat b) {
        r = clamp01(r * 1.08 + 0.02);
        g = clamp01(g * 0.98);
        b = clamp01(b * 1.02 + 0.01);
        return (MuseRGB){r, g, b};
    });

    // "Noir" — desaturated, high contrast B&W.
    MuseFilter *noir = F(@"Noir", ^MuseRGB(CGFloat r, CGFloat g, CGFloat b) {
        CGFloat l = 0.299 * r + 0.587 * g + 0.114 * b;
        l = clamp01((l - 0.5) * 1.25 + 0.5); // contrast
        return (MuseRGB){l, l, l};
    });

    // "Punch" — saturated, contrasty color.
    MuseFilter *punch = F(@"Punch", ^MuseRGB(CGFloat r, CGFloat g, CGFloat b) {
        CGFloat l = 0.299 * r + 0.587 * g + 0.114 * b;
        CGFloat sat = 1.35;
        r = clamp01(l + (r - l) * sat);
        g = clamp01(l + (g - l) * sat);
        b = clamp01(l + (b - l) * sat);
        return (MuseRGB){r, g, b};
    });

    // "Chill" — cool cyan shadows, teal/orange split.
    MuseFilter *chill = F(@"Chill", ^MuseRGB(CGFloat r, CGFloat g, CGFloat b) {
        b = clamp01(b * 1.06 + 0.02);
        g = clamp01(g * 1.02);
        r = clamp01(r * 0.98);
        return (MuseRGB){r, g, b};
    });

    // "Sun" — warm golden-hour wash.
    MuseFilter *sun = F(@"Sun", ^MuseRGB(CGFloat r, CGFloat g, CGFloat b) {
        r = clamp01(r * 1.07 + 0.03);
        g = clamp01(g * 1.01 + 0.01);
        b = clamp01(b * 0.90);
        return (MuseRGB){r, g, b};
    });

    _filters = @[ normal, haze, bloom, punch, chill, sun, noir ];
    return _filters;
}

- (CIImage *)apply:(MuseFilter *)filter to:(CIImage *)input {
    if (!filter || !filter.tone) return input;
    CIFilter *ci = [filter makeCIFilter];
    if (!ci) return input;
    [ci setValue:input forKey:kCIInputImageKey];
    CIImage *out = [ci valueForKey:kCIOutputImageKey];
    return out ?: input;
}

- (UIImage *)previewForFilter:(MuseFilter *)filter fromImage:(UIImage *)image {
    if (!image) return nil;
    CIImage *in = [[CIImage alloc] initWithCGImage:image.CGImage];
    CIImage *out = [self apply:filter to:in];
    CGImageRef cg = [[self context] createCGImage:out fromRect:[out extent]];
    if (!cg) return image;
    UIImage *result = [UIImage imageWithCGImage:cg scale:image.scale orientation:image.imageOrientation];
    CGImageRelease(cg);
    return result;
}

@end
