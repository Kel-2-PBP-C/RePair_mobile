import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';
import 'package:repair_mobile/accounts/services/account_api_service.dart';
import 'package:repair_mobile/accounts/services/google_sign_in_client.dart';

/// Stands in for the Google SDK on the device, so [DeviceGoogleSignIn] can be
/// tested without Android, iOS or a browser popup.
class _FakeGooglePlatform extends GoogleSignInPlatform {
  final inits = <InitParameters>[];
  Object? initError;
  bool canAuthenticate = true;
  String? idToken = 'google-id-token';
  String? serverAuthCode = 'popup-code';
  Object? signInError;
  Object? signOutError;
  int signOuts = 0;

  @override
  Future<void> init(InitParameters params) async {
    inits.add(params);
    final error = initError;
    if (error != null) {
      initError = null; // Percobaan berikutnya berhasil.
      throw error;
    }
  }

  @override
  bool supportsAuthenticate() => canAuthenticate;

  @override
  Future<AuthenticationResults> authenticate(
    AuthenticateParameters params,
  ) async {
    final error = signInError;
    if (error != null) throw error;
    return AuthenticationResults(
      user: const GoogleSignInUserData(email: 'noe@gmail.com', id: 'sub-1'),
      authenticationTokens: AuthenticationTokenData(idToken: idToken),
    );
  }

  @override
  Future<ServerAuthorizationTokenData?> serverAuthorizationTokensForScopes(
    ServerAuthorizationTokensForScopesParameters params,
  ) async {
    expect(params.request.scopes, ['openid', 'email', 'profile']);
    final error = signInError;
    if (error != null) throw error;
    final code = serverAuthCode;
    return code == null
        ? null
        : ServerAuthorizationTokenData(serverAuthCode: code);
  }

  @override
  Future<void> signOut(SignOutParams params) async {
    signOuts++;
    final error = signOutError;
    if (error != null) throw error;
  }

  @override
  Future<AuthenticationResults?>? attemptLightweightAuthentication(
    AttemptLightweightAuthenticationParameters params,
  ) => null;

  @override
  bool authorizationRequiresUserInteraction() => false;

  @override
  Future<ClientAuthorizationTokenData?> clientAuthorizationTokensForScopes(
    ClientAuthorizationTokensForScopesParameters params,
  ) async => null;

  @override
  Future<void> disconnect(DisconnectParams params) async {}
}

void main() {
  late _FakeGooglePlatform platform;

  setUp(() {
    platform = _FakeGooglePlatform();
    GoogleSignInPlatform.instance = platform;
  });

  Matcher failsWith(String message) => throwsA(
    isA<AccountApiException>().having((e) => e.message, 'message', message),
  );

  test('Android/iOS return the ID token for Django', () async {
    final google = DeviceGoogleSignIn();

    final credential = await google.signIn();

    expect(credential?.toJson(), {'id_token': 'google-id-token'});
    // Di perangkat, ID token ditujukan ke Web client yang sama dengan Django.
    expect(platform.inits.single.serverClientId, googleWebClientId);
    expect(platform.inits.single.clientId, isNull);

    // SDK hanya dimuat sekali.
    await google.signIn();
    expect(platform.inits, hasLength(1));
  });

  test('an account without an ID token gives nothing to send', () async {
    platform.idToken = null;
    expect(await DeviceGoogleSignIn().signIn(), isNull);
  });

  test('the web popup returns an authorization code instead', () async {
    platform.canAuthenticate = false;

    final credential = await DeviceGoogleSignIn().signIn();

    expect(credential?.toJson(), {'code': 'popup-code'});
  });

  test('closing the web popup without a code gives nothing', () async {
    platform
      ..canAuthenticate = false
      ..serverAuthCode = null;
    expect(await DeviceGoogleSignIn().signIn(), isNull);
  });

  test('cancelling the account picker is not an error', () async {
    platform.signInError = const GoogleSignInException(
      code: GoogleSignInExceptionCode.canceled,
    );
    expect(await DeviceGoogleSignIn().signIn(), isNull);
  });

  test('Google errors become a message for the form', () async {
    platform.signInError = const GoogleSignInException(
      code: GoogleSignInExceptionCode.clientConfigurationError,
      description: 'client ID salah',
    );
    await expectLater(
      DeviceGoogleSignIn().signIn(),
      failsWith('Login Google belum berhasil: client ID salah'),
    );

    platform.signInError = const GoogleSignInException(
      code: GoogleSignInExceptionCode.unknownError,
    );
    await expectLater(
      DeviceGoogleSignIn().signIn(),
      failsWith('Login Google belum berhasil. Silakan coba lagi.'),
    );
  });

  test('a failed SDK load is retried on the next tap', () async {
    platform.initError = StateError('SDK belum siap');
    final google = DeviceGoogleSignIn();

    await expectLater(
      google.signIn(),
      failsWith('Login Google belum berhasil: Bad state: SDK belum siap'),
    );
    expect(await google.signIn(), isNotNull);
    expect(platform.inits, hasLength(2));
  });

  test('signing out forgets the account and ignores Google errors', () async {
    final google = DeviceGoogleSignIn();

    await google.signOut();
    expect(platform.signOuts, 1);

    platform.signOutError = StateError('offline');
    await google.signOut();
    expect(platform.signOuts, 2);
  });
}
