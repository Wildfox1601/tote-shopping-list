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
    let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "ToteStorage")!
    FlutterMethodChannel(name: "tote/storage", binaryMessenger: registrar.messenger())
      .setMethodCallHandler { call, reply in
        guard call.method == "directory" else { return reply(FlutterMethodNotImplemented) }
        do {
          let files = FileManager.default
          var folder = try files.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                     appropriateFor: nil, create: true).appendingPathComponent("Lists")
          try files.createDirectory(at: folder, withIntermediateDirectories: true,
                                    attributes: [.protectionKey: FileProtectionType.complete])
          var values = URLResourceValues()
          values.isExcludedFromBackup = true
          try folder.setResourceValues(values)
          reply(folder.path)
        } catch {
          reply(FlutterError(code: "storage", message: "Storage unavailable", details: nil))
        }
      }
  }
}
