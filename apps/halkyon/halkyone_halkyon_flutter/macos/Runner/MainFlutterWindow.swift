import Cocoa
import FlutterMacOS
import ServiceManagement

class MainFlutterWindow: NSWindow {
  /// The channel halkyone_app's SecretScreen asks to keep the window out of
  /// screenshots and screen recordings while something secret shows (the
  /// recovery phrase, recovery codes, an authenticator's key), and how many
  /// show: counted, as several may at once.
  private var screenGuard: FlutterMethodChannel?
  private var secretsShown = 0

  /// The app's switch for running without the window (ADR 0054, D13), and the
  /// icon in the menu bar that opens the window again or quits.
  private var background: FlutterMethodChannel?
  private var statusItem: NSStatusItem?

  /// Whether closing the window hides it.
  var stays: Bool { statusItem != nil }

  /// Whether the app was started at login, without the window, and has not
  /// shown the icon yet.
  private(set) var startedHidden = false

  /// Whether the window goes once it has left full screen.
  private var hidesAfterFullScreen = false

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)
    guardScreen(messenger: flutterViewController.engine.binaryMessenger)
    runInBackground(messenger: flutterViewController.engine.binaryMessenger)

    super.awakeFromNib()
  }

  override func close() {
    if stays {
      if styleMask.contains(.fullScreen) {
        // Hidden in full screen, it would leave its empty space behind.
        hidesAfterFullScreen = true
        toggleFullScreen(nil)
      } else {
        orderOut(nil)
      }
    } else {
      super.close()
    }
  }

  /// Shows the window, in front.
  @objc func open() {
    hidesAfterFullScreen = false
    startedHidden = false
    NSApp.activate(ignoringOtherApps: true)
    makeKeyAndOrderFront(nil)
  }

  private func runInBackground(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "one.halky.halkyon/background", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else {
        result(nil)
        return
      }
      switch call.method {
      case "stay":
        let labels = call.arguments as? [String: String] ?? [:]
        self.showStatusItem(open: labels["open"] ?? "", quit: labels["quit"] ?? "")
        result(true)
      case "leave":
        if let item = self.statusItem {
          NSStatusBar.system.removeStatusItem(item)
          self.statusItem = nil
        }
        result(nil)
      case "open":
        self.open()
        result(nil)
      case "startsAtLogin":
        // Nothing before macOS 13, where the app can't ask for it.
        if #available(macOS 13.0, *) {
          result(SMAppService.mainApp.status == .enabled)
        } else {
          result(nil)
        }
      case "startAtLogin":
        result(self.startAtLogin(call.arguments as? Bool ?? false))
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    background = channel
    NotificationCenter.default.addObserver(
      self, selector: #selector(launched),
      name: NSApplication.didFinishLaunchingNotification, object: nil)
    NotificationCenter.default.addObserver(
      self, selector: #selector(leftFullScreen),
      name: NSWindow.didExitFullScreenNotification, object: self)
  }

  private func showStatusItem(open: String, quit: String) {
    let item =
      statusItem ?? NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    let icon = NSApp.applicationIconImage.copy() as? NSImage
    icon?.size = NSSize(width: 18, height: 18)
    item.button?.image = icon
    item.button?.toolTip = "Halkyon"
    let menu = NSMenu()
    let opens = NSMenuItem(title: open, action: #selector(self.open), keyEquivalent: "")
    opens.target = self
    menu.addItem(opens)
    menu.addItem(
      NSMenuItem(
        title: quit, action: #selector(NSApplication.terminate(_:)), keyEquivalent: ""))
    item.menu = menu
    statusItem = item
    startedHidden = false
  }

  private func startAtLogin(_ starts: Bool) -> Bool {
    guard #available(macOS 13.0, *) else {
      return false
    }
    do {
      if starts {
        try SMAppService.mainApp.register()
      } else {
        try SMAppService.mainApp.unregister()
      }
      return true
    } catch {
      return false
    }
  }

  /// Started at login, by the app's own switch: without the window.
  @objc private func launched() {
    let event = NSAppleEventManager.shared().currentAppleEvent
    if #available(macOS 13.0, *), SMAppService.mainApp.status == .enabled,
      event?.eventID == kAEOpenApplication,
      event?.paramDescriptor(forKeyword: keyAEPropData)?.enumCodeValue
        == keyAELaunchedAsLogInItem
    {
      startedHidden = true
      orderOut(nil)
    }
  }

  @objc private func leftFullScreen() {
    if hidesAfterFullScreen {
      hidesAfterFullScreen = false
      orderOut(nil)
    }
  }

  private func guardScreen(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "one.halky/screen_guard", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else {
        result(nil)
        return
      }
      switch call.method {
      case "hold":
        self.secretsShown += 1
        self.sharingType = .none
        result(nil)
      case "release":
        self.secretsShown = max(0, self.secretsShown - 1)
        if self.secretsShown == 0 {
          self.sharingType = .readOnly
        }
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    screenGuard = channel
  }
}
