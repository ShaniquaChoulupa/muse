# muse — iOS 7 iPad lip-sync recorder
# Builds a 32-bit (armv7) .app / .ipa with Theos against an old iPhoneOS SDK.

TARGET := iphone:clang:10.3:10.0
ARCHS  := armv7

include $(THEOS)/makefiles/common.mk

APPLICATION_NAME = muse

muse_FILES = $(wildcard muse/*.m)
muse_FRAMEWORKS = UIKit CoreGraphics QuartzCore AVFoundation CoreMedia CoreVideo CoreImage AssetsLibrary MediaPlayer ImageIO
muse_CFLAGS  = -fobjc-arc -Wno-deprecated-declarations
muse_LDFLAGS = -framework Foundation

include $(THEOS)/makefiles/application.mk

# Convenience: after `make package`, an unsigned .ipa is written to ./packages
# via the stage below. The GitHub Actions workflow does the same on a Linux runner.
after-stage::
	@echo "Packaging unsigned IPA…"
	$(ECHO_NOTHING)rm -rf $(THEOS_STAGING_DIR)/Payload; \
	mkdir -p $(THEOS_STAGING_DIR)/Payload; \
	cp -R $(THEOS_STAGING_DIR)/Applications/muse.app $(THEOS_STAGING_DIR)/Payload/; \
	( cd $(THEOS_STAGING_DIR) && zip -qr9 muse-unsigned.ipa Payload ); \
	mkdir -p packages; \
	cp $(THEOS_STAGING_DIR)/muse-unsigned.ipa packages/ $(ECHO_END)
	@echo "Wrote packages/muse-unsigned.ipa"
