#import <UIKit/UIKit.h>
#import <CoreFoundation/CoreFoundation.h>
#import <objc/runtime.h>
#import <math.h>

static BOOL enabled = YES;
static CGFloat scale = 0.8;
static CGFloat offsetX = 0.0;
static CGFloat offsetY = 0.0;
static BOOL dateEnabled = YES;
static CGFloat dateScale = 1.0, dateX = 0, dateY = 0;
static char stateKey;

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
    CFStringRef domain = CFSTR("com.ysoojin.lockscreentimesize");
    CFPreferencesAppSynchronize(domain);
    id e = CFBridgingRelease(CFPreferencesCopyAppValue(CFSTR("Enabled"), domain));
    if ([e isKindOfClass:NSNumber.class]) enabled = [e boolValue];
    id d = CFBridgingRelease(CFPreferencesCopyAppValue(CFSTR("DateEnabled"), domain));
    if ([d isKindOfClass:NSNumber.class]) dateEnabled = [d boolValue];
    dateScale = ReadNumber(CFSTR("DateScale"), domain, 1.0, 0.5, 1.5);
    dateX = ReadNumber(CFSTR("DateOffsetX"), domain, 0, -150, 150);
    dateY = ReadNumber(CFSTR("DateOffsetY"), domain, 0, -250, 250);
    scale = ReadNumber(CFSTR("Scale"), domain, 0.8, 0.5, 1.5);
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

%group ClockHooks
%hook CSProminentTimeView
- (void)layoutSubviews {
    %orig;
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

%ctor {
    @autoreleasepool {
        if (![[NSBundle mainBundle].bundleIdentifier isEqualToString:@"com.apple.springboard"]) return;
        ReadSettings();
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
