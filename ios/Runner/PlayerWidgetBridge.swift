import Flutter
import Foundation

@MainActor
final class PlayerWidgetBridge {
    static let shared = PlayerWidgetBridge()
    private var channel: FlutterMethodChannel?
    private let requests = FlutterRequests()

    func attach(_ messenger: FlutterBinaryMessenger) {
        let channel = FlutterMethodChannel(name: "com.zarz.mornye/player_widget", binaryMessenger: messenger)
        self.channel = channel
        // This sideload build has no widget extension or App Group entitlement.
        channel.setMethodCallHandler { [weak self] call, result in
            switch call.method {
            case "getInstalledWidgetCount":
                result(0)
            case "ready":
                result(nil)
                self?.requests.open(channel)
            case "update":
                result(nil)
            default:
                result(FlutterMethodNotImplemented)
            }
        }
    }

    func perform(_ command: String) async -> Bool {
        guard ["play", "pause", "toggle", "previous", "next", "open"].contains(command) else { return false }
        return await requests.send("command", command)
    }
}
