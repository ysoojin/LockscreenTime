#import <Preferences/PSListController.h>
#import <UIKit/UIKit.h>
#import <CoreFoundation/CoreFoundation.h>
#import <objc/message.h>

static CFStringRef const LTSDomain = CFSTR("com.ysoojin.lockscreentimesize");
static CFStringRef const LTSFontKey = CFSTR("ClockFontName");

@interface LTSRootListController : PSListController <UIFontPickerViewControllerDelegate>
- (void)selectClockFont;
- (void)resetClockFont;
- (void)respring;
@end
@implementation LTSRootListController
- (NSArray *)specifiers {
    if (!_specifiers) _specifiers = [self loadSpecifiersFromPlistName:@"Root" target:self];
    return _specifiers;
}
- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self updateClockFontPrompt];
}
- (void)updateClockFontPrompt {
    CFPreferencesAppSynchronize(LTSDomain);
    id name = CFBridgingRelease(CFPreferencesCopyAppValue(LTSFontKey, LTSDomain));
    NSString *display = [name isKindOfClass:NSString.class] && [name length] ? name : @"iOS 기본 글꼴";
    self.navigationItem.prompt = [NSString stringWithFormat:@"시계 글꼴: %@", display];
}
- (void)selectClockFont {
    UIFontPickerViewControllerConfiguration *config = [UIFontPickerViewControllerConfiguration new];
    config.includeFaces = YES;
    UIFontPickerViewController *picker = [[UIFontPickerViewController alloc] initWithConfiguration:config];
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}
- (BOOL)saveClockFont:(NSString *)name {
    CFPreferencesSetAppValue(LTSFontKey, (__bridge CFStringRef)name, LTSDomain);
    BOOL saved = CFPreferencesAppSynchronize(LTSDomain);
    [self updateClockFontPrompt];
    return saved;
}
- (void)showFontError {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"글꼴 저장 실패" message:@"다른 글꼴을 선택하거나 다시 시도하세요." preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"확인" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (void)fontPickerViewControllerDidPickFont:(UIFontPickerViewController *)picker {
    UIFontDescriptor *descriptor = picker.selectedFontDescriptor;
    UIFont *font = descriptor ? [UIFont fontWithDescriptor:descriptor size:24.0] : nil;
    BOOL saved = font.fontName.length && [self saveClockFont:font.fontName];
    [picker dismissViewControllerAnimated:YES completion:^{
        if (!saved) [self showFontError];
    }];
}
- (void)resetClockFont {
    if (![self saveClockFont:nil]) [self showFontError];
}
- (void)respring {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Respring" message:@"Apply your settings and restart SpringBoard?" preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Respring" style:UIAlertActionStyleDestructive handler:^(__unused UIAlertAction *action) {
        CFPreferencesAppSynchronize(CFSTR("com.ysoojin.lockscreentimesize"));
        Class serviceClass = NSClassFromString(@"FBSSystemService");
        SEL shared = NSSelectorFromString(@"sharedService");
        SEL restart = NSSelectorFromString(@"exitAndRelaunch:");
        if (serviceClass && [serviceClass respondsToSelector:shared]) {
            id service = ((id (*)(id, SEL))objc_msgSend)(serviceClass, shared);
            if ([service respondsToSelector:restart]) {
                ((void (*)(id, SEL, BOOL))objc_msgSend)(service, restart, YES);
                return;
            }
        }
        UIAlertController *error = [UIAlertController alertControllerWithTitle:@"Respring unavailable" message:@"Please respring using your jailbreak utility." preferredStyle:UIAlertControllerStyleAlert];
        [error addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
        dispatch_async(dispatch_get_main_queue(), ^{ [self presentViewController:error animated:YES completion:nil]; });
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}
@end
