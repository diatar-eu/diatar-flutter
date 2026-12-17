import Cocoa
import FlutterMacOS
import ServiceManagement

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)
    registerAutostartChannel(with: flutterViewController.engine.binaryMessenger)

    super.awakeFromNib()
  }
}

private func registerAutostartChannel(with messenger: FlutterBinaryMessenger) {
  FlutterMethodChannel(name: "diatar/autostart", binaryMessenger: messenger)
    .setMethodCallHandler { call, result in
      guard #available(macOS 13, *) else {
        result("unavailable")
        return
      }
      let service = SMAppService.mainApp
      switch call.method {
      case "getStatus":
        break
      case "setEnabled":
        guard let enabled = call.arguments as? Bool else {
          result(FlutterError(code: "invalid_autostart_argument", message: nil, details: nil))
          return
        }
        do {
          if enabled && service.status == .notRegistered {
            try service.register()
          } else if !enabled && (service.status == .enabled || service.status == .requiresApproval) {
            try service.unregister()
          }
        } catch {
          if !enabled || service.status != .requiresApproval {
            result(FlutterError(code: "autostart_failed", message: error.localizedDescription, details: nil))
            return
          }
        }
      default:
        result(FlutterMethodNotImplemented)
        return
      }
      switch service.status {
      case .enabled: result("enabled")
      case .requiresApproval: result("requiresApproval")
      case .notRegistered: result("disabled")
      case .notFound: result("unavailable")
      @unknown default: result("unavailable")
      }
    }
}
