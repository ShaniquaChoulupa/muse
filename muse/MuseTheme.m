#import "MuseTheme.h"

static UIColor *RGB(CGFloat r, CGFloat g, CGFloat b) {
    return [UIColor colorWithRed:r/255.0 green:g/255.0 blue:b/255.0 alpha:1.0];
}

@implementation MuseTheme

+ (UIColor *)accent     { return RGB(255, 45, 110); }   // coral-magenta
+ (UIColor *)accentDeep { return RGB(255, 120, 70); }   // warm coral
+ (UIColor *)plus       { return RGB(255, 214, 10); }   // warm yellow
+ (UIColor *)chrome     { return RGB(18, 18, 20); }     // near black
+ (UIColor *)ink        { return RGB(28, 28, 30); }
+ (UIColor *)subtle     { return RGB(142, 142, 147); }
+ (UIColor *)hairline   { return [UIColor colorWithWhite:0.0 alpha:0.08]; }

+ (UIFont *)fontRegular:(CGFloat)size  { return [UIFont fontWithName:@"HelveticaNeue" size:size] ?: [UIFont systemFontOfSize:size]; }
+ (UIFont *)fontSemibold:(CGFloat)size { return [UIFont fontWithName:@"HelveticaNeue-Medium" size:size] ?: [UIFont boldSystemFontOfSize:size]; }
+ (UIFont *)fontBold:(CGFloat)size     { return [UIFont fontWithName:@"HelveticaNeue-Bold" size:size] ?: [UIFont boldSystemFontOfSize:size]; }
+ (UIFont *)fontLight:(CGFloat)size    { return [UIFont fontWithName:@"HelveticaNeue-Light" size:size] ?: [UIFont systemFontOfSize:size]; }

+ (CAGradientLayer *)brandGradientForBounds:(CGRect)bounds {
    CAGradientLayer *g = [CAGradientLayer layer];
    g.frame = bounds;
    g.colors = @[ (id)[[self accent] CGColor], (id)[[self accentDeep] CGColor] ];
    g.startPoint = CGPointMake(0.0, 0.0);
    g.endPoint   = CGPointMake(0.0, 1.0);
    return g;
}

@end
