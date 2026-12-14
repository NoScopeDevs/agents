#import "SCPasteboardWriter.h"

#if TARGET_OS_OSX
#import <AppKit/AppKit.h>
#else
#import <UIKit/UIKit.h>
#endif

@implementation SCPasteboardWriter

- (void)writeText:(NSString *)text expiresIn:(NSTimeInterval)seconds {
#if TARGET_OS_OSX
  NSPasteboard *pasteboard = [NSPasteboard generalPasteboard];
  [pasteboard clearContents];
  [pasteboard setString:text forType:NSPasteboardTypeString];
  dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(seconds * NSEC_PER_SEC)),
                 dispatch_get_main_queue(), ^{
                   [self clear];
                 });
#else
  NSDate *expiry = [NSDate dateWithTimeIntervalSinceNow:seconds];
  [[UIPasteboard generalPasteboard] setItems:@[ @{@"public.utf8-plain-text" : text} ]
                                     options:@{UIPasteboardOptionExpirationDate : expiry,
                                               UIPasteboardOptionLocalOnly : @YES}];
#endif
}

- (void)clear {
#if TARGET_OS_OSX
  [[NSPasteboard generalPasteboard] clearContents];
#else
  [UIPasteboard generalPasteboard].items = @[];
#endif
}

@end
