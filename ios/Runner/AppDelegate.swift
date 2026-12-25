import Flutter
import UIKit
import WidgetKit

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
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "MushafHomeWidget") {
      MushafHomeWidget.register(messenger: registrar.messenger())
    }
  }
}

/// The App Group as it was signed. SideStore and AltStore add the team's id
/// to its name; the profile they put in the bundle has the name they used.
private func signedAppGroup() -> String {
  let base = "group.com.quran.reader.quranApp"
  guard let url = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"),
        let data = try? Data(contentsOf: url),
        let profile = String(data: data, encoding: .isoLatin1),
        let found = profile.range(
          of: "group\\.com\\.quran\\.reader\\.quranApp[A-Za-z0-9.-]*",
          options: [.regularExpression, .caseInsensitive])
  else { return base }
  return String(profile[found])
}

/// The home screen widget (ios/MushafWidget and
/// lib/core/services/home_screen_widget.dart) keeps its place in App Group
/// defaults that the app shares with it.
enum MushafHomeWidget {
  private static let defaults = UserDefaults(suiteName: signedAppGroup())

  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "mushaf/home_widget", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "showPage":
        if let page = (call.arguments as? NSNumber)?.intValue { showPage(page) }
        result(nil)
      case "movedOnWidget":
        guard let defaults = defaults,
              let movedAt = defaults.object(forKey: "movedAt") as? NSNumber,
              let page = defaults.object(forKey: "page") as? NSNumber
        else { return result(nil) }
        result(["page": page, "movedAt": movedAt])
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private static func showPage(_ page: Int) {
    guard let defaults = defaults else { return }
    if (defaults.object(forKey: "page") as? NSNumber)?.intValue == page { return }
    defaults.set(page, forKey: "page")
    defaults.set(0, forKey: "part")
    WidgetCenter.shared.reloadAllTimelines()
  }
}
