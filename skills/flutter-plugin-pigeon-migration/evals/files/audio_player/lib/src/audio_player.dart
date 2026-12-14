import 'dart:async';

import 'package:flutter/services.dart';

const MethodChannel _globalChannel = MethodChannel('dev.example/audio_player');

class AudioPlayerException implements Exception {
  const AudioPlayerException(this.code, this.message);

  final String code;
  final String? message;
}

/// One independent native player. Create as many as you need.
class AudioPlayer {
  AudioPlayer._(this.id)
      : _channel = MethodChannel('dev.example/audio_player/$id') {
    _channel.setMethodCallHandler(_handleNativeCall);
  }

  static Future<AudioPlayer> create() async {
    final id = await _globalChannel.invokeMethod<String>('create');
    return AudioPlayer._(id!);
  }

  final String id;
  final MethodChannel _channel;
  final StreamController<void> _completed = StreamController<void>.broadcast();
  final StreamController<AudioPlayerException> _errors =
      StreamController<AudioPlayerException>.broadcast();

  Stream<void> get onCompleted => _completed.stream;

  Stream<AudioPlayerException> get onError => _errors.stream;

  Future<void> load(String url) =>
      _channel.invokeMethod<void>('load', {'url': url});

  Future<void> play() => _channel.invokeMethod<void>('play');

  Future<void> pause() => _channel.invokeMethod<void>('pause');

  Future<void> seek(Duration position) => _channel.invokeMethod<void>('seek', {
        'positionMs': position.inMilliseconds,
      });

  Future<Duration> get position async {
    final ms = await _channel.invokeMethod<int>('getPosition');
    return Duration(milliseconds: ms!);
  }

  Future<void> dispose() async {
    await _channel.invokeMethod<void>('dispose');
    _channel.setMethodCallHandler(null);
    await _completed.close();
    await _errors.close();
  }

  Future<void> _handleNativeCall(MethodCall call) async {
    switch (call.method) {
      case 'onCompleted':
        _completed.add(null);
      case 'onError':
        final args = call.arguments as Map<Object?, Object?>;
        _errors.add(
          AudioPlayerException(
            args['code']! as String,
            args['message'] as String?,
          ),
        );
    }
  }
}
