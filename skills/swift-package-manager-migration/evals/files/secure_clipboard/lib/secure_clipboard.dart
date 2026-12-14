import 'package:flutter/services.dart';

class SecureClipboard {
  static const _channel = MethodChannel('secure_clipboard');

  Future<void> copy(String text, {Duration expiresIn = const Duration(seconds: 60)}) {
    return _channel.invokeMethod<void>('copy', {
      'text': text,
      'expiresInSeconds': expiresIn.inSeconds,
    });
  }

  Future<void> clear() => _channel.invokeMethod<void>('clear');
}
