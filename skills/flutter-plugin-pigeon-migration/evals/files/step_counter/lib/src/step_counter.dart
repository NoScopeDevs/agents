import 'package:flutter/services.dart';

import 'messages.g.dart';

class StepCounter {
  StepCounter();

  final StepCounterApi _api = StepCounterApi();
  final EventChannel _stepsChannel = const EventChannel(
    'dev.example/step_counter/steps',
  );

  Future<bool> isAvailable() => _api.isAvailable();

  Future<int> getStepsToday() => _api.getStepsToday();

  /// Emits the running step count since listening started.
  ///
  /// Sensor failures arrive as stream errors.
  Stream<int> get stepCounts {
    return _stepsChannel.receiveBroadcastStream().map((dynamic event) {
      final map = event as Map<Object?, Object?>;
      switch (map['type']) {
        case 'steps':
          return map['count']! as int;
        case 'error':
          throw StateError(map['message']! as String);
        default:
          throw StateError('Unknown step event: $map');
      }
    });
  }
}
