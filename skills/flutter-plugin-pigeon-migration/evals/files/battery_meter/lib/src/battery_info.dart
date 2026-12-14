enum BatteryState { unknown, charging, discharging, full }

class BatteryInfo {
  const BatteryInfo({
    required this.level,
    required this.state,
    this.temperatureCelsius,
  });

  factory BatteryInfo.fromMap(Map<Object?, Object?> map) {
    return BatteryInfo(
      level: map['level']! as int,
      state: BatteryState.values.byName(map['state']! as String),
      temperatureCelsius: map['temperature'] as double?,
    );
  }

  final int level;
  final BatteryState state;
  final double? temperatureCelsius;
}
