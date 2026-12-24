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
    // ID quảng cáo được chọn lúc build (AdIds.xcconfig), Dart chỉ đọc lại.
    FlutterMethodChannel(
      name: "sinh_ton_mini/ad_unit_ids",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    ).setMethodCallHandler { _, result in
      result(Bundle.main.object(forInfoDictionaryKey: "AdUnitIds"))
    }
  }
}
