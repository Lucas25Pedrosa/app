#import <Foundation/Foundation.h>
#import "Hooks/Profile/AccountCreationDate.h"
#import "Core/BHTSettings.h"
#include <assert.h>

static BOOL parent;
static NSInteger selection;
@implementation BHTSettings
+ (BOOL)boolForKey:(NSString*)key {
    assert([key isEqualToString:@"copy_profile_info"]);
    return parent;
}
+ (NSInteger)integerForKey:(NSString*)key {
    assert([key isEqualToString:@"profile_date_style"]);
    return selection;
}
@end

int main(void) {
    @autoreleasepool {
        for (NSInteger d = 0; d <= NFBDefaultDateFormat; d++) {
            for (NSInteger t = 0; t < NFBTimeFormats; t++) {
                NFBSaveProfileDateFormats(d, t);
                selection = [[NSUserDefaults standardUserDefaults] integerForKey:@"profile_date_style"];
                parent = NO;
                assert(NFBProfileDateStyle() == 0);
                parent = YES;
                NSInteger s = NFBProfileDateStyle();
                assert(NFBProfileDateFormatForStyle(s) == d);
                assert(NFBProfileTimeFormatForStyle(s) == t);
            }
        }
    }
    return 0;
}
