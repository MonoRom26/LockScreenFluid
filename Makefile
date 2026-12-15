ARCHS = arm64 arm64e
TARGET := iphone:clang:14.5:14.0
INSTALL_TARGET_PROCESSES = SpringBoard

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = FluidV2

FluidV2_FILES = Tweak.x
FluidV2_CFLAGS = -fobjc-arc
FluidV2_FRAMEWORKS = UIKit WebKit QuartzCore

include $(THEOS_MAKE_PATH)/tweak.mk
