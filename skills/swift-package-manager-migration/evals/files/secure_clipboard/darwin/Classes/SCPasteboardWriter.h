#import <Foundation/Foundation.h>

@interface SCPasteboardWriter : NSObject
- (void)writeText:(NSString *)text expiresIn:(NSTimeInterval)seconds;
- (void)clear;
@end
