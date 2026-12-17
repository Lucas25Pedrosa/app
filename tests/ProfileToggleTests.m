#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import "Hooks/Profile/AccountCreationDate.h"
#include <assert.h>

// Run the real controller methods with lightweight stand-ins for UIKit.
enum { UIAlertControllerStyleAlert, UIAlertActionStyleDefault, UIAlertActionStyleCancel };
@interface UISwitch : NSObject
@property BOOL isOn;
@end
@implementation UISwitch
@end
@interface BHTBundle : NSObject
@end
@implementation BHTBundle
+ (instancetype)sharedBundle { return [self new]; }
- (NSString *)localizedStringForKey:(NSString *)key { return key; }
@end
@interface UIAlertAction : NSObject
@property (copy) void (^handler)(UIAlertAction *);
@property (copy) NSString *label;
@end
@implementation UIAlertAction
+ (instancetype)actionWithTitle:(NSString *)title style:(NSInteger)style handler:(void (^)(UIAlertAction *))block {
    UIAlertAction *a=[self new]; a.handler=block; a.label=title; return a;
}
@end
@interface UIAlertController : NSObject
@property (strong) NSMutableArray<UIAlertAction *> *actions;
@property (copy) NSString *title;
@end
@implementation UIAlertController
+ (instancetype)alertControllerWithTitle:(NSString *)title message:(NSString *)message preferredStyle:(NSInteger)style {
    UIAlertController *c=[self new]; c.actions=[NSMutableArray array]; c.title=title; return c;
}
- (void)addAction:(UIAlertAction *)a { [self.actions addObject:a]; }
@end
static UIAlertController *dialog;
static int otherSwitches;
@interface TestBase : NSObject
@property (strong) UISwitch *toggle;
@end
@implementation TestBase
- (void)switchChanged:(UISwitch *)s { otherSwitches++; }
- (instancetype)tableView { return self; }
- (void)reloadData { self.toggle.isOn=[[NSUserDefaults standardUserDefaults] boolForKey:@"profile_date_style"]; }
- (void)presentViewController:(UIAlertController *)c animated:(BOOL)a completion:(id)completion { assert(!dialog); dialog=c; }
@end
@interface ProfilesSettingsViewController : TestBase
@end
void applySquareAvatarsSetting(void) {}
#include "ControllerMethods.inc"
static void choose(NSInteger index) {
    UIAlertAction *item=dialog.actions[index]; assert(item.handler);
    dialog=nil; item.handler(item);
}
int main(void) {
    @autoreleasepool {
        NSUserDefaults *defaults=[NSUserDefaults standardUserDefaults];
        NSString *key=@"profile_date_style";
        ProfilesSettingsViewController *vc=[ProfilesSettingsViewController new];
        UISwitch *s=[UISwitch new]; vc.toggle=s;
        objc_setAssociatedObject(s,@"prefKey",key,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [defaults setInteger:0 forKey:key];
        for (int d=0; d<4; d++) {
            for (int t=0; t<3; t++) {
                s.isOn=YES; [vc switchChanged:s];
                assert(dialog.actions.count==5 && [dialog.title isEqualToString:@"ACCOUNT_CREATION_DATE_FORMAT_TITLE"]);
                assert([defaults integerForKey:key]==0); choose(d);
                assert(dialog.actions.count==4 && [dialog.title isEqualToString:@"ACCOUNT_CREATION_DATE_TIME_FORMAT_TITLE"]);
                assert([defaults integerForKey:key]==0); choose(t);
                assert(!dialog && s.isOn && [defaults integerForKey:key]==1+d*3+t);
                s.isOn=NO; [vc switchChanged:s];
                assert(!dialog && [defaults integerForKey:key]==0);
            }
        }
        s.isOn=YES; [vc switchChanged:s]; choose(4); assert(!s.isOn && !dialog);
        s.isOn=YES; [vc switchChanged:s]; choose(0); choose(3); assert(!s.isOn && !dialog);
        assert(otherSwitches==0 && [defaults integerForKey:key]==0);
        objc_setAssociatedObject(s,@"prefKey",@"copy_profile_info",OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [vc switchChanged:s]; assert(otherSwitches==1 && !dialog);
        NSLog(@"Toggle tests passed: 12 selections, disable, both cancellations, parent switch");
    }
    return 0;
}
