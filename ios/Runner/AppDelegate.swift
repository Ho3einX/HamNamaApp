import Flutter
import MachO
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "HampardehSecurityPlugin") {
      SecurityPlugin.register(with: registrar)
    }
  }
}

/// Method channel `ir.hampardeh/security` + event channel `ir.hampardeh/capture`.
///
/// iOS offers no API to block screenshots or recordings. What is possible: detect recording / AirPlay mirroring
/// (`UIScreen.isCaptured`) and hide protected content while it is active, and observe screenshot notifications.
/// Integrity checks are best-effort risk signals (see docs/SECURITY.md); none of them alone blocks the user.
final class SecurityPlugin: NSObject, FlutterPlugin, FlutterStreamHandler {
  private var sink: FlutterEventSink?

  static func register(with registrar: FlutterPluginRegistrar) {
    let instance = SecurityPlugin()
    let channel = FlutterMethodChannel(name: "ir.hampardeh/security", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(instance, channel: channel)
    let events = FlutterEventChannel(name: "ir.hampardeh/capture", binaryMessenger: registrar.messenger())
    events.setStreamHandler(instance)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "assess":
      DispatchQueue.global(qos: .utility).async {
        let r = SecurityChecks.assess()
        DispatchQueue.main.async { result(r) }
      }
    case "setSecure":
      result(nil) // no system API on iOS; capture state is reported through the event channel instead
    case "isCaptured":
      result(SecurityPlugin.captured())
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  static func captured() -> Bool {
    if #available(iOS 17.0, *) {
      for scene in UIApplication.shared.connectedScenes {
        if let ws = scene as? UIWindowScene, ws.traitCollection.sceneCaptureState == .active { return true }
      }
      return false
    }
    return UIScreen.main.isCaptured
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    sink = events
    NotificationCenter.default.addObserver(self, selector: #selector(changed), name: UIScreen.capturedDidChangeNotification, object: nil)
    events(SecurityPlugin.captured())
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    NotificationCenter.default.removeObserver(self)
    sink = nil
    return nil
  }

  @objc private func changed() {
    sink?(SecurityPlugin.captured())
  }
}

enum SecurityChecks {
  static func assess() -> [String: Any] {
    var signals: [String] = []
    if jailbroken() { signals.append("jailbreak") }
    if debuggerAttached() { signals.append("debugger") }
    if instrumentationLoaded() { signals.append("frida") }
    #if targetEnvironment(simulator)
      signals.append("emulator")
    #endif
    let sigOk = !bundleTampered()
    if !sigOk { signals.append("tampered_signature") }
    return ["signals": signals, "signatureOk": sigOk]
  }

  private static func jailbroken() -> Bool {
    #if targetEnvironment(simulator)
      return false
    #else
      let paths = [
        "/Applications/Cydia.app", "/Applications/Sileo.app", "/var/jb", "/Library/MobileSubstrate/MobileSubstrate.dylib",
        "/bin/bash", "/usr/sbin/sshd", "/etc/apt", "/private/var/lib/apt/", "/usr/bin/ssh", "/var/binpack",
      ]
      if paths.contains(where: { FileManager.default.fileExists(atPath: $0) }) { return true }
      // sandbox escape test: a normal app cannot write outside its container
      let probe = "/private/hampardeh_jb_probe.txt"
      if (try? "x".write(toFile: probe, atomically: true, encoding: .utf8)) != nil {
        try? FileManager.default.removeItem(atPath: probe)
        return true
      }
      return false
    #endif
  }

  private static func debuggerAttached() -> Bool {
    var info = kinfo_proc()
    var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()]
    var size = MemoryLayout<kinfo_proc>.stride
    let r = sysctl(&mib, UInt32(mib.count), &info, &size, nil, 0)
    return r == 0 && (info.kp_proc.p_flag & P_TRACED) != 0
  }

  private static func instrumentationLoaded() -> Bool {
    let needles = ["frida", "fridagadget", "libcycript", "substrate", "substitute", "tweakinject", "libhooker", "ellekit"]
    for i in 0..<_dyld_image_count() {
      guard let c = _dyld_get_image_name(i) else { continue }
      let name = String(cString: c).lowercased()
      if needles.contains(where: { name.contains($0) }) { return true }
    }
    // frida-server default port on localhost
    return portOpen(27042)
  }

  private static func portOpen(_ port: UInt16) -> Bool {
    let s = socket(AF_INET, SOCK_STREAM, 0)
    guard s >= 0 else { return false }
    defer { close(s) }
    var addr = sockaddr_in()
    addr.sin_family = sa_family_t(AF_INET)
    addr.sin_port = port.bigEndian
    addr.sin_addr.s_addr = inet_addr("127.0.0.1")
    let r = withUnsafePointer(to: &addr) {
      $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { connect(s, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) }
    }
    return r == 0
  }

  /// Re-signed / side-loaded builds usually lose the App Store receipt and gain an embedded provisioning profile.
  private static func bundleTampered() -> Bool {
    #if DEBUG
      return false
    #else
      let hasProfile = Bundle.main.path(forResource: "embedded", ofType: "mobileprovision") != nil
      let isTestFlight = Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt"
      return hasProfile && !isTestFlight && Bundle.main.bundleIdentifier != "ir.hampardeh.hampardeh"
    #endif
  }
}
