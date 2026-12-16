#pragma once
#import <Foundation/Foundation.h>
#import <CoreFoundation/CoreFoundation.h>
#import <CoreText/CoreText.h>
#import <objc/message.h>
#import <dlfcn.h>

#define LTS_DOMAIN CFSTR("com.ysoojin.lockscreentimesize")
#define LTS_FONT_NAME CFSTR("ClockFontName")
#define LTS_FONT_FILE CFSTR("ClockFontFile")
#define LTS_RESPRING_REQUEST CFSTR("RespringRequest")
#define LTS_RESPRING_NOTIFICATION CFSTR("com.ysoojin.lockscreentimesize/respring")
#define LTS_MAX_FONT_BYTES (20ULL * 1024ULL * 1024ULL)
#define LTS_MAX_FONT_FILES 40

static inline NSURL *LTSFontDirectory(void) {
    // Both Preferences and SpringBoard run as mobile; use the shared mobile Library.
    return [NSURL fileURLWithPath:@"/var/mobile/Library/Preferences/com.ysoojin.lockscreentimesize-fonts" isDirectory:YES];
}

static inline BOOL LTSAllowedExtension(NSString *extension) {
    NSString *lower = extension.lowercaseString;
    return [lower isEqualToString:@"ttf"] || [lower isEqualToString:@"otf"];
}

static inline NSURL *LTSFontFileURL(id filename) {
    if (![filename isKindOfClass:NSString.class] || !LTSAllowedExtension([filename pathExtension]) ||
        ![[NSUUID alloc] initWithUUIDString:[filename stringByDeletingPathExtension]] ||
        ![filename isEqualToString:[filename lastPathComponent]]) return nil;
    return [LTSFontDirectory() URLByAppendingPathComponent:filename isDirectory:NO];
}

static inline NSArray<NSString *> *LTSFontNames(NSURL *url) {
    NSNumber *size = nil, *regular = nil, *symlink = nil;
    if (!url || ![url getResourceValue:&size forKey:NSURLFileSizeKey error:NULL] ||
        ![url getResourceValue:&regular forKey:NSURLIsRegularFileKey error:NULL] ||
        ![url getResourceValue:&symlink forKey:NSURLIsSymbolicLinkKey error:NULL] ||
        !regular.boolValue || symlink.boolValue || !size.unsignedLongLongValue ||
        size.unsignedLongLongValue > LTS_MAX_FONT_BYTES) return @[];
    // CTFontManagerIsSupportedFont is macOS-only. On iOS, parsing descriptors
    // validates that CoreText recognizes the file; an empty result is rejected.
    if (!LTSAllowedExtension(url.pathExtension)) return @[];
    NSArray *descriptors = CFBridgingRelease(CTFontManagerCreateFontDescriptorsFromURL((__bridge CFURLRef)url));
    NSMutableArray<NSString *> *names = [NSMutableArray array];
    for (id descriptor in descriptors) {
        id name = CFBridgingRelease(CTFontDescriptorCopyAttribute((__bridge CTFontDescriptorRef)descriptor, kCTFontNameAttribute));
        if ([name isKindOfClass:NSString.class] && [name length] && ![names containsObject:name]) [names addObject:name];
    }
    return names;
}

static inline BOOL LTSRequestSystemRespring(void) {
    if (!NSClassFromString(@"SBSRelaunchAction"))
        dlopen("/System/Library/PrivateFrameworks/SpringBoardServices.framework/SpringBoardServices", RTLD_LAZY | RTLD_LOCAL);
    if (!NSClassFromString(@"FBSSystemService"))
        dlopen("/System/Library/PrivateFrameworks/FrontBoardServices.framework/FrontBoardServices", RTLD_LAZY | RTLD_LOCAL);
    Class actionClass = NSClassFromString(@"SBSRelaunchAction");
    Class serviceClass = NSClassFromString(@"FBSSystemService");
    SEL make = NSSelectorFromString(@"actionWithReason:options:targetURL:");
    SEL shared = NSSelectorFromString(@"sharedService");
    SEL send = NSSelectorFromString(@"sendActions:withResult:");
    if (![actionClass respondsToSelector:make] || ![serviceClass respondsToSelector:shared]) return NO;
    id action = ((id (*)(id, SEL, id, NSUInteger, id))objc_msgSend)(actionClass, make, @"RestartRenderServer", 4, nil);
    id service = ((id (*)(id, SEL))objc_msgSend)(serviceClass, shared);
    if (!action || ![service respondsToSelector:send]) return NO;
    ((void (*)(id, SEL, id, id))objc_msgSend)(service, send, [NSSet setWithObject:action], nil);
    return YES;
}
