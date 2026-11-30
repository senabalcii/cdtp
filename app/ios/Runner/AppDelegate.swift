import AVFoundation
import Flutter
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
    // Free storage and app settings for the camera flow (MD-6).
    do {
      let channel = FlutterMethodChannel(
        name: "edu.yildiz.cdtp/device",
        binaryMessenger: engineBridge.applicationRegistrar.messenger())
      channel.setMethodCallHandler { call, result in
        switch call.method {
        case "freeBytes":
          let url = URL(fileURLWithPath: NSHomeDirectory())
          let values = try? url.resourceValues(
            forKeys: [.volumeAvailableCapacityForImportantUsageKey])
          if let bytes = values?.volumeAvailableCapacityForImportantUsage {
            result(NSNumber(value: bytes))
          } else {
            result(nil)
          }
        case "horizontalFovDeg":
          if let device = AVCaptureDevice.default(
            .builtInWideAngleCamera, for: .video, position: .back) {
            result(NSNumber(value: Double(device.activeFormat.videoFieldOfView)))
          } else {
            result(nil)
          }
        case "openAppSettings":
          if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
          }
          result(nil)
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }
  }
}
