import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'account_api_service.dart';

/// Client ID OAuth "Web application" yang sama dengan `GOOGLE_CLIENT_ID` Django.
///
/// Android memakainya sebagai `serverClientId` sehingga ID token ditujukan ke
/// client ini, dan web memakainya untuk popup Google; ganti dengan
/// `--dart-define=GOOGLE_CLIENT_ID=...` bila perlu.
const googleWebClientId = String.fromEnvironment(
  'GOOGLE_CLIENT_ID',
  defaultValue: '328583949603-aq5p334daokdh6kplmr2m1654qqjltc8.apps.googleusercontent.com',
);

/// What Google returned: an ID token (Android/iOS) or a popup code (web).
class GoogleCredential {
  const GoogleCredential.idToken(String token)
    : field = 'id_token',
      value = token;

  /// Django exchanges this code for an ID token with the Web client secret.
  const GoogleCredential.authorizationCode(String code)
    : field = 'code',
      value = code;

  final String field;
  final String value;

  Map<String, String> toJson() => {field: value};
}

/// Opens Google sign-in and hands back what Django needs to verify it.
abstract interface class GoogleSignInClient {
  /// The Google credential, or null when the user closes the picker/popup.
  Future<GoogleCredential?> signIn();

  /// Forgets the chosen Google account so the picker appears next time.
  Future<void> signOut();
}

/// Google Sign-In on the device; shared because the SDK is a singleton.
final deviceGoogleSignIn = DeviceGoogleSignIn();

class DeviceGoogleSignIn implements GoogleSignInClient {
  GoogleSignIn get _sdk => GoogleSignIn.instance;
  Future<void>? _ready;

  /// Loads the Google SDK once; the web loads it early so the popup opens
  /// within the user's click.
  Future<void> ensureReady() => _ready ??= _sdk
      .initialize(
        clientId: kIsWeb ? googleWebClientId : null,
        serverClientId: kIsWeb ? null : googleWebClientId,
      )
      .catchError((Object error, StackTrace stack) {
        _ready = null; // Coba muat ulang SDK pada percobaan berikutnya.
        Error.throwWithStackTrace(error, stack);
      });

  @override
  Future<GoogleCredential?> signIn() async {
    try {
      await ensureReady();
      if (_sdk.supportsAuthenticate()) {
        final token = (await _sdk.authenticate()).authentication.idToken;
        return token == null ? null : GoogleCredential.idToken(token);
      }
      // Web: hanya tombol resmi Google yang memberi ID token, jadi tombol
      // RePair memakai popup kode otorisasi yang ditukar oleh Django.
      final authorization = await _sdk.authorizationClient.authorizeServer(
        const ['openid', 'email', 'profile'],
      );
      return authorization == null
          ? null
          : GoogleCredential.authorizationCode(authorization.serverAuthCode);
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) return null;
      throw AccountApiException(_failureMessage(error.description));
    } on AccountApiException {
      rethrow;
    } on Object catch (error) {
      throw AccountApiException(_failureMessage('$error'));
    }
  }

  static String _failureMessage(String? detail) =>
      kReleaseMode || detail == null
      ? 'Login Google belum berhasil. Silakan coba lagi.'
      : 'Login Google belum berhasil: $detail';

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
