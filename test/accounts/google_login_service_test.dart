import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:repair_mobile/accounts/services/account_api_service.dart';
import 'package:repair_mobile/accounts/services/google_sign_in_client.dart';

const _profile = {
  'username': 'noe.andrew',
  'email': 'noe.andrew@gmail.com',
  'full_name': 'Noe Andrew',
  'domicile': '',
  'social_contact': '',
  'is_complete': false,
};

/// Stands in for the Google account picker on the device.
class _FakeGoogle implements GoogleSignInClient {
  _FakeGoogle(this.token);

  /// Null means the user closed the account picker.
  final String? token;
  int signOuts = 0;

  @override
  Future<String?> idToken() async => token;

  @override
  Future<void> signOut() async => signOuts++;
}

http.Response _json(Object body, {int status = 200}) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

void main() {
  late List<http.Request> requests;

  AccountApiService serviceWith(
    _FakeGoogle google,
    http.Response Function(http.Request request) handler,
  ) {
    requests = [];
    return AccountApiService(
      baseUrl: 'http://test.local',
      google: google,
      client: MockClient((request) async {
        requests.add(request);
        return handler(request);
      }),
    );
  }

  http.Response django(http.Request request) => switch (request.url.path) {
    '/api/accounts/csrf/' => _json({'csrfToken': 'token-1'}),
    '/api/accounts/google/' => _json({
      'csrfToken': 'token-2',
      'profile': _profile,
    }),
    _ => _json({'detail': 'Kamu telah keluar dari akun.'}),
  };

  test('Google sends the ID token to Django and keeps the new session',
      () async {
    final service = serviceWith(_FakeGoogle('google-id-token'), django);

    final profile = await service.loginWithGoogle();

    expect(profile?.username, 'noe.andrew');
    final google = requests.last;
    expect(google.method, 'POST');
    expect(google.url.path, '/api/accounts/google/');
    expect(google.headers['X-CSRFToken'], 'token-1');
    expect(jsonDecode(google.body), {'id_token': 'google-id-token'});

    await service.logout();
    expect(requests.last.headers['X-CSRFToken'], 'token-2');
  });

  test('closing the Google account picker sends nothing to Django', () async {
    final service = serviceWith(_FakeGoogle(null), django);

    expect(await service.loginWithGoogle(), isNull);
    expect(requests, isEmpty);
  });

  test('Django rejecting the Google account shows its message', () async {
    const message =
        'Email ini sudah terdaftar di RePair. Masuk dengan username dan password.';
    final service = serviceWith(
      _FakeGoogle('google-id-token'),
      (request) => request.url.path.endsWith('/csrf/')
          ? _json({'csrfToken': 'token-1'})
          : _json({'detail': message}, status: 409),
    );

    expect(
      service.loginWithGoogle,
      throwsA(
        isA<AccountApiException>().having((e) => e.message, 'message', message),
      ),
    );
  });

  test('logout also signs out of Google so the picker appears next time',
      () async {
    final google = _FakeGoogle('google-id-token');
    final service = serviceWith(google, django);

    await service.loginWithGoogle();
    await service.logout();

    expect(google.signOuts, 1);
  });
}
