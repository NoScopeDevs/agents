import Flutter
import UIKit

public class BatteryMeterPlugin: NSObject, FlutterPlugin {
  private var lowPowerThreshold = 20

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "dev.example/battery_meter",
      binaryMessenger: registrar.messenger()
    )
    let instance = BatteryMeterPlugin()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    UIDevice.current.isBatteryMonitoringEnabled = true
    switch call.method {
    case "getBatteryLevel":
      guard let level = readLevel() else {
        result(FlutterError(code: "UNAVAILABLE", message: "Battery level unavailable", details: nil))
        return
      }
      result(level)
    case "getBatteryInfo":
      guard let level = readLevel() else {
        result(FlutterError(code: "UNAVAILABLE", message: "Battery level unavailable", details: nil))
        return
      }
      let state: String
      switch UIDevice.current.batteryState {
      case .charging: state = "charging"
      case .unplugged: state = "discharging"
      case .full: state = "full"
      default: state = "unknown"
      }
      result(["level": level, "state": state, "temperature": nil] as [String: Any?])
    case "setLowPowerThreshold":
      guard let args = call.arguments as? [String: Any],
        let percent = args["percent"] as? Int, (0...100).contains(percent)
      else {
        result(FlutterError(code: "INVALID_ARGUMENT", message: "percent must be between 0 and 100", details: nil))
        return
      }
      lowPowerThreshold = percent
      result(nil)
    case "measureDrain":
      let args = call.arguments as? [String: Any]
      let durationMs = args?["durationMs"] as? Int ?? 0
      guard let start = readLevel() else {
        result(FlutterError(code: "UNAVAILABLE", message: "Battery level unavailable", details: nil))
        return
      }
      DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(durationMs)) {
        let drained = start - (self.readLevel() ?? start)
        result(Double(drained) * 3_600_000.0 / Double(durationMs))
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func readLevel() -> Int? {
    let level = UIDevice.current.batteryLevel
    return level < 0 ? nil : Int(level * 100)
  }
}
