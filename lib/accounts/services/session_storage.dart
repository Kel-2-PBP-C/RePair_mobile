import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persisted session cookies and CSRF token for a single Django backend URL.
class PersistedAccountSession {
  const PersistedAccountSession({required this.cookies, this.csrfToken});

  final Map<String, String> cookies;
  final String? csrfToken;
}

/// Persistence contract used by `AccountApiService` on mobile/desktop.
abstract interface class AccountSessionStorage {
  Future<PersistedAccountSession?> read();

  Future<void> write(PersistedAccountSession session);

  Future<void> clear();
}

/// Stores session cookies and CSRF tokens in `SharedPreferences` keyed by
/// [baseUrl], so sessions survive app restarts without leaking across servers.
class SharedPreferencesSessionStorage implements AccountSessionStorage {
  SharedPreferencesSessionStorage({required String baseUrl})
    : _storageKey = '$_keyPrefix${Uri.encodeComponent(baseUrl)}';

  static const _keyPrefix = 'repair.account_session.v1.';

  final String _storageKey;

  Future<SharedPreferences?> _prefsOrNull() async {
    try {
      return await SharedPreferences.getInstance();
    } on FlutterError {
      // Pure Dart `test()` without `TestWidgetsFlutterBinding` runs in memory.
      return null;
    } on MissingPluginException {
      // Widget tests without a platform channel run safely in memory only.
      return null;
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<PersistedAccountSession?> read() async {
    final prefs = await _prefsOrNull();
    if (prefs == null) return null;
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final cookies = <String, String>{};
      final rawCookies = decoded['cookies'];
      if (rawCookies is Map) {
        for (final entry in rawCookies.entries) {
          final key = entry.key?.toString().trim() ?? '';
          final value = entry.value?.toString() ?? '';
          if (key.isNotEmpty && value.isNotEmpty) {
            cookies[key] = value;
          }
        }
      }
      final rawCsrf = decoded['csrfToken'];
      final csrfToken = rawCsrf is String && rawCsrf.isNotEmpty
          ? rawCsrf
          : null;
      if (cookies.isEmpty && csrfToken == null) return null;
      return PersistedAccountSession(cookies: cookies, csrfToken: csrfToken);
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> write(PersistedAccountSession session) async {
    final hasCsrf = session.csrfToken != null && session.csrfToken!.isNotEmpty;
    if (session.cookies.isEmpty && !hasCsrf) {
      await clear();
      return;
    }
    final prefs = await _prefsOrNull();
    if (prefs == null) return;
    await prefs.setString(
      _storageKey,
      jsonEncode({
        'cookies': session.cookies,
        if (hasCsrf) 'csrfToken': session.csrfToken,
      }),
    );
  }

  @override
  Future<void> clear() async {
    final prefs = await _prefsOrNull();
    if (prefs == null) return;
    await prefs.remove(_storageKey);
  }
}
