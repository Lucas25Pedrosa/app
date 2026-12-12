#import <Foundation/Foundation.h>
void NFBDiagEvent(NSString *event, NSInteger value);
void NFBDiagError(NSString *event, NSError *error);
// 0 = not a post or absent; 1 = native host; 2 = web host; 3 = other host.
NSInteger NFBDiagPostRoute(NSURLRequest *request);
