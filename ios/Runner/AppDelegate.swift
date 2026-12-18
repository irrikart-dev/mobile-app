import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var launchOptions: [UIApplication.LaunchOptionsKey: Any]?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    self.launchOptions = launchOptions
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    replayLaunchForMessaging(engineBridge.pluginRegistry)
    if let r = engineBridge.pluginRegistry.registrar(forPlugin: "IrriGlass") {
      r.register(GlassFactory(), withId: "irrikart/glass")
      r.register(TabBarFactory(messenger: r.messenger()), withId: "irrikart/tabbar")
    }
  }

  /// firebase_messaging does all its iOS setup when it hears
  /// UIApplicationDidFinishLaunchingNotification: it becomes the notification
  /// centre delegate (taps -> onMessageOpenedApp), hooks the app delegate,
  /// registers for an APNs token and captures the launch notification
  /// (getInitialMessage). Under the implicit engine plugins are created after
  /// that notification has fired, so none of it ran: no APNs token, dead taps.
  /// Replay it to that plugin alone; posting it globally would re-run every
  /// other launch observer. Re-check after upgrading firebase_messaging.
  private func replayLaunchForMessaging(_ registry: FlutterPluginRegistry) {
    let sel = NSSelectorFromString("application_onDidFinishLaunchingNotification:")
    guard let plugin = registry.valuePublished(byPlugin: "FLTFirebaseMessagingPlugin") as? NSObject,
      plugin.responds(to: sel)
    else {
      NSLog("IrriKart: firebase_messaging launch hook not found; pushes on iOS will not work")
      return
    }
    let note = Notification(
      name: UIApplication.didFinishLaunchingNotification, object: UIApplication.shared,
      userInfo: launchOptions.map { Dictionary(uniqueKeysWithValues: $0.map { ($0.key.rawValue, $0.value) }) })
    plugin.perform(sel, with: note)
  }
}

// MARK: - Native Liquid Glass (iOS 26+), hosted as Flutter platform views.
// Dart side: lib/components/ui/native_glass.dart.

/// ARGB int from Dart (`Color.toARGB32()`) → UIColor.
private func uiColor(_ v: Any?) -> UIColor? {
  guard let n = (v as? NSNumber)?.uint32Value else { return nil }
  return UIColor(
    red: CGFloat((n >> 16) & 0xff) / 255,
    green: CGFloat((n >> 8) & 0xff) / 255,
    blue: CGFloat(n & 0xff) / 255,
    alpha: CGFloat((n >> 24) & 0xff) / 255)
}

/// A glass pane only: Flutter draws the content on top of it.
/// Args: `radius` (null → capsule), `tint` (ARGB, optional), `clear` (bool).
final class GlassFactory: NSObject, FlutterPlatformViewFactory {
  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?)
    -> FlutterPlatformView
  {
    GlassPlatformView(frame: frame, args: args as? [String: Any] ?? [:])
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }
}

private final class GlassEffectView: UIVisualEffectView {
  var radius: CGFloat?  // nil → capsule

  override func layoutSubviews() {
    super.layoutSubviews()
    layer.cornerRadius = radius ?? min(bounds.width, bounds.height) / 2
  }
}

private final class GlassPlatformView: NSObject, FlutterPlatformView {
  private let glass: GlassEffectView

  init(frame: CGRect, args: [String: Any]) {
    if #available(iOS 26.0, *) {
      let effect = UIGlassEffect(style: (args["clear"] as? Bool) == true ? .clear : .regular)
      effect.tintColor = uiColor(args["tint"])
      glass = GlassEffectView(effect: effect)
    } else {
      // Dart only asks for this view on iOS 26+; keep a sane fallback anyway.
      glass = GlassEffectView(effect: UIBlurEffect(style: .systemThinMaterial))
    }
    glass.frame = frame
    glass.radius = (args["radius"] as? NSNumber).map { CGFloat($0.doubleValue) }
    glass.layer.cornerCurve = .continuous
    // Follow the app's theme, not the system one.
    glass.overrideUserInterfaceStyle = (args["dark"] as? Bool) == true ? .dark : .light
    // Taps belong to the Flutter content drawn on top.
    glass.isUserInteractionEnabled = false
    super.init()
  }

  func view() -> UIView { glass }
}

/// The system UITabBar — on iOS 26+ it is Apple's own floating Liquid Glass
/// bar, selection lens and all.
/// Args / `update`: `items` [{label, icon, activeIcon (SF Symbols), badge}],
/// `selected`, `tint` (ARGB). Sends `tap(index)` back.
final class TabBarFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?)
    -> FlutterPlatformView
  {
    TabBarPlatformView(
      frame: frame, viewId: viewId, args: args as? [String: Any] ?? [:], messenger: messenger)
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }
}

private final class TabBarPlatformView: NSObject, FlutterPlatformView, UITabBarDelegate {
  private let bar = UITabBar()
  private let channel: FlutterMethodChannel

  init(frame: CGRect, viewId: Int64, args: [String: Any], messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "irrikart/tabbar_\(viewId)", binaryMessenger: messenger)
    super.init()
    bar.frame = frame
    bar.delegate = self
    apply(args)
    channel.setMethodCallHandler { [weak self] call, result in
      if call.method == "update", let a = call.arguments as? [String: Any] { self?.apply(a) }
      result(nil)
    }
  }

  private func apply(_ a: [String: Any]) {
    let specs = a["items"] as? [[String: Any]] ?? []
    if bar.items?.count != specs.count {
      bar.setItems(
        specs.enumerated().map { i, s in
          let item = UITabBarItem(
            title: s["label"] as? String,
            image: UIImage(systemName: s["icon"] as? String ?? "circle"),
            selectedImage: UIImage(systemName: s["activeIcon"] as? String ?? "circle.fill"))
          item.tag = i
          return item
        }, animated: false)
    }
    for (item, s) in zip(bar.items ?? [], specs) {
      let n = (s["badge"] as? NSNumber)?.intValue ?? 0
      item.badgeValue = n <= 0 ? nil : (n > 99 ? "99+" : String(n))
    }
    if let i = a["selected"] as? Int, let items = bar.items, items.indices.contains(i) {
      bar.selectedItem = items[i]
    }
    if let t = uiColor(a["tint"]) { bar.tintColor = t }
    if let d = a["dark"] as? Bool { bar.overrideUserInterfaceStyle = d ? .dark : .light }
  }

  func tabBar(_ tabBar: UITabBar, didSelect item: UITabBarItem) {
    channel.invokeMethod("tap", arguments: item.tag)
  }

  func view() -> UIView { bar }
}
