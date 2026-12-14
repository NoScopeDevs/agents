import CoreMotion
import Flutter
import UIKit

public class StepCounterPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    let messenger = registrar.messenger()
    let pedometer = CMPedometer()
    StepCounterApiSetup.setUp(binaryMessenger: messenger, api: StepCounterApiImpl(pedometer: pedometer))

    let eventChannel = FlutterEventChannel(
      name: "dev.example/step_counter/steps",
      binaryMessenger: messenger
    )
    eventChannel.setStreamHandler(StepsStreamHandler(pedometer: pedometer))
  }
}

class StepCounterApiImpl: StepCounterApi {
  private let pedometer: CMPedometer
  private var cachedToday: Int64 = 0

  init(pedometer: CMPedometer) {
    self.pedometer = pedometer
  }

  func isAvailable() throws -> Bool {
    CMPedometer.isStepCountingAvailable()
  }

  func getStepsToday() throws -> Int64 {
    cachedToday
  }
}

class StepsStreamHandler: NSObject, FlutterStreamHandler {
  private let pedometer: CMPedometer

  init(pedometer: CMPedometer) {
    self.pedometer = pedometer
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink)
    -> FlutterError?
  {
    guard CMPedometer.isStepCountingAvailable() else {
      events(["type": "error", "message": "Step counting unavailable"])
      return nil
    }
    pedometer.startUpdates(from: Date()) { data, error in
      DispatchQueue.main.async {
        if let error = error {
          events(["type": "error", "message": error.localizedDescription])
        } else if let data = data {
          events(["type": "steps", "count": data.numberOfSteps.intValue])
        }
      }
    }
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    pedometer.stopUpdates()
    return nil
  }
}
