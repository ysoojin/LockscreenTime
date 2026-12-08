THEOS_PACKAGE_SCHEME ?= roothide
ARCHS = arm64e
TARGET = iphone:clang:latest:17.0
INSTALL_TARGET_PROCESSES = SpringBoard
include $(THEOS)/makefiles/common.mk
TWEAK_NAME = LockscreenTimeSize
LockscreenTimeSize_FILES = Tweak.xm
LockscreenTimeSize_CFLAGS = -fobjc-arc
LockscreenTimeSize_FRAMEWORKS = UIKit CoreFoundation
include $(THEOS_MAKE_PATH)/tweak.mk
SUBPROJECTS += prefs
include $(THEOS_MAKE_PATH)/aggregate.mk
