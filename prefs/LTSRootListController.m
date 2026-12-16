#import <Preferences/PSListController.h>
#import <UIKit/UIKit.h>
#import <CoreFoundation/CoreFoundation.h>
#import <objc/message.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import "../LTSShared.h"



@interface LTSRootListController : PSListController <UIFontPickerViewControllerDelegate, UIDocumentPickerDelegate>
- (void)selectClockFont;
- (void)resetClockFont;
- (void)importClockFont;
- (void)selectImportedClockFont;
- (void)deleteImportedClockFont;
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
    CFPreferencesAppSynchronize(LTS_DOMAIN);
    id name = CFBridgingRelease(CFPreferencesCopyAppValue(LTS_FONT_NAME, LTS_DOMAIN));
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
- (BOOL)saveClockFont:(NSString *)name file:(NSString *)file {
    CFPreferencesSetAppValue(LTS_FONT_NAME, (__bridge CFStringRef)name, LTS_DOMAIN);
    CFPreferencesSetAppValue(LTS_FONT_FILE, (__bridge CFStringRef)file, LTS_DOMAIN);
    BOOL saved = CFPreferencesAppSynchronize(LTS_DOMAIN);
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
    BOOL saved = font.fontName.length && [self saveClockFont:font.fontName file:nil];
    [picker dismissViewControllerAnimated:YES completion:^{
        if (!saved) [self showFontError];
    }];
}
- (void)resetClockFont {
    if (![self saveClockFont:nil file:nil]) [self showFontError];
}
- (void)showMessage:(NSString *)title message:(NSString *)message {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"확인" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (NSArray<NSURL *> *)importedFiles {
    NSArray<NSURL *> *files = [[NSFileManager defaultManager] contentsOfDirectoryAtURL:LTSFontDirectory()
        includingPropertiesForKeys:nil options:NSDirectoryEnumerationSkipsHiddenFiles error:NULL];
    NSMutableArray<NSURL *> *valid = [NSMutableArray array];
    for (NSURL *file in files) {
        if (LTSFontFileURL(file.lastPathComponent)) [valid addObject:file];
    }
    return valid;
}
- (void)importClockFont {
    if ([self importedFiles].count >= LTS_MAX_FONT_FILES) {
        [self showMessage:@"글꼴 추가 한도" message:@"추가 글꼴은 최대 40개 파일까지 보관할 수 있습니다."];
        return;
    }
    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc]
        initForOpeningContentTypes:@[UTTypeFont] asCopy:YES];
    picker.delegate = self;
    picker.allowsMultipleSelection = NO;
    [self presentViewController:picker animated:YES completion:nil];
}
- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *source = urls.firstObject;
    if (!source) return;
    BOOL scoped = [source startAccessingSecurityScopedResource];
    NSArray<NSString *> *names = @[];
    NSURL *dest = nil;
    BOOL copied = NO;
    NSFileManager *fm = [NSFileManager defaultManager];
    if (LTSAllowedExtension(source.pathExtension) && [self importedFiles].count < LTS_MAX_FONT_FILES &&
        LTSFontNames(source).count &&
        [fm createDirectoryAtURL:LTSFontDirectory() withIntermediateDirectories:YES attributes:nil error:NULL]) {
        NSString *filename = [NSString stringWithFormat:@"%@.%@", NSUUID.UUID.UUIDString, source.pathExtension.lowercaseString];
        dest = LTSFontFileURL(filename);
        copied = dest && [fm copyItemAtURL:source toURL:dest error:NULL];
        if (copied) names = LTSFontNames(dest);
    }
    if (scoped) [source stopAccessingSecurityScopedResource];
    if (!names.count && copied) [fm removeItemAtURL:dest error:NULL];
    BOOL saved = names.count && [self saveClockFont:names.firstObject file:dest.lastPathComponent];
    NSString *message = saved ? [NSString stringWithFormat:@"%@ 글꼴을 추가했습니다. Respring 후 적용됩니다.", names.firstObject] :
        @"20MB 이하의 유효한 TTF/OTF 파일을 선택하고 저장소 접근 권한을 확인하세요.";
    // The document picker normally dismisses itself; wait for its UI transition.
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (!self.presentedViewController) [self showMessage:saved ? @"글꼴 추가 완료" : @"글꼴 추가 실패" message:message];
    });
}
- (void)selectImportedClockFont {
    NSMutableArray<NSDictionary *> *entries = [NSMutableArray array];
    for (NSURL *file in [self importedFiles]) {
        for (NSString *name in LTSFontNames(file))
            [entries addObject:@{@"name":name, @"file":file.lastPathComponent}];
    }
    if (!entries.count) {
        [self showMessage:@"추가 글꼴 없음" message:@"먼저 글꼴 파일 추가에서 TTF 또는 OTF를 가져오세요."];
        return;
    }
    [entries sortUsingDescriptors:@[[NSSortDescriptor sortDescriptorWithKey:@"name" ascending:YES selector:@selector(localizedCaseInsensitiveCompare:)]]];
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"추가 글꼴 선택" message:@"선택 후 Respring으로 적용하세요." preferredStyle:UIAlertControllerStyleAlert];
    for (NSDictionary *entry in entries) {
        [alert addAction:[UIAlertAction actionWithTitle:entry[@"name"] style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *action) {
            if (![self saveClockFont:entry[@"name"] file:entry[@"file"]]) {
                dispatch_async(dispatch_get_main_queue(), ^{ [self showFontError]; });
            }
        }]];
    }
    [alert addAction:[UIAlertAction actionWithTitle:@"취소" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (void)deleteImportedClockFont {
    NSArray<NSURL *> *files = [self importedFiles];
    if (!files.count) {
        [self showMessage:@"추가 글꼴 없음" message:@"삭제할 글꼴 파일이 없습니다."];
        return;
    }
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"추가 글꼴 삭제" message:@"삭제할 글꼴을 선택하세요. 선택한 글꼴을 삭제하면 기본 글꼴로 복원됩니다." preferredStyle:UIAlertControllerStyleAlert];
    for (NSURL *file in files) {
        NSString *label = [LTSFontNames(file) componentsJoinedByString:@", "];
        [alert addAction:[UIAlertAction actionWithTitle:label.length ? label : file.lastPathComponent style:UIAlertActionStyleDestructive handler:^(__unused UIAlertAction *action) {
            CFPreferencesAppSynchronize(LTS_DOMAIN);
            id selected = CFBridgingRelease(CFPreferencesCopyAppValue(LTS_FONT_FILE, LTS_DOMAIN));
            if ([selected isEqual:file.lastPathComponent] && ![self saveClockFont:nil file:nil]) return;
            BOOL removed = [[NSFileManager defaultManager] removeItemAtURL:file error:NULL];
            dispatch_async(dispatch_get_main_queue(), ^{
                [self showMessage:removed ? @"글꼴 삭제 완료" : @"글꼴 삭제 실패" message:removed ? @"Respring 후 적용됩니다." : @"다시 시도하세요."];
            });
        }]];
    }
    [alert addAction:[UIAlertAction actionWithTitle:@"취소" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (void)respring {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Respring" message:@"설정을 저장하고 SpringBoard를 재시작할까요?" preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"취소" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Respring" style:UIAlertActionStyleDestructive handler:^(__unused UIAlertAction *action) {
        NSString *token = NSUUID.UUID.UUIDString;
        NSDictionary *request = @{@"token": token, @"date": NSDate.date};
        CFPreferencesSetAppValue(LTS_RESPRING_REQUEST, (__bridge CFDictionaryRef)request, LTS_DOMAIN);
        if (!CFPreferencesAppSynchronize(LTS_DOMAIN)) {
            dispatch_async(dispatch_get_main_queue(), ^{ [self showMessage:@"Respring 실패" message:@"설정 저장에 실패했습니다."]; });
            return;
        }
        CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
            LTS_RESPRING_NOTIFICATION, NULL, NULL, YES);
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 5 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
            CFPreferencesAppSynchronize(LTS_DOMAIN);
            id pending = CFBridgingRelease(CFPreferencesCopyAppValue(LTS_RESPRING_REQUEST, LTS_DOMAIN));
            if (![pending isKindOfClass:NSDictionary.class] || ![pending[@"token"] isEqual:token]) return;
            CFPreferencesSetAppValue(LTS_RESPRING_REQUEST, NULL, LTS_DOMAIN);
            CFPreferencesAppSynchronize(LTS_DOMAIN);
            if (!LTSRequestSystemRespring())
                [self showMessage:@"Respring 응답 없음" message:@"SpringBoard에서 트윅 주입이 활성화되어 있는지 확인하고 탈옥 도구로 수동 리스프링하세요."];
        });
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}
@end
