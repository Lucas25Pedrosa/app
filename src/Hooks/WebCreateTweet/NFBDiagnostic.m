#import "NFBDiagnostic.h"
#import <UIKit/UIKit.h>
#import <SystemConfiguration/SystemConfiguration.h>
#import <netinet/in.h>

static NSInteger NFBDiagReachability(void) {
    struct sockaddr_in address = {0};
    address.sin_len = sizeof(address);
    address.sin_family = AF_INET;
    SCNetworkReachabilityRef ref = SCNetworkReachabilityCreateWithAddress(NULL, (const struct sockaddr *)&address);
    if (!ref) return -1;
    SCNetworkReachabilityFlags flags = 0;
    BOOL ok = SCNetworkReachabilityGetFlags(ref, &flags);
    CFRelease(ref);
    return ok ? (NSInteger)flags : -1;
}

NSInteger NFBDiagPostRoute(NSURLRequest *request) {
    NSURL *url = request.URL;
    if (![url.path hasSuffix:@"/CreateTweet"] && ![url.path hasSuffix:@"/CreateNoteTweet"]) return 0;
    NSString *host = url.host.lowercaseString;
    if ([host isEqualToString:@"api.twitter.com"]) return 1;
    if ([host isEqualToString:@"x.com"]) return 2;
    return 3;
}

// Only fixed event labels, numeric statuses, time and route flags are written.
// No request/response content, URL, headers, account identifiers, IPs or cookies.
void NFBDiagEvent(NSString *event, NSInteger value) {
    @autoreleasepool {
        static NSObject *lock;
        static NSString *runID;
        static NSString *path;
        static NSISO8601DateFormatter *formatter;
        static dispatch_once_t once;
        dispatch_once(&once, ^{
            lock = [NSObject new];
            runID = NSUUID.UUID.UUIDString;
            formatter = [NSISO8601DateFormatter new];
            formatter.formatOptions = NSISO8601DateFormatWithInternetDateTime | NSISO8601DateFormatWithFractionalSeconds;
            NSString *documents = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
            path = [documents stringByAppendingPathComponent:@"NFB-Diagnostics-7.4.2.2.log"];
            if (path.length) {
                NSFileManager *fm = NSFileManager.defaultManager;
                [fm createDirectoryAtPath:documents withIntermediateDirectories:YES attributes:nil error:NULL];
                NSDictionary *attributes = [fm attributesOfItemAtPath:path error:NULL];
                if ([attributes[NSFileSize] unsignedLongLongValue] > 1024 * 1024) {
                    [fm moveItemAtPath:path toPath:[documents stringByAppendingPathComponent:[NSString stringWithFormat:@"NFB-Diagnostics-%@.log", runID]] error:NULL];
                }
                if (![fm fileExistsAtPath:path]) [fm createFileAtPath:path contents:nil attributes:nil];
            }
        });
        if (!path.length) return;
        @synchronized (lock) {
            @try {
                NSString *line = [NSString stringWithFormat:@"%@ run=%@ uptime=%.3f main=%d event=%@ value=%ld route_flags=%ld\n",
                    [formatter stringFromDate:NSDate.date], runID, NSProcessInfo.processInfo.systemUptime,
                    (int)NSThread.isMainThread, event, (long)value, (long)NFBDiagReachability()];
                NSFileHandle *file = [NSFileHandle fileHandleForWritingAtPath:path];
                [file seekToEndOfFile];
                [file writeData:[line dataUsingEncoding:NSUTF8StringEncoding]];
                [file closeFile];
            } @catch (__unused NSException *exception) {}
        }
    }
}

void NFBDiagError(NSString *event, NSError *error) {
    NFBDiagEvent(event, error ? error.code : 0);
    NFBDiagEvent(@"error_domain_class", [error.domain isEqualToString:NSURLErrorDomain] ? 1 : ([error.domain isEqualToString:@"WKErrorDomain"] ? 2 : (error ? 3 : 0)));
}

__attribute__((constructor)) static void NFBDiagnosticsStart(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        NFBDiagEvent(@"process_start", 7422);
        NSNotificationCenter *nc = NSNotificationCenter.defaultCenter;
        [nc addObserverForName:UIApplicationDidBecomeActiveNotification object:nil queue:nil usingBlock:^(__unused NSNotification *note) {
            NFBDiagEvent(@"did_become_active", 0);
        }];
        [nc addObserverForName:UIApplicationDidEnterBackgroundNotification object:nil queue:nil usingBlock:^(__unused NSNotification *note) {
            NFBDiagEvent(@"did_enter_background", 0);
        }];
        [nc addObserverForName:UIApplicationWillEnterForegroundNotification object:nil queue:nil usingBlock:^(__unused NSNotification *note) {
            NFBDiagEvent(@"will_enter_foreground", 0);
        }];
    });
}
