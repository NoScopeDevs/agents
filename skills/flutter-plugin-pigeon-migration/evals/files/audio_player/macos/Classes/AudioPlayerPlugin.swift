import AVFoundation
import FlutterMacOS

public class AudioPlayerPlugin: NSObject, FlutterPlugin {
  private let messenger: FlutterBinaryMessenger
  private var players: [String: Player] = [:]

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
  }

  public static func register(with registrar: FlutterPluginRegistrar) {
    let messenger = registrar.messenger
    let channel = FlutterMethodChannel(name: "dev.example/audio_player", binaryMessenger: messenger)
    let instance = AudioPlayerPlugin(messenger: messenger)
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "create":
      let id = UUID().uuidString
      players[id] = Player(id: id, messenger: messenger) { [weak self] in
        self?.players.removeValue(forKey: id)
      }
      result(id)
    default:
      result(FlutterMethodNotImplemented)
    }
  }
}

class Player {
  private let channel: FlutterMethodChannel
  private let player = AVPlayer()
  private let onDisposed: () -> Void
  private var endObserver: NSObjectProtocol?

  init(id: String, messenger: FlutterBinaryMessenger, onDisposed: @escaping () -> Void) {
    channel = FlutterMethodChannel(name: "dev.example/audio_player/\(id)", binaryMessenger: messenger)
    self.onDisposed = onDisposed
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result: result)
    }
  }

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any]
    switch call.method {
    case "load":
      guard let raw = args?["url"] as? String, let url = URL(string: raw), !raw.isEmpty else {
        result(FlutterError(code: "INVALID_URL", message: "url must not be empty", details: nil))
        return
      }
      let item = AVPlayerItem(url: url)
      player.replaceCurrentItem(with: item)
      endObserver = NotificationCenter.default.addObserver(
        forName: .AVPlayerItemDidPlayToEndTime, object: item, queue: .main
      ) { [weak self] _ in
        self?.channel.invokeMethod("onCompleted", arguments: nil)
      }
      result(nil)
    case "play":
      player.play()
      result(nil)
    case "pause":
      player.pause()
      result(nil)
    case "seek":
      let positionMs = args?["positionMs"] as? Int ?? 0
      player.seek(to: CMTime(value: CMTimeValue(positionMs), timescale: 1000))
      result(nil)
    case "getPosition":
      result(Int(player.currentTime().seconds * 1000))
    case "dispose":
      if let endObserver { NotificationCenter.default.removeObserver(endObserver) }
      player.pause()
      channel.setMethodCallHandler(nil)
      onDisposed()
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }
}
