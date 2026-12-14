import CoreLocation
import Foundation

final class BeaconScanner: NSObject, CLLocationManagerDelegate {
  private let manager = CLLocationManager()
  private var onUpdate: (([Beacon]) -> Void)?

  private lazy var regions: [String: String] = {
    let bundle = Bundle(for: BeaconScanner.self)
    guard
      let url = bundle.url(forResource: "regions", withExtension: "json"),
      let data = try? Data(contentsOf: url),
      let decoded = try? JSONDecoder().decode([String: String].self, from: data)
    else { return [:] }
    return decoded
  }()

  func start(regionId: String, onUpdate: @escaping ([Beacon]) -> Void) {
    guard let uuidString = regions[regionId], let uuid = UUID(uuidString: uuidString) else {
      onUpdate([])
      return
    }
    self.onUpdate = onUpdate
    manager.delegate = self
    manager.startRangingBeacons(satisfying: CLBeaconIdentityConstraint(uuid: uuid))
  }

  func stop() {
    manager.delegate = nil
    onUpdate = nil
  }

  func locationManager(
    _ manager: CLLocationManager,
    didRange beacons: [CLBeacon],
    satisfying constraint: CLBeaconIdentityConstraint
  ) {
    onUpdate?(beacons.map { Beacon(id: $0.uuid.uuidString, distanceMeters: $0.accuracy) })
  }
}
