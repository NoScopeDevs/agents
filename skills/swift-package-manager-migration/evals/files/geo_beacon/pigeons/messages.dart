import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/messages.g.dart',
    swiftOut: 'ios/Classes/messages.g.swift',
  ),
)
class Beacon {
  Beacon({required this.id, required this.distanceMeters});

  String id;
  double distanceMeters;
}

@HostApi()
abstract class BeaconHostApi {
  @async
  List<Beacon> scan(String regionId);

  void stop();
}
