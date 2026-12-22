import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:repair_mobile/accounts/services/account_api_service.dart';
import 'package:repair_mobile/accounts/services/session_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _profile = {
  'username': 'noe',
  'email': 'noe@example.com',
  'full_name': 'Noe Andrew',
  'domicile': 'Depok',
  'social_contact': '@noe',
  'is_complete': true,
};

http.Response _json(
  Object body, {
  int status = 200,
  Map<String, String> headers = const {},
}) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json', ...headers},
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late List<http.Request> requests;

  AccountApiService serviceWith(
    http.Response Function(http.Request request) handler,
  ) {
    requests = [];
    return AccountApiService(
      baseUrl: 'http://test.local/',
      client: MockClient((request) async {
        requests.add(request);
        return handler(request);
      }),
    );
  }

  test(
    'login fetches a CSRF token, then sends it with the session cookie',
    () async {
      final service = serviceWith((request) {
        if (request.url.path == '/api/accounts/csrf/') {
          return _json(
            {'csrfToken': 'token-1'},
            headers: {'set-cookie': 'csrftoken=cookie-1; Path=/; SameSite=Lax'},
          );
        }
        if (request.url.path == '/api/accounts/profile/') {
          return _json(_profile);
        }
        return _json(
          {'csrfToken': 'token-2', 'profile': _profile},
          headers: {'set-cookie': 'sessionid=abc; HttpOnly; Path=/'},
        );
      });

      final profile = await service.login(username: 'noe', password: 'rahasia');

      expect(profile.fullName, 'Noe Andrew');
      final login = requests.last;
      expect(login.url.toString(), 'http://test.local/api/accounts/login/');
      expect(login.headers['X-CSRFToken'], 'token-1');
      expect(login.headers['Cookie'], 'csrftoken=cookie-1');
      expect(jsonDecode(login.body), {
        'username': 'noe',
        'password': 'rahasia',
      });
      expect(service.sessionCookies, {
        'csrftoken': 'cookie-1',
        'sessionid': 'abc',
      });

      await service.updateProfile(
        fullName: 'Noe',
        domicile: 'Bogor',
        socialContact: '@noe',
      );
      expect(requests.last.method, 'PUT');
      expect(requests.last.headers['X-CSRFToken'], 'token-2');
      expect(requests.last.headers['Cookie'], contains('sessionid=abc'));
    },
  );

  test(
    'register signs in and uses the rotated CSRF token afterwards',
    () async {
      final service = serviceWith((request) {
        switch (request.url.path) {
          case '/api/accounts/csrf/':
            return _json({'csrfToken': 'token-1'});
          case '/api/accounts/register/':
            return _json(
              {'csrfToken': 'token-2', 'profile': _profile},
              status: 201,
              headers: {'set-cookie': 'sessionid=abc; HttpOnly; Path=/'},
            );
          default:
            return _json(_profile);
        }
      });

      final profile = await service.register(
        username: 'noe',
        password: 'rahasia',
      );
      // Revisi: Register hanya mengirim username dan password.
      expect(jsonDecode(requests.last.body), {
        'username': 'noe',
        'password': 'rahasia',
      });
      expect(profile.isNewAccount, isFalse);
      expect(requests.last.headers['X-CSRFToken'], 'token-1');
      expect(service.sessionCookies['sessionid'], 'abc');

      await service.updateProfile(
        fullName: 'Noe',
        domicile: 'Bogor',
        socialContact: '@noe',
      );
      expect(requests.last.headers['X-CSRFToken'], 'token-2');
    },
  );

  test('an unreachable Django server says which address to start', () async {
    final service = AccountApiService(
      baseUrl: 'http://localhost:8000',
      client: MockClient((_) async => throw http.ClientException('fetch')),
    );

    // Saat debug, pesan menyebut server lokal, bukan koneksi internet pengguna.
    expect(
      service.getProfile,
      throwsA(
        isA<AccountApiException>().having(
          (e) => e.message,
          'message',
          allOf(contains('http://localhost:8000'), contains('runserver')),
        ),
      ),
    );
  });

  test('getProfile returns null when Django reports no session', () async {
    final service = serviceWith(
      (_) => _json({
        'detail': 'Authentication credentials were not provided.',
      }, status: 401),
    );
    expect(await service.getProfile(), isNull);
  });

  test('validation errors from DRF are shown as one message', () async {
    final service = serviceWith((request) {
      if (request.url.path.endsWith('/csrf/')) {
        return _json({'csrfToken': 't'});
      }
      return _json({
        'username': ['Username ini sudah digunakan. Pilih username lain.'],
        'password': ['This password is too common.'],
      }, status: 400);
    });

    expect(
      () => service.register(username: 'a', password: '1'),
      throwsA(
        isA<AccountApiException>().having(
          (error) => error.message,
          'message',
          'Username ini sudah digunakan. Pilih username lain.\n'
              'This password is too common.',
        ),
      ),
    );
  });

  test(
    'a rejected CSRF token is refreshed and the request retried once',
    () async {
      var csrfCalls = 0;
      var logoutCalls = 0;
      final service = serviceWith((request) {
        if (request.url.path.endsWith('/csrf/')) {
          return _json({'csrfToken': 'token-${++csrfCalls}'});
        }
        if (++logoutCalls == 1) {
          return _json({
            'detail': 'CSRF Failed: CSRF token incorrect.',
          }, status: 403);
        }
        return _json({'detail': 'Kamu telah keluar dari akun.'});
      });

      await service.logout();

      expect(csrfCalls, 2);
      expect(requests.last.headers['X-CSRFToken'], 'token-2');
    },
  );

  test(
    'an expired session while saving asks the user to log in again',
    () async {
      final service = serviceWith((request) {
        if (request.url.path.endsWith('/csrf/')) {
          return _json({'csrfToken': 't'});
        }
        return _json({
          'detail': 'Authentication credentials were not provided.',
        }, status: 401);
      });

      expect(
        () => service.updateProfile(
          fullName: 'Noe',
          domicile: 'Depok',
          socialContact: '@noe',
        ),
        throwsA(
          isA<AccountApiException>().having(
            (error) => error.sessionExpired,
            'sessionExpired',
            isTrue,
          ),
        ),
      );
    },
  );

  test(
    'DRF generic field errors include human-readable field labels',
    () async {
      final service = serviceWith((request) {
        if (request.url.path.endsWith('/csrf/')) {
          return _json({'csrfToken': 't'});
        }
        return _json({
          'email': ['This field is required.'],
          'birth_date': ['This field may not be blank.'],
          'non_field_errors': ['Kombinasi tidak valid.'],
        }, status: 400);
      });

      expect(
        () => service.register(username: 'a', password: 'Password-2026'),
        throwsA(
          isA<AccountApiException>().having(
            (error) => error.message,
            'message',
            'Email: This field is required.\n'
                'Tanggal lahir: This field may not be blank.\n'
                'Kombinasi tidak valid.',
          ),
        ),
      );
    },
  );

  test('persists session cookies and CSRF across instances and clears on 401 or logout', () async {
    SharedPreferences.setMockInitialValues({});
    final storage1 = SharedPreferencesSessionStorage(
      baseUrl: 'http://test.local',
    );
    final otherServerStorage = SharedPreferencesSessionStorage(
      baseUrl: 'http://other.local',
    );

    final first = AccountApiService(
      baseUrl: 'http://test.local',
      sessionStorage: storage1,
      client: MockClient((request) async {
        if (request.url.path == '/api/accounts/csrf/') {
          return _json(
            {'csrfToken': 'csrf-1'},
            headers: {'set-cookie': 'csrftoken=c-1; Path=/'},
          );
        }
        if (request.url.path == '/api/accounts/login/') {
          return _json(
            {'csrfToken': 'csrf-2', 'profile': _profile},
            headers: {'set-cookie': 'sessionid=sess-1; HttpOnly; Path=/'},
          );
        }
        return _json(_profile);
      }),
    );

    await first.login(username: 'noe', password: 'rahasia');
    expect(await otherServerStorage.read(), isNull);

    final secondRequests = <http.Request>[];
    var expireSession = false;
    final second = AccountApiService(
      baseUrl: 'http://test.local',
      sessionStorage: SharedPreferencesSessionStorage(
        baseUrl: 'http://test.local',
      ),
      client: MockClient((request) async {
        secondRequests.add(request);
        if (request.url.path == '/api/accounts/logout/') {
          return _json({'detail': 'Keluar.'});
        }
        if (expireSession) {
          return _json({'detail': 'Expired'}, status: 401);
        }
        return _json(_profile);
      }),
    );

    final restored = await second.getProfile();
    expect(restored?.username, 'noe');
    expect(
      secondRequests.single.headers['Cookie'],
      contains('sessionid=sess-1'),
    );

    await second.updateProfile(
      fullName: 'Noe',
      domicile: 'Depok',
      socialContact: '@noe',
    );
    expect(secondRequests.last.headers['X-CSRFToken'], 'csrf-2');

    expireSession = true;
    expect(await second.getProfile(), isNull);
    final after401 = await storage1.read();
    expect(after401?.cookies.containsKey('sessionid'), isFalse);

    await second.logout();
    expect(await storage1.read(), isNull);
  });

  test(
    'DRF generic field errors include human-readable field labels',
    () async {
      final service = serviceWith((request) {
        if (request.url.path.endsWith('/csrf/')) {
          return _json({'csrfToken': 't'});
        }
        return _json({
          'email': ['This field is required.'],
          'birth_date': ['This field may not be blank.'],
          'non_field_errors': ['Kombinasi tidak valid.'],
        }, status: 400);
      });

      expect(
        () => service.register(username: 'a', password: 'Password-2026'),
        throwsA(
          isA<AccountApiException>().having(
            (error) => error.message,
            'message',
            'Email: This field is required.\n'
                'Tanggal lahir: This field may not be blank.\n'
                'Kombinasi tidak valid.',
          ),
        ),
      );
    },
  );

  test('persists session cookies and CSRF across instances and clears on 401 or logout', () async {
    SharedPreferences.setMockInitialValues({});
    final storage1 = SharedPreferencesSessionStorage(
      baseUrl: 'http://test.local',
    );
    final otherServerStorage = SharedPreferencesSessionStorage(
      baseUrl: 'http://other.local',
    );

    final first = AccountApiService(
      baseUrl: 'http://test.local',
      sessionStorage: storage1,
      client: MockClient((request) async {
        if (request.url.path == '/api/accounts/csrf/') {
          return _json(
            {'csrfToken': 'csrf-1'},
            headers: {'set-cookie': 'csrftoken=c-1; Path=/'},
          );
        }
        if (request.url.path == '/api/accounts/login/') {
          return _json(
            {'csrfToken': 'csrf-2', 'profile': _profile},
            headers: {'set-cookie': 'sessionid=sess-1; HttpOnly; Path=/'},
          );
        }
        return _json(_profile);
      }),
    );

    await first.login(username: 'noe', password: 'rahasia');
    expect(await otherServerStorage.read(), isNull);

    final secondRequests = <http.Request>[];
    var expireSession = false;
    final second = AccountApiService(
      baseUrl: 'http://test.local',
      sessionStorage: SharedPreferencesSessionStorage(
        baseUrl: 'http://test.local',
      ),
      client: MockClient((request) async {
        secondRequests.add(request);
        if (request.url.path == '/api/accounts/logout/') {
          return _json({'detail': 'Keluar.'});
        }
        if (expireSession) {
          return _json({'detail': 'Expired'}, status: 401);
        }
        return _json(_profile);
      }),
    );

    final restored = await second.getProfile();
    expect(restored?.username, 'noe');
    expect(
      secondRequests.single.headers['Cookie'],
      contains('sessionid=sess-1'),
    );

    await second.updateProfile(
      fullName: 'Noe',
      domicile: 'Depok',
      socialContact: '@noe',
    );
    expect(secondRequests.last.headers['X-CSRFToken'], 'csrf-2');

    expireSession = true;
    expect(await second.getProfile(), isNull);
    final after401 = await storage1.read();
    expect(after401?.cookies.containsKey('sessionid'), isFalse);

    await second.logout();
    expect(await storage1.read(), isNull);
  });
}
