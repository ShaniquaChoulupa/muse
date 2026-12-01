#import <UIKit/UIKit.h>

// Central place for colors so the app reads as one system.
// Original palette — a magenta/coral accent with a near-black feed chrome.
@interface MuseTheme : NSObject
+ (UIColor *)accent;        // primary brand accent (coral-magenta)
+ (UIColor *)accentDeep;    // darker variant for gradients
+ (UIColor *)plus;          // the center "+" button color (warm yellow)
+ (UIColor *)chrome;        // feed / tab bar chrome (near black)
+ (UIColor *)ink;           // primary text on light
+ (UIColor *)subtle;        // secondary text
+ (UIColor *)hairline;      // separators
+ (CAGradientLayer *)brandGradientForBounds:(CGRect)bounds; // accent -> warm, top to bottom

// iOS 7-safe font helpers (no systemFontOfSize:weight:, which is iOS 8.2+).
+ (UIFont *)fontRegular:(CGFloat)size;
+ (UIFont *)fontSemibold:(CGFloat)size;
+ (UIFont *)fontBold:(CGFloat)size;
+ (UIFont *)fontLight:(CGFloat)size;
@end
