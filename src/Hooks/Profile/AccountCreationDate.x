#import "Profile.h"
#import "AccountCreationDate.h"

@interface NSDate (NFBAccountCreationDate)
- (NSString*)tfs_monthYearDateStringNoTime;
@end

@interface T1ProfileUserInfoView : UIView
- (NSDate*)createdDate;
- (id)createdDateButton;
- (void)nfb_copyAccountCreationDate:(UIControl*)sender;
@end

static char NFBDateCopyKey;

// Preserve the host app's localized prefix and any text attributes. If its
// private API or title structure changes, leave the original view untouched.
static id NFBReplaceDateTitle(id title, NSString* oldDate, NSString* newDate) {
    if (!oldDate.length || !newDate.length) return nil;
    if ([title isKindOfClass:[NSString class]]) {
        NSRange range = [title rangeOfString:oldDate];
        if (range.location != NSNotFound)
            return [title stringByReplacingCharactersInRange:range withString:newDate];
    } else if ([title isKindOfClass:[NSAttributedString class]]) {
        NSRange range = [[title string] rangeOfString:oldDate];
        if (range.location != NSNotFound) {
            NSMutableAttributedString* copy = [title mutableCopy];
            [copy replaceCharactersInRange:range withString:newDate];
            return [copy copy];
        }
    }
    return nil;
}

%group NFBAccountCreationDate
%hook T1ProfileUserInfoView

- (void)_t1_refreshBulletpointButton:(id)button
                          withTitle:(id)title
                              image:(id)image
                           linkable:(BOOL)linkable
                      invisibleLink:(BOOL)invisibleLink
                accessibilityFormat:(BOOL)accessibilityFormat {
    if (![button isKindOfClass:[UIControl class]]) {
        %orig;
        return;
    }
    UIControl* control = (UIControl*)button;
    if ([self respondsToSelector:@selector(createdDateButton)] &&
        ([self createdDateButton] == button ||
         [control.accessibilityIdentifier isEqualToString:@"ProfileHeaderCreatedDate"])) {
        [control removeTarget:self action:@selector(nfb_copyAccountCreationDate:)
             forControlEvents:UIControlEventTouchUpInside];
        objc_setAssociatedObject(control, &NFBDateCopyKey, nil, OBJC_ASSOCIATION_COPY_NONATOMIC);
        if ([BHTSettings boolForKey:@"account_creation_date_enabled"] &&
            [self respondsToSelector:@selector(createdDate)]) {
            NSDate* date = [self createdDate];
            if ([date isKindOfClass:[NSDate class]] &&
                [date respondsToSelector:@selector(tfs_monthYearDateStringNoTime)]) {
                NSString* formatted = NFBFormatAccountCreationDate(date);
                id replacement = NFBReplaceDateTitle(title, [date tfs_monthYearDateStringNoTime], formatted);
                if (replacement) {
                    %orig(button, replacement, image, YES, YES, accessibilityFormat);
                    objc_setAssociatedObject(control, &NFBDateCopyKey, formatted, OBJC_ASSOCIATION_COPY_NONATOMIC);
                    [control addTarget:self action:@selector(nfb_copyAccountCreationDate:)
                        forControlEvents:UIControlEventTouchUpInside];
                    return;
                }
            }
        }
    }
    %orig;
}

%new
- (void)nfb_copyAccountCreationDate:(UIControl*)sender {
    if (![BHTSettings boolForKey:@"account_creation_date_enabled"]) return;
    NSString* date = objc_getAssociatedObject(sender, &NFBDateCopyKey);
    UIViewController* presenter = topMostController();
    if (!date.length || !presenter || !presenter.view.window ||
        [presenter isKindOfClass:[UIAlertController class]]) return;
    BHTBundle* bundle = [BHTBundle sharedBundle];
    UIAlertController* alert = [UIAlertController
        alertControllerWithTitle:[bundle localizedStringForKey:@"ACCOUNT_CREATION_DATE_COPY_TITLE"]
                         message:date preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:[bundle localizedStringForKey:@"CANCEL_ACTION_LABEL"]
                                              style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:[bundle localizedStringForKey:@"ACCOUNT_CREATION_DATE_COPY"]
                                              style:UIAlertActionStyleDefault
                                            handler:^(UIAlertAction* action) {
        [UIPasteboard generalPasteboard].string = date;
    }]];
    [presenter presentViewController:alert animated:YES completion:nil];
}

%end
%end

%ctor {
    Class cls = objc_getClass("T1ProfileUserInfoView");
    SEL selector = NSSelectorFromString(@"_t1_refreshBulletpointButton:withTitle:image:linkable:invisibleLink:accessibilityFormat:");
    Method method = cls ? class_getInstanceMethod(cls, selector) : NULL;
    if (!method || method_getNumberOfArguments(method) != 8) return;
    char type[32];
    method_getReturnType(method, type, sizeof(type));
    if (type[0] != 'v') return;
    for (unsigned int i = 2; i <= 7; i++) {
        method_getArgumentType(method, i, type, sizeof(type));
        if (i <= 4 ? type[0] != '@' : (type[0] != 'B' && type[0] != 'c')) return;
    }
    %init(NFBAccountCreationDate);
}
