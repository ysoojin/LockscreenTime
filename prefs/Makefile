TARGET = iphone:clang:16.5:17.0
include $(THEOS)/makefiles/common.mk
BUNDLE_NAME = LockscreenTimeSizePrefs
LockscreenTimeSizePrefs_FILES = LTSRootListController.m
LockscreenTimeSizePrefs_FRAMEWORKS = UIKit
LockscreenTimeSizePrefs_PRIVATE_FRAMEWORKS = Preferences
LockscreenTimeSizePrefs_INSTALL_PATH = /Library/PreferenceBundles
LockscreenTimeSizePrefs_CFLAGS = -fobjc-arc
LockscreenTimeSizePrefs_RESOURCE_DIRS = Resources
include $(THEOS_MAKE_PATH)/bundle.mk
