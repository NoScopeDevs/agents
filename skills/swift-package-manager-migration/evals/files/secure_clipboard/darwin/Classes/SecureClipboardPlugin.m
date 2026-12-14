#import "SecureClipboardPlugin.h"
#import "SCPasteboardWriter.h"

@implementation SecureClipboardPlugin {
  SCPasteboardWriter *_writer;
}

+ (void)registerWithRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar {
#if TARGET_OS_OSX
  NSObject<FlutterBinaryMessenger> *messenger = registrar.messenger;
#else
  NSObject<FlutterBinaryMessenger> *messenger = [registrar messenger];
#endif
  FlutterMethodChannel *channel =
      [FlutterMethodChannel methodChannelWithName:@"secure_clipboard"
                                  binaryMessenger:messenger];
  SecureClipboardPlugin *instance = [[SecureClipboardPlugin alloc] init];
  [registrar addMethodCallDelegate:instance channel:channel];
}

- (instancetype)init {
  self = [super init];
  if (self) {
    _writer = [[SCPasteboardWriter alloc] init];
  }
  return self;
}

- (void)handleMethodCall:(FlutterMethodCall *)call result:(FlutterResult)result {
  if ([@"copy" isEqualToString:call.method]) {
    NSString *text = call.arguments[@"text"];
    NSNumber *seconds = call.arguments[@"expiresInSeconds"];
    [_writer writeText:text expiresIn:seconds.doubleValue];
    result(nil);
  } else if ([@"clear" isEqualToString:call.method]) {
    [_writer clear];
    result(nil);
  } else {
    result(FlutterMethodNotImplemented);
  }
}

@end
