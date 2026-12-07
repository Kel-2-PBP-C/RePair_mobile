import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:repair_mobile/accounts/services/account_api_service.dart';
import 'package:repair_mobile/accounts/services/google_sign_in_client.dart';
import 'package:repair_mobile/accounts/services/settings_service.dart';

const _settingsJson = {
  'username': 'noew',
  'email': 'noe@example.com',
  'full_name': 'Noe Andrew',
  'initials': 'NA',
  'domicile': 'Kota Medan, Sumatera Utara',
  'domicile_code': '12.71',
  'birth_date': '2005-05-17',
  'social_contact': '@noe',
  'preferred_categories': ['buku', 'pakaian'],
  'email_notifications': true,
  'profile_visibility': false,
  'language': 'en',
  'is_google_account': false,
  'can_change_password': true,
  'delete_requires_google': false,
  'items_exchanged': null,
  'reputation_percent': null,
  'password_help': ['Your password must contain at least 8 characters.'],
};

class _FakeGoogle implements GoogleSignInClient {
  _FakeGoogle(this.credential);

  final GoogleCredential? credential;

  @override
  Future<GoogleCredential?> signIn() async => credential;

  @override
  Future<void> signOut() async {}
}

http.Response _json(Object body, {int status = 200}) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  late List<http.Request> requests;

  SettingsService serviceWith(
    http.Response Function(http.Request request) handler, {
    GoogleCredential? google,
  }) {
    requests = [];
    return AccountApiService(
      baseUrl: 'http://test.local',
      google: _FakeGoogle(google),
      client: MockClient((request) async {
        requests.add(request);
        return handler(request);
      }),
    );
  }

  http.Response django(http.Request request) => switch (request.url.path) {
    '/api/accounts/csrf/' => _json({'csrfToken': 'token-1'}),
    '/api/accounts/settings/' => _json(_settingsJson),
    '/api/accounts/settings/delete/' => _json({'detail': 'Akun dihapus.'}),
    _ => _json({'detail': 'Tersimpan.', 'settings': _settingsJson}),
  };

  Map<String, Object?> body() => jsonDecode(requests.last.body);

  test('getSettings reads everything Profil & Pengaturan shows', () async {
    final settings = await serviceWith(django).getSettings();

    expect(requests.single.method, 'GET');
    expect(requests.single.url.path, '/api/accounts/settings/');
    expect(settings.username, 'noew');
    expect(settings.initials, 'NA');
    expect(settings.domicileCode, '12.71');
    expect(settings.birthDate, '2005-05-17');
    expect(settings.preferredCategories, ['buku', 'pakaian']);
    expect(settings.profileVisibility, isFalse);
    expect(settings.language, 'en');
    expect(settings.canChangePassword, isTrue);
    expect(settings.itemsExchanged, isNull);
    expect(settings.passwordHelp, [
      'Your password must contain at least 8 characters.',
    ]);
  });

  test(
    'saveProfile sends every web profile field with the CSRF token',
    () async {
      final update = await serviceWith(django).saveProfile(
        username: 'noe_baru',
        fullName: 'Noe Andrew Silalahi',
        email: 'noe.baru@example.com',
        domicile: 'Kota Depok, Jawa Barat',
        domicileCode: '32.76',
        categories: ['buku', 'hobi'],
        birthDate: '2005-05-17',
        socialContact: '@noe.baru',
      );

      expect(requests.last.method, 'PUT');
      expect(requests.last.url.path, '/api/accounts/settings/profile/');
      expect(requests.last.headers['X-CSRFToken'], 'token-1');
      expect(body(), {
        'username': 'noe_baru',
        'full_name': 'Noe Andrew Silalahi',
        'email': 'noe.baru@example.com',
        'domicile': 'Kota Depok, Jawa Barat',
        'domicile_code': '32.76',
        'preferred_categories': ['buku', 'hobi'],
        'birth_date': '2005-05-17',
        'social_contact': '@noe.baru',
      });
      expect(update.message, 'Tersimpan.');
      expect(update.settings.username, 'noew');
    },
  );

  test('savePreferences and changePassword use their own endpoints', () async {
    final service = serviceWith(django);

    await service.savePreferences(
      emailNotifications: false,
      profileVisibility: true,
      language: 'id',
    );
    expect(requests.last.method, 'PUT');
    expect(requests.last.url.path, '/api/accounts/settings/preferences/');
    expect(body(), {
      'email_notifications': false,
      'profile_visibility': true,
      'language': 'id',
    });

    await service.changePassword(
      oldPassword: 'lama',
      newPassword: 'Baru-2026',
      confirmation: 'Baru-2026',
    );
    expect(requests.last.method, 'POST');
    expect(requests.last.url.path, '/api/accounts/settings/password/');
    expect(body(), {
      'old_password': 'lama',
      'new_password1': 'Baru-2026',
      'new_password2': 'Baru-2026',
    });
  });

  test('deleteAccount with a password confirms and ends the session', () async {
    final service = serviceWith(django);

    expect(await service.deleteAccount(password: 'rahasia'), 'Akun dihapus.');
    expect(requests.last.url.path, '/api/accounts/settings/delete/');
    expect(body(), {'password': 'rahasia', 'confirm': true});

    // Sesi sudah berakhir, jadi permintaan berikutnya meminta token baru.
    await service.getSettings();
    await (service as AccountApiService).logout();
    expect(
      requests.where((r) => r.url.path == '/api/accounts/csrf/'),
      hasLength(2),
    );
  });

  test('deleteAccount without a password verifies with Google', () async {
    final service = serviceWith(
      django,
      google: const GoogleCredential.idToken('fresh-google-token'),
    );

    expect(await service.deleteAccount(), 'Akun dihapus.');
    expect(body(), {'confirm': true, 'id_token': 'fresh-google-token'});
  });

  test('closing the Google picker cancels the deletion', () async {
    final service = serviceWith(django);

    expect(await service.deleteAccount(), isNull);
    expect(requests, isEmpty);
  });

  test('field errors from Django become one message', () async {
    final service = serviceWith(
      (request) => request.url.path.endsWith('/csrf/')
          ? _json({'csrfToken': 'token-1'})
          : _json({
              'password': ['Password tidak benar.'],
            }, status: 400),
    );

    expect(
      () => service.deleteAccount(password: 'salah'),
      throwsA(
        isA<AccountApiException>().having(
          (e) => e.message,
          'message',
          'Password tidak benar.',
        ),
      ),
    );
  });
}
