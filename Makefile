TARGET := iphone:clang:latest:15.0
ARCHS = arm64 arm64e
INSTALL_TARGET_PROCESSES = SpringBoard
THEOS_PACKAGE_SCHEME = rootless

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = PortHole
PortHole_FILES = Tweak.x PortHoleController.m
PortHole_CFLAGS = -fobjc-arc -Wno-deprecated-declarations -Wno-unused-function
PortHole_FRAMEWORKS = UIKit QuartzCore CoreGraphics

include $(THEOS_MAKE_PATH)/tweak.mk
