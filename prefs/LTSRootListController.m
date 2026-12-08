#import <Preferences/PSListController.h>
#import <UIKit/UIKit.h>
#import <CoreFoundation/CoreFoundation.h>
#import <objc/message.h>

@interface LTSRootListController : PSListController
- (void)respring;
@end
@implementation LTSRootListController
- (NSArray *)specifiers {
    if (!_specifiers) _specifiers = [self loadSpecifiersFromPlistName:@"Root" target:self];
    return _specifiers;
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
