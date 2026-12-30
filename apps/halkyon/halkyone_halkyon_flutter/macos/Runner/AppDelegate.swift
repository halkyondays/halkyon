import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    guard let window = mainFlutterWindow as? MainFlutterWindow else {
      return true
    }
    return !window.stays && !window.startedHidden
  }

  /// Opened again, from the Dock or the Finder, while its window is hidden.
  override func applicationShouldHandleReopen(
    _ sender: NSApplication, hasVisibleWindows: Bool
  ) -> Bool {
    if !hasVisibleWindows {
      (mainFlutterWindow as? MainFlutterWindow)?.open()
    }
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }
}
