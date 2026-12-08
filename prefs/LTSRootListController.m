#import <Preferences/PSListController.h>
@interface LTSRootListController : PSListController
@end
@implementation LTSRootListController
- (NSArray *)specifiers {
    if (!_specifiers) _specifiers = [self loadSpecifiersFromPlistName:@"Root" target:self];
    return _specifiers;
}
@end
