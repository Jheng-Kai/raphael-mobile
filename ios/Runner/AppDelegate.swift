import Flutter
import Network
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let monitor = NWPathMonitor()
  private let privacyCover = UIView()
  private var watching = false

  @objc private func hidePicture(_ note: Notification) {
    guard watching, let scene = note.object as? UIWindowScene, let window = scene.keyWindow else { return }
    privacyCover.backgroundColor = .black
    privacyCover.frame = window.bounds
    privacyCover.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    window.addSubview(privacyCover)
  }

  @objc private func revealPage(_: Notification) {
    privacyCover.removeFromSuperview()
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(
      name: "raphael/phone", binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    let notifications = NotificationCenter.default
    notifications.addObserver(
      self, selector: #selector(hidePicture(_:)), name: UIScene.willDeactivateNotification, object: nil
    )
    notifications.addObserver(
      self, selector: #selector(revealPage(_:)), name: UIScene.didActivateNotification, object: nil
    )
    channel.setMethodCallHandler { [weak self] call, reply in
      if call.method == "protectPicture" {
        self?.watching = call.arguments as? Bool == true
        reply(nil)
        return
      }
      if call.method == "zones" {
        reply(TimeZone.knownTimeZoneIdentifiers)
        return
      }
      if call.method == "timeZone" {
        reply(TimeZone.current.identifier)
        return
      }
      guard call.method == "directory" else {
        reply(FlutterMethodNotImplemented)
        return
      }
      do {
        let files = FileManager.default
        let support = try files.url(
          for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true
        )
        var directory = support.appendingPathComponent("Phone", isDirectory: true)
        try files.createDirectory(at: directory, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try directory.setResourceValues(values)
        reply(directory.path)
      } catch {
        reply(FlutterError(code: "directory", message: nil, details: nil))
      }
    }
    monitor.pathUpdateHandler = { _ in
      DispatchQueue.main.async { channel.invokeMethod("network", arguments: nil) }
    }
    monitor.start(queue: DispatchQueue(label: "raphael.network"))
  }
}
