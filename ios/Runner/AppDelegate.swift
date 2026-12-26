import CoreMotion
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  private let shakeHandler = ShakeStreamHandler()
  private let deepLinkHandler = DeepLinkStreamHandler()

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)

    if let url = launchOptions?[.url] as? URL, url.scheme == "credify" {
      deepLinkHandler.initialLink = url.absoluteString
    }

    if let controller = window?.rootViewController as? FlutterViewController {
      let messenger = controller.binaryMessenger

      FlutterEventChannel(name: "app.credify.credify/shake", binaryMessenger: messenger)
        .setStreamHandler(shakeHandler)

      FlutterMethodChannel(name: "app.credify.credify/deeplink", binaryMessenger: messenger)
        .setMethodCallHandler { [weak self] call, result in
          if call.method == "getInitialLink" {
            let link = self?.deepLinkHandler.initialLink
            self?.deepLinkHandler.initialLink = nil
            result(link)
          } else {
            result(FlutterMethodNotImplemented)
          }
        }

      FlutterEventChannel(name: "app.credify.credify/deeplink_events", binaryMessenger: messenger)
        .setStreamHandler(deepLinkHandler)
    }

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  override func application(
    _ app: UIApplication,
    open url: URL,
    options: [UIApplication.OpenURLOptionsKey: Any] = [:]
  ) -> Bool {
    if url.scheme == "credify" {
      deepLinkHandler.emit(url.absoluteString)
      return true
    }
    return super.application(app, open: url, options: options)
  }

  override func applicationWillResignActive(_ application: UIApplication) {
    shakeHandler.pause()
    super.applicationWillResignActive(application)
  }

  override func applicationDidBecomeActive(_ application: UIApplication) {
    super.applicationDidBecomeActive(application)
    shakeHandler.resumeIfNeeded()
  }
}

private final class ShakeStreamHandler: NSObject, FlutterStreamHandler {
  private let motionManager = CMMotionManager()
  private var sink: FlutterEventSink?
  private var lastPeakTime: TimeInterval = 0
  private var peakCount: Int = 0
  private var lastTriggerTime: TimeInterval = 0

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    sink = events
    startUpdates()
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    sink = nil
    motionManager.stopAccelerometerUpdates()
    return nil
  }

  func pause() {
    motionManager.stopAccelerometerUpdates()
  }

  func resumeIfNeeded() {
    if sink != nil {
      startUpdates()
    }
  }

  private func startUpdates() {
    guard motionManager.isAccelerometerAvailable else { return }
    motionManager.accelerometerUpdateInterval = 1.0 / 30.0
    motionManager.startAccelerometerUpdates(to: .main) { [weak self] data, _ in
      guard let self = self, let accel = data?.acceleration else { return }
      let gForce = sqrt(accel.x * accel.x + accel.y * accel.y + accel.z * accel.z)
      if gForce < 2.35 { return }

      let now = Date().timeIntervalSince1970
      if now - self.lastTriggerTime < 1.8 { return }
      if now - self.lastPeakTime > 0.65 {
        self.peakCount = 0
      }
      self.lastPeakTime = now
      self.peakCount += 1
      if self.peakCount >= 2 {
        self.peakCount = 0
        self.lastTriggerTime = now
        self.sink?(true)
      }
    }
  }
}

private final class DeepLinkStreamHandler: NSObject, FlutterStreamHandler {
  var initialLink: String?
  private var sink: FlutterEventSink?

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    sink = events
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    sink = nil
    return nil
  }

  func emit(_ link: String) {
    if let sink = sink {
      sink(link)
    } else {
      initialLink = link
    }
  }
}
