import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:repair_mobile/accounts/services/account_api_service.dart';
import 'package:repair_mobile/accounts/services/google_sign_in_client.dart';
import 'package:repair_mobile/accounts/services/session_storage.dart';

const _profile = {
  'username': 'noew',
  'email': 'noe@example.com',
  'full_name': 'Noe Andrew',
  'domicile': 'Kota Depok, Jawa Barat',
  'social_contact': '',
  'is_complete': true,
};

class _NoGoogle implements GoogleSignInClient {
  @override
  Future<GoogleCredential?> signIn() async => null;

  @override
  Future<void> signOut() async {}
}

http.Response _json(Object body, {Map<String, String> headers = const {}}) =>
    http.Response(
      jsonEncode(body),
      200,
      headers: {'content-type': 'application/json', ...headers},
    );

const _posts = 'http://test.local/api/profile-post/posts/';

void main() {
  late List<http.Request> requests;

  AccountApiService api() {
    requests = [];
    return AccountApiService(
      baseUrl: 'http://test.local',
      google: _NoGoogle(),
      client: MockClient((request) async {
        requests.add(request);
        return switch (request.url.path) {
          '/api/accounts/csrf/' => _json({'csrfToken': 'csrf-baru'}),
          '/api/accounts/login/' => _json(
            {'csrfToken': 'csrf-login', 'profile': _profile},
            headers: {'set-cookie': 'sessionid=sesi-1; Path=/; HttpOnly'},
          ),
          '/api/accounts/logout/' => _json({'detail': 'Keluar.'}),
          _ => _json(
            {'ok': true},
            headers: {'set-cookie': 'csrftoken=rahasia-2; Path=/'},
          ),
        };
      }),
    );
  }

  test(
    'moduleClient sends the login session to other modules\' APIs',
    () async {
      final accounts = api();
      await accounts.login(username: 'noew', password: 'Rahasia-2026');
      final client = accounts.moduleClient();

      await client.get(Uri.parse(_posts));
      expect(requests.last.headers['Cookie'], contains('sessionid=sesi-1'));
      // GET tidak butuh token CSRF.
      expect(requests.last.headers.containsKey('X-CSRFToken'), isFalse);

      await client.post(
        Uri.parse(_posts),
        headers: {'Cookie': 'tema=terang'},
        body: '{}',
      );
      expect(requests.last.headers['X-CSRFToken'], 'csrf-login');
      expect(
        requests.last.headers['Cookie'],
        allOf(contains('tema=terang'), contains('sessionid=sesi-1')),
      );

      // Cookie baru dari modul lain tetap disimpan oleh sesi akun.
      expect(accounts.sessionCookies['csrftoken'], 'rahasia-2');

      // Menutup client modul tidak memutus koneksi akun.
      client.close();
      await accounts.logout();
      expect(requests.last.url.path, '/api/accounts/logout/');
    },
  );

  test('moduleClient asks Django for a CSRF token before a write', () async {
    final accounts = api();

    await accounts.moduleClient().delete(Uri.parse('${_posts}12/'));

    expect(requests.map((r) => r.url.path), [
      '/api/accounts/csrf/',
      '/api/profile-post/posts/12/',
    ]);
    expect(requests.last.headers['X-CSRFToken'], 'csrf-baru');
  });

  test(
    'moduleClient restores persisted cookies before first request',
    () async {
      final memory = _MemorySessionStorage(
        const PersistedAccountSession(
          cookies: {'sessionid': 'persisted-sess', 'csrftoken': 'persisted-c'},
          csrfToken: 'persisted-csrf',
        ),
      );
      final captured = <http.Request>[];
      final accounts = AccountApiService(
        baseUrl: 'http://test.local',
        google: _NoGoogle(),
        sessionStorage: memory,
        client: MockClient((request) async {
          captured.add(request);
          return _json({'ok': true});
        }),
      );

      await accounts.moduleClient().post(Uri.parse(_posts), body: '{}');
      expect(
        captured.single.headers['Cookie'],
        contains('sessionid=persisted-sess'),
      );
      expect(captured.single.headers['X-CSRFToken'], 'persisted-csrf');
    },
  );

  test(
    'moduleClient restores persisted cookies before first request',
    () async {
      final memory = _MemorySessionStorage(
        const PersistedAccountSession(
          cookies: {'sessionid': 'persisted-sess', 'csrftoken': 'persisted-c'},
          csrfToken: 'persisted-csrf',
        ),
      );
      final captured = <http.Request>[];
      final accounts = AccountApiService(
        baseUrl: 'http://test.local',
        google: _NoGoogle(),
        sessionStorage: memory,
        client: MockClient((request) async {
          captured.add(request);
          return _json({'ok': true});
        }),
      );

      await accounts.moduleClient().post(Uri.parse(_posts), body: '{}');
      expect(
        captured.single.headers['Cookie'],
        contains('sessionid=persisted-sess'),
      );
      expect(captured.single.headers['X-CSRFToken'], 'persisted-csrf');
    },
  );
}

class _MemorySessionStorage implements AccountSessionStorage {
  _MemorySessionStorage(this._session);
  PersistedAccountSession? _session;

  @override
  Future<void> clear() async => _session = null;

  @override
  Future<PersistedAccountSession?> read() async => _session;

  @override
  Future<void> write(PersistedAccountSession session) async =>
      _session = session;
}
