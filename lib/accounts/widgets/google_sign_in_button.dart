// Android/iOS draw RePair's own button; on the web Google requires its own
// button, which reports the chosen account through an event instead.
export 'google_sign_in_button_app.dart'
    if (dart.library.js_interop) 'google_sign_in_button_web.dart';
