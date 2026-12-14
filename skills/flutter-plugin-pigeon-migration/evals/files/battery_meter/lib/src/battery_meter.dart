import 'package:flutter/services.dart';

import 'battery_info.dart';

const String _channelName = 'dev.example/battery_meter';

class BatteryMeter {
  BatteryMeter();

  final MethodChannel _channel = const MethodChannel(_channelName);

  Future<int> getBatteryLevel() async {
    final level = await _channel.invokeMethod<int>('getBatteryLevel');
    return level!;
  }

  Future<BatteryInfo> getBatteryInfo() async {
    final map = await _channel.invokeMethod<Map<Object?, Object?>>(
      'getBatteryInfo',
    );
    return BatteryInfo.fromMap(map!);
  }

  Future<void> setLowPowerThreshold(int percent) {
    return _channel.invokeMethod<void>('setLowPowerThreshold', {
      'percent': percent,
    });
  }

  /// Samples the battery for [duration] and returns the drain in percent per hour.
  Future<double> measureDrain(Duration duration) async {
    final drain = await _channel.invokeMethod<double>('measureDrain', {
      'durationMs': duration.inMilliseconds,
    });
    return drain!;
  }
}
