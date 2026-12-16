THEOS_PACKAGE_SCHEME = roothide
ARCHS = arm64e
TARGET = iphone:clang:16.5:17.0
INSTALL_TARGET_PROCESSES = SpringBoard
include $(THEOS)/makefiles/common.mk
TWEAK_NAME = LockscreenTimeSize
LockscreenTimeSize_FILES = Tweak.xm
LockscreenTimeSize_CFLAGS = -fobjc-arc
LockscreenTimeSize_FRAMEWORKS = UIKit CoreFoundation CoreText
include $(THEOS_MAKE_PATH)/tweak.mk
SUBPROJECTS += prefs
include $(THEOS_MAKE_PATH)/aggregate.mk

# Ensure the loader entry is staged explicitly, before RootHide packaging.
after-stage::
	$(ECHO_NOTHING)mkdir -p "$(THEOS_STAGING_DIR)/Library/PreferenceLoader/Preferences"$(ECHO_END)
	$(ECHO_NOTHING)cp layout/Library/PreferenceLoader/Preferences/LockscreenTimeSize.plist "$(THEOS_STAGING_DIR)/Library/PreferenceLoader/Preferences/LockscreenTimeSize.plist"$(ECHO_END)
