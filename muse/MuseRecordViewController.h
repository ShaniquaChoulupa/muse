#import <UIKit/UIKit.h>
#import "MuseSong.h"

// Front-camera recorder. Plays the chosen song while recording so the user can
// lip-sync, then exports to the next musicalN.mov (filter + song audio) and
// reports "Posted!" — though nothing leaves the device.
@interface MuseRecordViewController : UIViewController
@property (nonatomic, strong) MuseSong *song; // optional; can be picked in-screen
@end
