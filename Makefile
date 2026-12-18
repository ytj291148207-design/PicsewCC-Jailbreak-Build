# Match known-working iOS 16/17 CC modules: chained fixups, arm64+arm64e,
# and no ControlCenterUIKit link dependency for the bundle.
export THEOS_PACKAGE_DIR = build
ARCHS = arm64 arm64e
TARGET := iphone:clang:16.5:15.0

include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = PicsewCC
PicsewCC_BUNDLE_EXTENSION = bundle
PicsewCC_FILES = PicsewCC.m
PicsewCC_RESOURCE_DIRS = Resources
PicsewCC_CFLAGS = -fobjc-arc
PicsewCC_FRAMEWORKS = UIKit CoreGraphics QuartzCore
PicsewCC_INSTALL_PATH = /Library/ControlCenter/Bundles
PicsewCC_LDFLAGS = -Wl,-fixup_chains -Wl,-undefined,dynamic_lookup

include $(THEOS_MAKE_PATH)/bundle.mk

# Posts lightweight Darwin touch notifications from UIApplication processes.
# Also carries the Preferences page (Preferences only reads it by class name).
TWEAK_NAME = PicsewIdle
PicsewIdle_FILES = PCWPrefs.m
PicsewIdle_CFLAGS = -fobjc-arc
PicsewIdle_FRAMEWORKS = UIKit
PicsewIdle_LDFLAGS = -Wl,-fixup_chains -Wl,-undefined,dynamic_lookup

include $(THEOS_MAKE_PATH)/tweak.mk
