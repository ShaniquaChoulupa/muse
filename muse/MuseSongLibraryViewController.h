#import <UIKit/UIKit.h>
#import "MuseSong.h"

// "online library" / "my songs" picker.
//   * online library: live iTunes Search previews when there's wifi,
//     falling back to bundled offline demo tracks when there isn't.
//   * my songs: the bundled offline tracks, always available.
// If onPick is set (opened from the recorder), selecting a song calls it and
// dismisses. Otherwise selecting a song opens the recorder with that song.
@interface MuseSongLibraryViewController : UIViewController
@property (nonatomic, copy) NSString *initialQuery;
@property (nonatomic, copy) void (^onPick)(MuseSong *song);
@end
