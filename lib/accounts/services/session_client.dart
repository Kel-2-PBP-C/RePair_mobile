// Flutter Web needs a browser client that sends cookies; other platforms use
// the default client and AccountApiService manages the Cookie header.
export 'session_client_io.dart'
    if (dart.library.js_interop) 'session_client_web.dart';
