import 'src/messages.g.dart';

class GeoBeacon {
  GeoBeacon({BeaconHostApi? api}) : _api = api ?? BeaconHostApi();

  final BeaconHostApi _api;

  Future<List<Beacon>> scan(String regionId) => _api.scan(regionId);

  Future<void> stop() => _api.stop();
}
