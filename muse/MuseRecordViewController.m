#import "MuseRecordViewController.h"
#import "MuseSongLibraryViewController.h"
#import "MuseFilterEngine.h"
#import "MuseExporter.h"
#import "MuseVideoStore.h"
#import "MuseTheme.h"
#import <AVFoundation/AVFoundation.h>

@interface MuseRecordViewController () <AVCaptureFileOutputRecordingDelegate, UIAlertViewDelegate>
@property (nonatomic, strong) AVCaptureSession *session;
@property (nonatomic, strong) AVCaptureMovieFileOutput *movieOutput;
@property (nonatomic, strong) AVCaptureVideoPreviewLayer *previewLayer;
@property (nonatomic, strong) AVPlayer *musicPlayer;      // remote preview
@property (nonatomic, strong) AVAudioPlayer *bundledPlayer; // local m4a
@property (nonatomic, strong) NSURL *lastRecordingURL;
@property (nonatomic, strong) NSArray<MuseFilter *> *filters;
@property (nonatomic, assign) NSInteger selectedFilterIndex;
@property (nonatomic, strong) UIButton *recordButton;
@property (nonatomic, strong) UILabel *songLabel;
@property (nonatomic, assign) BOOL recording;
@end

@implementation MuseRecordViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor blackColor];
    self.title = @"new muse";
    self.filters = [[MuseFilterEngine shared] filters];
    self.selectedFilterIndex = 0;

    self.navigationItem.leftBarButtonItem =
        [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemCancel
                                                      target:self action:@selector(cancel)];

    [self configureSession];
    [self buildControls];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self updateSongLabel];
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        if (!self.session.isRunning) [self.session startRunning];
    });
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [self stopMusic];
    if (self.session.isRunning) [self.session stopRunning];
}

#pragma mark - Capture

- (void)configureSession {
    self.session = [[AVCaptureSession alloc] init];
    if ([self.session canSetSessionPreset:AVCaptureSessionPresetHigh])
        self.session.sessionPreset = AVCaptureSessionPresetHigh;

    AVCaptureDevice *front = nil;
    for (AVCaptureDevice *d in [AVCaptureDevice devicesWithMediaType:AVMediaTypeVideo]) {
        if (d.position == AVCaptureDevicePositionFront) front = d;
    }
    if (!front) front = [AVCaptureDevice defaultDeviceWithMediaType:AVMediaTypeVideo];

    NSError *err = nil;
    AVCaptureDeviceInput *vInput = [AVCaptureDeviceInput deviceInputWithDevice:front error:&err];
    if (vInput && [self.session canAddInput:vInput]) [self.session addInput:vInput];

    AVCaptureDevice *mic = [AVCaptureDevice defaultDeviceWithMediaType:AVMediaTypeAudio];
    AVCaptureDeviceInput *aInput = [AVCaptureDeviceInput deviceInputWithDevice:mic error:NULL];
    if (aInput && [self.session canAddInput:aInput]) [self.session addInput:aInput];

    self.movieOutput = [[AVCaptureMovieFileOutput alloc] init];
    if ([self.session canAddOutput:self.movieOutput]) [self.session addOutput:self.movieOutput];

    self.previewLayer = [AVCaptureVideoPreviewLayer layerWithSession:self.session];
    self.previewLayer.videoGravity = AVLayerVideoGravityResizeAspectFill;
    self.previewLayer.frame = self.view.bounds;
    [self.view.layer addSublayer:self.previewLayer];
}

#pragma mark - Controls

- (void)buildControls {
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;

    // Song bar (tap to choose).
    UIButton *songBar = [UIButton buttonWithType:UIButtonTypeCustom];
    songBar.frame = CGRectMake(0, 8, w, 44);
    [songBar addTarget:self action:@selector(pickSong) forControlEvents:UIControlEventTouchUpInside];
    self.songLabel = [[UILabel alloc] initWithFrame:songBar.bounds];
    self.songLabel.textAlignment = NSTextAlignmentCenter;
    self.songLabel.textColor = [UIColor whiteColor];
    self.songLabel.font = [MuseTheme fontSemibold:15];
    [songBar addSubview:self.songLabel];
    [self.view addSubview:songBar];

    // Filter strip.
    UIScrollView *strip = [[UIScrollView alloc] initWithFrame:CGRectMake(0, h - 190, w, 70)];
    strip.showsHorizontalScrollIndicator = NO;
    CGFloat x = 12;
    for (NSInteger i = 0; i < self.filters.count; i++) {
        UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];
        b.frame = CGRectMake(x, 10, 64, 50);
        b.tag = i;
        b.layer.cornerRadius = 8;
        b.layer.borderWidth = (i == 0) ? 2 : 0;
        b.layer.borderColor = [MuseTheme plus].CGColor;
        b.backgroundColor = [UIColor colorWithWhite:1 alpha:0.12];
        [b setTitle:self.filters[i].name forState:UIControlStateNormal];
        b.titleLabel.font = [UIFont systemFontOfSize:12];
        [b addTarget:self action:@selector(filterTapped:) forControlEvents:UIControlEventTouchUpInside];
        [strip addSubview:b];
        x += 72;
    }
    strip.contentSize = CGSizeMake(x, 70);
    [self.view addSubview:strip];

    // Record button.
    CGFloat d = 76;
    self.recordButton = [UIButton buttonWithType:UIButtonTypeCustom];
    self.recordButton.frame = CGRectMake((w - d)/2.0, h - 104, d, d);
    self.recordButton.layer.cornerRadius = d/2.0;
    self.recordButton.backgroundColor = [MuseTheme accent];
    self.recordButton.layer.borderWidth = 4;
    self.recordButton.layer.borderColor = [UIColor whiteColor].CGColor;
    [self.recordButton addTarget:self action:@selector(toggleRecord) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.recordButton];
}

- (void)filterTapped:(UIButton *)sender {
    self.selectedFilterIndex = sender.tag;
    for (UIView *v in sender.superview.subviews) {
        if ([v isKindOfClass:[UIButton class]]) v.layer.borderWidth = 0;
    }
    sender.layer.borderWidth = 2;
    // NOTE: the filter is applied to the saved file at export time. The live
    // preview stays unfiltered on iOS 7 to keep capture reliable.
}

- (void)updateSongLabel {
    self.songLabel.text = self.song ? [NSString stringWithFormat:@"♪ %@ — tap to change", self.song.title]
                                    : @"♪ Tap to pick a song";
}

- (void)pickSong {
    MuseSongLibraryViewController *lib = [MuseSongLibraryViewController new];
    __weak typeof(self) weak = self;
    lib.onPick = ^(MuseSong *s) { weak.song = s; [weak updateSongLabel]; };
    [self.navigationController pushViewController:lib animated:YES];
}

#pragma mark - Music playback

- (void)startMusic {
    [self stopMusic];
    NSError *sessErr = nil;
    [[AVAudioSession sharedInstance] setCategory:AVAudioSessionCategoryPlayAndRecord error:&sessErr];
    [[AVAudioSession sharedInstance] setActive:YES error:NULL];

    if (self.song.bundledFile.length) {
        NSString *name = [self.song.bundledFile stringByDeletingPathExtension];
        NSString *ext = [self.song.bundledFile pathExtension];
        NSString *path = [[NSBundle mainBundle] pathForResource:name ofType:ext];
        if (path) {
            self.bundledPlayer = [[AVAudioPlayer alloc] initWithContentsOfURL:[NSURL fileURLWithPath:path] error:NULL];
            [self.bundledPlayer prepareToPlay];
            [self.bundledPlayer play];
        }
    } else if (self.song.previewURL.length) {
        self.musicPlayer = [AVPlayer playerWithURL:[NSURL URLWithString:self.song.previewURL]];
        [self.musicPlayer play];
    }
}

- (void)stopMusic {
    [self.bundledPlayer stop]; self.bundledPlayer = nil;
    [self.musicPlayer pause];  self.musicPlayer = nil;
}

#pragma mark - Record

- (void)toggleRecord {
    if (self.recording) {
        [self.movieOutput stopRecording];
        return;
    }
    NSString *tmp = [NSTemporaryDirectory() stringByAppendingPathComponent:@"muse_raw.mov"];
    [[NSFileManager defaultManager] removeItemAtPath:tmp error:NULL];
    self.recording = YES;
    self.recordButton.layer.cornerRadius = 10; // square = recording
    [self startMusic];
    [self.movieOutput startRecordingToOutputFileURL:[NSURL fileURLWithPath:tmp] recordingDelegate:self];
}

- (void)captureOutput:(AVCaptureFileOutput *)output
didFinishRecordingToOutputFileAtURL:(NSURL *)outputFileURL
     fromConnections:(NSArray *)connections
               error:(NSError *)error {
    self.recording = NO;
    self.recordButton.layer.cornerRadius = 38;
    [self stopMusic];
    self.lastRecordingURL = outputFileURL;
    [self showPostSheet];
}

#pragma mark - Post

- (void)showPostSheet {
    UIAlertView *av = [[UIAlertView alloc] initWithTitle:@"Post your muse?"
                                                 message:@"Saved to your profile and camera roll."
                                                delegate:self
                                       cancelButtonTitle:@"Retake"
                                       otherButtonTitles:@"Post", nil];
    av.tag = 99;
    [av show];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
    if (alertView.tag == 99 && buttonIndex == 1) {
        [self exportAndPost];
    } else if (alertView.tag == 100) {
        // after "Posted!" — leave the recorder
        [self dismissViewControllerAnimated:YES completion:nil];
    }
}

- (void)exportAndPost {
    UIView *hud = [self showHUDWithText:@"Posting…"];

    // Local audio to merge (bundled songs only; remote previews keep recorded audio).
    NSURL *audioURL = nil;
    if (self.song.bundledFile.length) {
        NSString *name = [self.song.bundledFile stringByDeletingPathExtension];
        NSString *ext = [self.song.bundledFile pathExtension];
        NSString *path = [[NSBundle mainBundle] pathForResource:name ofType:ext];
        if (path) audioURL = [NSURL fileURLWithPath:path];
    }

    MuseFilter *filter = self.filters[self.selectedFilterIndex];
    if (self.selectedFilterIndex == 0) filter = nil; // Normal

    NSString *outTmp = [NSTemporaryDirectory() stringByAppendingPathComponent:@"muse_final.mov"];
    NSURL *outURL = [NSURL fileURLWithPath:outTmp];

    __weak typeof(self) weak = self;
    [MuseExporter exportRecording:self.lastRecordingURL
                        audioURL:audioURL
                          filter:filter
                           toURL:outURL
                      completion:^(BOOL ok, NSError *error) {
        [[MuseVideoStore shared] savePostFromURL:outURL
                                      completion:^(NSString *localPath, BOOL savedToCameraRoll, NSError *saveErr) {
            [hud removeFromSuperview];
            NSString *name = localPath.lastPathComponent ?: @"musical.mov";
            NSString *msg = savedToCameraRoll
                ? [NSString stringWithFormat:@"Posted!\nSaved as %@ and to your camera roll.", name]
                : [NSString stringWithFormat:@"Posted!\nSaved as %@.", name];
            UIAlertView *done = [[UIAlertView alloc] initWithTitle:@"✓"
                                                           message:msg
                                                          delegate:weak
                                                 cancelButtonTitle:@"OK"
                                                 otherButtonTitles:nil];
            done.tag = 100;
            [done show];
        }];
    }];
}

- (UIView *)showHUDWithText:(NSString *)text {
    UIView *hud = [[UIView alloc] initWithFrame:self.view.bounds];
    hud.backgroundColor = [UIColor colorWithWhite:0 alpha:0.5];
    UILabel *l = [[UILabel alloc] initWithFrame:hud.bounds];
    l.textAlignment = NSTextAlignmentCenter;
    l.textColor = [UIColor whiteColor];
    l.font = [MuseTheme fontSemibold:18];
    l.text = text;
    [hud addSubview:l];
    [self.view addSubview:hud];
    return hud;
}

- (void)cancel { [self dismissViewControllerAnimated:YES completion:nil]; }

@end
