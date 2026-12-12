import Flutter
import UIKit

public class GeoBeaconPlugin: NSObject, FlutterPlugin, BeaconHostApi {
  private let scanner = BeaconScanner()

  public static func register(with registrar: FlutterPluginRegistrar) {
    let instance = GeoBeaconPlugin()
    BeaconHostApiSetup.setUp(binaryMessenger: registrar.messenger(), api: instance)
  }

  func scan(regionId: String, completion: @escaping (Result<[Beacon], Error>) -> Void) {
    scanner.start(regionId: regionId) { beacons in
      completion(.success(beacons))
    }
  }

  func stop() throws {
    scanner.stop()
  }
}
