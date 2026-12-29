// A web app's own passkeys (ADR 0088, D4): the browser's where the app runs in
// one, none on a device.
export 'passkeys_of_page_device.dart'
    if (dart.library.js_interop) 'passkeys_of_page_browser.dart';
