import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return (mainFlutterWindow as? MainFlutterWindow)?.stays != true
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
