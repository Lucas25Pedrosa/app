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
        [NSTimeZone setDefaultTimeZone:[NSTimeZone timeZoneWithName:@"America/Fortaleza"]];
        NSCalendar* calendar = [[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian];
        calendar.timeZone = [NSTimeZone localTimeZone];
        NSDate* date = [calendar dateWithEra:1 year:2026 month:12 day:16 hour:14 minute:35 second:0 nanosecond:0];
        NSString* localized = [NSDateFormatter localizedStringFromDate:date
                                                            dateStyle:NSDateFormatterLongStyle
                                                            timeStyle:NSDateFormatterNoStyle];
        NSArray* dates = @[@"16/12/2026", @"12/16/2026", @"2026-12-16", localized];
        NSArray* times = @[@"", @" 14:35", @" 2:35 PM"];
        for (selection = 1; selection <= 12; selection++) {
            parent = NO;
            assert(NFBProfileDateStyle() == 0);
            parent = YES;
            assert(NFBProfileDateStyle() == selection);
            NSString* expected = [dates[(selection - 1) / 3] stringByAppendingString:times[(selection - 1) % 3]];
            NSString* result = NFBFormatAccountCreationDate(date, NFBProfileDateStyle());
            NSLog(@"%ld: %@ / %@", (long)selection, result, expected);
            assert([expected isEqualToString:result]);
        }
        for (NSNumber* value in @[@(-1), @0, @13]) {
            selection = value.integerValue;
            assert(NFBProfileDateStyle() == 0);
            assert(!NFBFormatAccountCreationDate(date, selection));
        }
        assert(!NFBFormatAccountCreationDate(nil, 1));
        NSDate* midnight = [calendar dateWithEra:1 year:2026 month:12 day:16 hour:0 minute:1 second:0 nanosecond:0];
        assert([NFBFormatAccountCreationDate(midnight, 3) isEqualToString:@"16/12/2026 12:01 AM"]);
        NSLog(@"All 12 formats, parent, invalid settings and midnight passed");
    }
    return 0;
}
