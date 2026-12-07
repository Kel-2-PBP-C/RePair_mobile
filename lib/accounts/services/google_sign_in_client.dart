import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'account_api_service.dart';

/// Client ID OAuth "Web application" yang sama dengan `GOOGLE_CLIENT_ID` Django.
///
/// Android memakainya sebagai `serverClientId` sehingga ID token ditujukan ke
/// client ini; ganti dengan `--dart-define=GOOGLE_CLIENT_ID=...` bila perlu.
const googleWebClientId = String.fromEnvironment(
  'GOOGLE_CLIENT_ID',
  defaultValue: '328583949603-aq5p334daokdh6kplmr2m1654qqjltc8.apps.googleusercontent.com',
);

/// Opens the Google account picker and hands back its ID token.
abstract interface class GoogleSignInClient {
  /// The Google ID token, or null when the user closes the account picker.
  Future<String?> idToken();

  /// Forgets the chosen Google account so the picker appears next time.
  Future<void> signOut();
}

/// Google Sign-In on the device; shared because the SDK is a singleton.
final deviceGoogleSignIn = DeviceGoogleSignIn();

class DeviceGoogleSignIn implements GoogleSignInClient {
  GoogleSignIn get _sdk => GoogleSignIn.instance;
  Future<void>? _ready;
  String? _webIdToken;

  /// Whether the app can show its own Google button (Android/iOS).
  ///
  /// On the web Google only allows its own button, which reports the
  /// sign-in through [GoogleSignIn.authenticationEvents].
  bool get supportsAppButton => _sdk.supportsAuthenticate();

  Future<void> ensureReady() => _ready ??= _initialize();

  Future<void> _initialize() async {
    await _sdk.initialize(
      clientId: kIsWeb ? googleWebClientId : null,
      serverClientId: kIsWeb ? null : googleWebClientId,
    );
    if (!_sdk.supportsAuthenticate()) {
      _sdk.authenticationEvents.listen((event) {
        if (event is GoogleSignInAuthenticationEventSignIn) {
          _webIdToken = event.user.authentication.idToken;
        }
      }, onError: (Object _) {});
    }
  }

  @override
  Future<String?> idToken() async {
    await ensureReady();
    if (!_sdk.supportsAuthenticate()) {
      // Web: tombol Google sudah menyelesaikan login; pakai token sekali saja.
      final token = _webIdToken;
      _webIdToken = null;
      return token;
    }
    try {
      final account = await _sdk.authenticate();
      return account.authentication.idToken;
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) return null;
      throw const AccountApiException(
        'Login Google belum berhasil. Silakan coba lagi.',
      );
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await ensureReady();
      await _sdk.signOut();
    } on Object {
      // Sesi RePair sudah berakhir; gagal keluar dari Google tidak perlu ditampilkan.
    }
  }
}
