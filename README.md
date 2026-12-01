# muse

An offline lip-sync video recorder for **iPad, iOS 7+** (built for a 32-bit
iPad 4 / A6X). Objective-C, built with [Theos](https://theos.dev) so it compiles
on a Linux GitHub Actions runner — no Mac or Xcode required.

It's an original app inspired by that era of lip-sync apps. None of the original
app's code, art, filters, logo, or branding is used.

## What it does

- **Feed** — full-screen vertical video pager. Ships with bundled clips
  (`mfeed1.mov …`) and also shows your own posts, so it's never empty. Offline.
- **Discover** — category grid + search that opens the song library.
- **Song library** — two tabs:
  - *online library*: live previews from the public **iTunes Search API**
    (no key, no login, 30-second previews). This is the **only** networked part.
  - *my songs*: bundled offline demo tracks. Used automatically as a fallback
    when there's no wifi.
- **Record (the yellow +)** — front-camera recorder. Plays the chosen song so
  you can lip-sync, pick a color **filter**, then **post**.
- **Posting** — says *"Posted!"* but nothing leaves the device. Each recording is:
  - exported with your filter applied and the song audio merged (for bundled
    songs), then
  - saved to the app's Documents as `musical1.mov`, `musical2.mov`, … and
  - copied to the **Camera Roll**.
- **Profile** — gradient header (avatar, following / fans / likes, edit button)
  over a grid that loads your `musicalN.mov` posts back.

Everything except the iTunes preview search runs with **no network**.

## Filters

Original filters (Haze, Bloom, Punch, Chill, Sun, Noir) are generated in code as
`CIColorCube` data — no third-party LUT files are bundled. They're applied to the
saved video at export time. The live camera preview stays unfiltered, which keeps
capture reliable on iOS 7.

## Building

### On CI (recommended — no Mac needed)

1. Push this repo to GitHub.
2. The workflow in `.github/workflows/build.yml` installs Theos + an old SDK on
   an Ubuntu runner and builds an **unsigned** IPA.
3. Download it from the run's **Artifacts** (`muse-unsigned`).

> The workflow clones Theos, installs sbingner's Linux clang toolchain, and
> sparse-checks-out just `iPhoneOS9.3.sdk` (which still has armv7 slices). It
> pins `ubuntu-22.04` because the toolchain needs `libtinfo5`, dropped in 24.04.
> If a download URL ever moves, those steps are what to update.

### Locally on Linux

```bash
export THEOS=~/theos
bash -c "$(curl -fsSL https://raw.githubusercontent.com/theos/theos/master/bin/install-theos)"
make package FINALPACKAGE=1
# -> ./packages/*.deb  and  ./packages/muse-unsigned.ipa
```

Target line in the `Makefile`: `iphone:clang:9.3:7.0`, `ARCHS = armv7`
(SDK 9.3, deployment target iOS 7.0, 32-bit). An app built at 7.0 runs on
anything from iOS 7 through 10.3.3.

## Installing on the iPad 4

The IPA is **unsigned**, so you need one of:

- **Jailbroken (easiest):** install the `.deb` from this build, or the `.ipa`
  with [AppSync Unified](https://cydia.saurik.com) present so the system accepts
  it. Transfer with Filza or `dpkg -i`.
- **Signed sideload:** sign the `.ipa` with your Apple ID using Sideloadly /
  AltStore. Free-signed apps expire after 7 days.

## Project layout

```
Makefile                 Theos build config (armv7, iOS 7 target)
control                  package metadata
muse/
  Info.plist             iPad-only, portrait, iOS 7 minimum
  main.m                 entry point
  MuseAppDelegate.*      window + root tab bar
  MuseTabBarController.* 5 tabs + the yellow + button
  MuseFeedViewController.*     vertical video feed (mfeedN.mov)
  MuseDiscoverViewController.* category grid + search
  MuseSongLibraryViewController.* iTunes search + offline fallback
  MuseRecordViewController.*   camera + song + filter + post
  MuseExporter.*         offline filter + audio-merge export
  MuseProfileViewController.*  header + posts grid (musicalN.mov)
  MuseActivityViewController.* local activity list
  MuseVideoStore.*       musicalN.mov / mfeedN.mov persistence
  MuseFilterEngine.*     original CIColorCube filters
  MuseiTunesClient.*     iTunes Search API wrapper
  MuseSong.* / MuseTheme.*   model + colors/fonts
  Resources/
    demo1..6.m4a         bundled offline demo tracks (generated)
    mfeed1..3.mov        bundled feed clips (generated)
```

## Notes / honest limitations

- No app icon yet (you asked to skip it). Add one later via an `AppIcon` resource.
- Bundled audio/video are generated placeholders (tones + test patterns), so they
  are original and royalty-free. Swap in your own by replacing the files in
  `muse/Resources/` with the same names.
- The iTunes library needs wifi; everything else is offline by design.
