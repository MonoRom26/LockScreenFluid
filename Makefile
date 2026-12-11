ARCHS = arm64 arm64e
TARGET := iphone:clang:14.5:14.0
INSTALL_TARGET_PROCESSES = SpringBoard

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = LockScreenFluid

LockScreenFluid_FILES = Tweak.x
LockScreenFluid_CFLAGS = -fobjc-arc
LockScreenFluid_FRAMEWORKS = UIKit WebKit QuartzCore

include $(THEOS_MAKE_PATH)/tweak.mk
