#import <UIKit/UIKit.h>
#import <CoreFoundation/CoreFoundation.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <math.h>
#import <stdlib.h>
#import "LTSShared.h"

static BOOL enabled = YES;
static CGFloat scale = 0.8;
static CGFloat offsetX = 0.0;
static CGFloat offsetY = 0.0;
static BOOL dateEnabled = YES;
static CGFloat dateScale = 1.0, dateX = 0, dateY = 0;
static char stateKey;
static NSString *clockFontName;

@interface LTSScaleState : NSObject
@property(nonatomic) CGAffineTransform baseline;
@property(nonatomic) CGAffineTransform applied;
@end
@implementation LTSScaleState
@end

static CGFloat ReadNumber(CFStringRef key, CFStringRef domain, CGFloat fallback, CGFloat minimum, CGFloat maximum) {
    id obj = CFBridgingRelease(CFPreferencesCopyAppValue(key, domain));
    if (![obj isKindOfClass:NSNumber.class]) return fallback;
    double v = [obj doubleValue];
    return isfinite(v) ? (CGFloat)fmax(minimum, fmin(maximum, v)) : fallback;
}

static void ReadSettings(void) {
    CFStringRef domain = LTS_DOMAIN;
    CFPreferencesAppSynchronize(domain);
    id e = CFBridgingRelease(CFPreferencesCopyAppValue(CFSTR("Enabled"), domain));
    if ([e isKindOfClass:NSNumber.class]) enabled = [e boolValue];
    id d = CFBridgingRelease(CFPreferencesCopyAppValue(CFSTR("DateEnabled"), domain));
    if ([d isKindOfClass:NSNumber.class]) dateEnabled = [d boolValue];
    dateScale = ReadNumber(CFSTR("DateScale"), domain, 1.0, 0.3, 1.5);
    dateX = ReadNumber(CFSTR("DateOffsetX"), domain, 0, -150, 150);
    dateY = ReadNumber(CFSTR("DateOffsetY"), domain, 0, -250, 250);
    id fontName = CFBridgingRelease(CFPreferencesCopyAppValue(LTS_FONT_NAME, domain));
    id fontFile = CFBridgingRelease(CFPreferencesCopyAppValue(LTS_FONT_FILE, domain));
    if (enabled && [fontName isKindOfClass:NSString.class] && [fontName length]) {
        BOOL available = YES;
        if (fontFile) {
            NSURL *url = LTSFontFileURL(fontFile);
            available = [LTSFontNames(url) containsObject:fontName];
            if (available) {
                // Register only the selected file in this process. Do not register systemwide.
                available = CTFontManagerRegisterFontsForURL((__bridge CFURLRef)url, kCTFontManagerScopeProcess, NULL);
            }
        }
        if (available && [UIFont fontWithName:fontName size:24.0]) clockFontName = [fontName copy];
    }
    scale = ReadNumber(CFSTR("Scale"), domain, 0.8, 0.3, 1.5);
    offsetX = ReadNumber(CFSTR("OffsetX"), domain, 0, -150, 150);
    offsetY = ReadNumber(CFSTR("OffsetY"), domain, 0, -250, 250);
}

static void ApplyTransform(UIView *view, CGFloat scale, CGFloat offsetX, CGFloat offsetY) {
    if (!enabled || ![NSThread isMainThread]) return;
    if (scale == 1.0 && offsetX == 0.0 && offsetY == 0.0) return;
    CGAffineTransform current = view.transform;
    LTSScaleState *state = objc_getAssociatedObject(view, &stateKey);
    if (state && CGAffineTransformEqualToTransform(current, state.applied)) return;
    if (!state) {
        state = [LTSScaleState new];
        objc_setAssociatedObject(view, &stateKey, state, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    state.baseline = current;
    state.applied = CGAffineTransformScale(current, scale, scale);
    state.applied = CGAffineTransformMake(state.applied.a, state.applied.b,
        state.applied.c, state.applied.d, state.applied.tx + offsetX,
        state.applied.ty + offsetY);
    view.transform = state.applied;
}

// Change the face at the existing point size; never replace or redraw the clock.
static UIFont *SelectedFont(UIFont *original) {
    if (![original isKindOfClass:UIFont.class] || !clockFontName.length ||
        [original.fontName isEqualToString:clockFontName]) return original;
    return [UIFont fontWithName:clockFontName size:original.pointSize] ?: original;
}

static void ApplyLabelFont(UILabel *label) {
    NSAttributedString *text = label.attributedText;
    UIFont *original = label.font;
    if (text.length) {
        NSMutableAttributedString *updated = [text mutableCopy];
        __block BOOL changed = NO;
        [text enumerateAttribute:NSFontAttributeName inRange:NSMakeRange(0, text.length)
            options:0 usingBlock:^(id value, NSRange range, __unused BOOL *stop) {
                // A private renderer may supply a non-UIFont attribute. Leave it alone.
                if (value && ![value isKindOfClass:UIFont.class]) return;
                UIFont *source = value ?: original;
                UIFont *font = SelectedFont(source);
                if (font && ![font isEqual:source]) {
                    [updated addAttribute:NSFontAttributeName value:font range:range];
                    changed = YES;
                }
            }];
        if (changed) label.attributedText = updated;
    } else {
        UIFont *font = SelectedFont(original);
        if (font && ![font isEqual:original]) label.font = font;
    }
}

static BOOL HasObjectGetter(id object, SEL selector) {
    if (![object respondsToSelector:selector]) return NO;
    NSMethodSignature *signature = [object methodSignatureForSelector:selector];
    return signature && signature.numberOfArguments == 2 && signature.methodReturnType[0] == '@';
}

static void ApplyClockFont(UIView *clock) {
    if (!enabled || !clockFontName.length || ![NSThread isMainThread]) return;

    // Prefer the clock's own textLabel, if the runtime exposes one.
    SEL textLabelSEL = NSSelectorFromString(@"textLabel");
    if (HasObjectGetter(clock, textLabelSEL)) {
        id candidate = ((id (*)(id, SEL))objc_msgSend)(clock, textLabelSEL);
        if ([candidate isKindOfClass:UIView.class] &&
            candidate != clock && [candidate isDescendantOfView:clock]) {
            if ([candidate isKindOfClass:UILabel.class]) {
                ApplyLabelFont((UILabel *)candidate);
                return;
            }
            // Only use a non-UILabel renderer when its font API is compatible.
            SEL getter = NSSelectorFromString(@"font");
            SEL setter = NSSelectorFromString(@"setFont:");
            if (HasObjectGetter(candidate, getter) && [candidate respondsToSelector:setter]) {
                NSMethodSignature *signature = [candidate methodSignatureForSelector:setter];
                if (signature && signature.numberOfArguments == 3 &&
                    signature.methodReturnType[0] == 'v' &&
                    [signature getArgumentTypeAtIndex:2][0] == '@') {
                    id current = ((id (*)(id, SEL))objc_msgSend)(candidate, getter);
                    if ([current isKindOfClass:UIFont.class]) {
                        UIFont *font = SelectedFont(current);
                        if (font && ![font isEqual:current])
                            ((void (*)(id, SEL, id))objc_msgSend)(candidate, setter, font);
                        return;
                    }
                }
            }
        }
    }

    // Otherwise restrict changes to numeric text labels in this clock subtree.
    NSMutableArray<UIView *> *nodes = [NSMutableArray arrayWithObject:clock];
    while (nodes.count) {
        UIView *view = nodes.lastObject;
        [nodes removeLastObject];
        if ([view isKindOfClass:UILabel.class]) {
            UILabel *label = (UILabel *)view;
            NSString *text = label.attributedText.string ?: label.text;
            if (text.length && [text rangeOfCharacterFromSet:NSCharacterSet.decimalDigitCharacterSet].location != NSNotFound)
                ApplyLabelFont(label);
        }
        [nodes addObjectsFromArray:view.subviews];
    }
}

%group ClockHooks
%hook CSProminentTimeView
- (void)layoutSubviews {
    %orig;
    ApplyClockFont((UIView *)self);
    ApplyTransform((UIView *)self, scale, offsetX, offsetY);
}
%end
%end

static UIView *FindDateView(UIView *container) {
    for (NSString *name in @[@"_dateView", @"_dateLabel", @"_dateSubtitleView"]) {
        Ivar ivar = class_getInstanceVariable(object_getClass(container), name.UTF8String);
        if (!ivar || ivar_getTypeEncoding(ivar)[0] != '@') continue;
        id candidate = object_getIvar(container, ivar);
        if (![candidate isKindOfClass:UIView.class] || candidate == container) continue;
        UIView *view = candidate;
        if (![view isDescendantOfView:container]) continue;
        Class clock = NSClassFromString(@"CSProminentTimeView");
        BOOL overlapsClock = NO;
        for (UIView *parent = view; parent; parent = parent.superview) {
            if (clock && [parent isKindOfClass:clock]) { overlapsClock = YES; break; }
        }
        if (overlapsClock) continue;
        NSMutableArray *nodes = [NSMutableArray arrayWithObject:view];
        while (nodes.count) {
            UIView *node = nodes.lastObject; [nodes removeLastObject];
            if (clock && [node isKindOfClass:clock]) { overlapsClock = YES; break; }
            [nodes addObjectsFromArray:node.subviews];
        }
        if (!overlapsClock) return view;
    }
    return nil;
}

%group DateHooks
%hook CSProminentDisplayView
- (void)layoutSubviews {
    %orig;
    if (!enabled || !dateEnabled || ![NSThread isMainThread]) return;
    if (dateScale == 1.0 && dateX == 0 && dateY == 0) return;
    UIView *date = FindDateView((UIView *)self);
    if (date) ApplyTransform(date, dateScale, dateX, dateY);
}
%end
%end

// Darwin notifications alone are not authorization: consume a fresh, explicit
// request from the shared preference domain before restarting this process.
static void RespringRequested(CFNotificationCenterRef center, void *observer,
                              CFStringRef name, const void *object, CFDictionaryRef info) {
    dispatch_async(dispatch_get_main_queue(), ^{
        CFPreferencesAppSynchronize(LTS_DOMAIN);
        id request = CFBridgingRelease(CFPreferencesCopyAppValue(LTS_RESPRING_REQUEST, LTS_DOMAIN));
        if (![request isKindOfClass:NSDictionary.class]) return;
        id token = request[@"token"], date = request[@"date"];
        if (![token isKindOfClass:NSString.class] || ![[NSUUID alloc] initWithUUIDString:token] ||
            ![date isKindOfClass:NSDate.class]) return;
        NSTimeInterval age = -[date timeIntervalSinceNow];
        if (age < 0 || age > 15) return;
        CFPreferencesSetAppValue(LTS_RESPRING_REQUEST, NULL, LTS_DOMAIN);
        if (!CFPreferencesAppSynchronize(LTS_DOMAIN)) return;

        // Use the system's relaunch action first; if it is unavailable or ignored,
        // exit only this SpringBoard process so launchd can relaunch it.
        LTSRequestSystemRespring();
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
            exit(0);
        });
    });
}

%ctor {
    @autoreleasepool {
        if (![[NSBundle mainBundle].bundleIdentifier isEqualToString:@"com.apple.springboard"]) return;
        ReadSettings();
        CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL, RespringRequested,
            LTS_RESPRING_NOTIFICATION, NULL, CFNotificationSuspensionBehaviorDeliverImmediately);
        Class display = NSClassFromString(@"CSProminentDisplayView");
        if (display && [display isSubclassOfClass:UIView.class]) {
            %init(DateHooks, CSProminentDisplayView=display);
        }
        Class clock = NSClassFromString(@"CSProminentTimeView");
        if (clock && [clock isSubclassOfClass:UIView.class]) {
            %init(ClockHooks, CSProminentTimeView=clock);
        }
    }
}
