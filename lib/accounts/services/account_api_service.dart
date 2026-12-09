import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/account_profile.dart';
import '../models/account_settings.dart';
import 'google_sign_in_client.dart';
import 'region_service.dart';
import 'session_client.dart';
import 'settings_service.dart';

class AccountApiException implements Exception {
  const AccountApiException(this.message, {this.sessionExpired = false});

  final String message;

  /// True when Django no longer recognises the session and the user must log in.
  final bool sessionExpired;

  @override
  String toString() => message;
}

/// Operations the accounts screens need; tests replace it with a fake.
abstract interface class AccountService {
  Future<AccountProfile?> getProfile();

  /// Creates the account and signs it in, like [login]. Register asks only
  /// for a username and password; the email is added later in Profil &
  /// Pengaturan.
  Future<AccountProfile> register({
    required String username,
    required String password,
  });

  Future<AccountProfile> login({
    required String username,
    required String password,
  });

  /// Signs in with the chosen Google account; null when the picker is closed.
  /// [AccountProfile.isNewAccount] says whether Google just created it.
  Future<AccountProfile?> loginWithGoogle();

  Future<AccountProfile> updateProfile({
    required String fullName,
    required String domicile,
    required String socialContact,
  });

  /// Lengkapi Profil: saves username, location and preferred categories.
  Future<AccountProfile> completeProfile({
    required String username,
    required String domicile,
    required String domicileCode,
    required List<String> categories,
  });

  /// Lewati Dulu: finishes Lengkapi Profil without saving anything.
  Future<AccountProfile> skipProfileCompletion();

  Future<void> logout();

  void close();
}

/// Django REST Framework client for `/api/accounts/`.
///
/// Django keeps the login in its session cookie. On Android/iOS/desktop this
/// class stores the cookies itself; on Flutter Web the browser does it. Every
/// POST/PUT sends the CSRF token Django returned in JSON as `X-CSRFToken`.
class AccountApiService
    implements AccountService, RegionService, SettingsService {
  AccountApiService({
    String? baseUrl,
    http.Client? client,
    GoogleSignInClient? google,
  }) : baseUrl = _trimSlash(baseUrl ?? defaultBaseUrl),
       _client = client ?? createSessionClient(),
       _ownsClient = client == null,
       _google = google ?? deviceGoogleSignIn;

  static const String productionBaseUrl =
      'https://noe-andrew-repair.pws.cs.ui.ac.id';
  static const Duration _timeout = Duration(seconds: 15);

  /// `--dart-define=API_BASE_URL=...` wins; otherwise debug builds talk to
  /// `runserver` on the laptop (10.0.2.2 from the Android emulator).
  static String get defaultBaseUrl {
    const fromEnvironment = String.fromEnvironment('API_BASE_URL');
    if (fromEnvironment.isNotEmpty) return fromEnvironment;
    if (kReleaseMode) return productionBaseUrl;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://localhost:8000';
  }

  final String baseUrl;
  final http.Client _client;
  final bool _ownsClient;
  final Map<String, String> _cookies = {};
  final GoogleSignInClient _google;
  String? _csrfToken;
  AccountProfile? _currentProfile;
  bool _googleSession = false;

  /// Last profile returned by login/session restore, cleared on sign-out.
  AccountProfile? get currentProfile => _currentProfile;

  /// Latest CSRF token received from Django for the active session.
  String? get csrfToken => _csrfToken;

  /// Ensures a CSRF token is loaded for the active session.
  Future<String?> ensureCsrfToken() async {
    await _ensureCsrfToken();
    return _csrfToken;
  }

  /// Session cookies for other modules' HTTP clients (empty on Flutter Web,
  /// where the browser attaches them automatically).
  Map<String, String> get sessionCookies => Map.unmodifiable(_cookies);

  /// An HTTP client for the other modules' Django APIs (e.g. profile-post)
  /// that rides on this login: it sends the session cookie, and every
  /// POST/PUT/PATCH/DELETE carries the CSRF token Django gave this session.
  http.Client moduleClient() => _ModuleClient(this);

  @override
  Future<AccountProfile?> getProfile() async {
    final response = await _send('GET', 'profile/');
    if (response.statusCode == 401) {
      _currentProfile = null;
      return null;
    }
    final profile = _profileFrom(
      _expectSuccess(response, 'Profil belum dapat dimuat.'),
    );
    _currentProfile = profile;
    return profile;
  }

  @override
  Future<AccountProfile> register({
    required String username,
    required String password,
  }) async {
    final response = await _send('POST', 'register/', {
      'username': username,
      'password': password,
    });
    return _signedIn(_expectSuccess(response, 'Akun belum dapat dibuat.'));
  }

  @override
  Future<AccountProfile> login({
    required String username,
    required String password,
  }) async {
    final response = await _send('POST', 'login/', {
      'username': username,
      'password': password,
    });
    return _signedIn(_expectSuccess(response, 'Login gagal.'));
  }

  @override
  Future<AccountProfile?> loginWithGoogle() async {
    final credential = await _google.signIn();
    if (credential == null) return null;
    final response = await _send('POST', 'google/', credential.toJson());
    final profile = _signedIn(_expectSuccess(response, 'Login Google gagal.'));
    _googleSession = true;
    return profile;
  }

  @override
  Future<AccountProfile> updateProfile({
    required String fullName,
    required String domicile,
    required String socialContact,
  }) async {
    final response = await _send('PUT', 'profile/', {
      'full_name': fullName,
      'domicile': domicile,
      'social_contact': socialContact,
    });
    final profile = _profileFrom(
      _expectSuccess(response, 'Profil belum dapat disimpan.'),
    );
    _currentProfile = profile;
    return profile;
  }

  @override
  Future<AccountProfile> completeProfile({
    required String username,
    required String domicile,
    required String domicileCode,
    required List<String> categories,
  }) async {
    final response = await _send('POST', 'profile/complete/', {
      'username': username,
      'domicile': domicile,
      'domicile_code': domicileCode,
      'preferred_categories': categories,
    });
    final profile = _profileFrom(
      _expectSuccess(response, 'Profil belum dapat disimpan.'),
    );
    _currentProfile = profile;
    return profile;
  }

  @override
  Future<AccountProfile> skipProfileCompletion() async {
    final response = await _send('POST', 'profile/skip/');
    final profile = _profileFrom(
      _expectSuccess(response, 'Belum dapat melanjutkan.'),
    );
    _currentProfile = profile;
    return profile;
  }

  @override
  Future<List<RegionOption>> searchRegions(String query) async {
    final response = await _send(
      'GET',
      'regions/?q=${Uri.encodeQueryComponent(query)}',
    );
    final results = _expectSuccess(
      response,
      'Pilihan kota belum tersedia.',
    )['results'];
    return [
      if (results is List)
        for (final result in results)
          if (result case {'code': String code, 'label': String label})
            RegionOption(code: code, label: label),
    ];
  }

  @override
  Future<AccountSettings> getSettings() async {
    final response = await _send('GET', 'settings/');
    return _settingsFrom(
      _expectSuccess(response, 'Profil & Pengaturan belum dapat dimuat.'),
    );
  }

  @override
  Future<SettingsUpdate> saveProfile({
    required String username,
    required String fullName,
    required String email,
    required String domicile,
    required String domicileCode,
    required List<String> categories,
    required String birthDate,
    required String socialContact,
  }) async {
    final response = await _send('PUT', 'settings/profile/', {
      'username': username,
      'full_name': fullName,
      'email': email,
      'domicile': domicile,
      'domicile_code': domicileCode,
      'preferred_categories': categories,
      'birth_date': birthDate,
      'social_contact': socialContact,
    });
    return _settingsUpdate(response, 'Profil belum dapat disimpan.');
  }

  @override
  Future<SettingsUpdate> savePreferences({
    required bool emailNotifications,
    required bool profileVisibility,
    required String language,
  }) async {
    final response = await _send('PUT', 'settings/preferences/', {
      'email_notifications': emailNotifications,
      'profile_visibility': profileVisibility,
      'language': language,
    });
    return _settingsUpdate(response, 'Preferensi belum dapat disimpan.');
  }

  @override
  Future<SettingsUpdate> changePassword({
    required String oldPassword,
    required String newPassword,
    required String confirmation,
  }) async {
    // Nama field mengikuti PasswordChangeForm Django.
    final response = await _send('POST', 'settings/password/', {
      'old_password': oldPassword,
      'new_password1': newPassword,
      'new_password2': confirmation,
    });
    return _settingsUpdate(response, 'Password belum dapat diubah.');
  }

  @override
  Future<String?> deleteAccount({String? password}) async {
    final Map<String, Object?> body;
    if (password != null) {
      body = {'password': password, 'confirm': true};
    } else {
      // Akun Google tanpa password memilih ulang akun Google yang sama.
      final credential = await _google.signIn();
      if (credential == null) return null;
      _googleSession = true;
      body = {'confirm': true, ...credential.toJson()};
    }
    final Object? detail;
    try {
      final response = await _send('POST', 'settings/delete/', body);
      detail = _expectSuccess(response, 'Akun belum dapat dihapus.')['detail'];
    } on AccountApiException {
      // Akun Google yang salah dipilih: percobaan berikutnya membuka pemilih lagi.
      if (password == null) await _google.signOut();
      rethrow;
    }
    await _endSession();
    return detail is String ? detail : 'Akun berhasil dihapus.';
  }

  @override
  Future<void> logout() async {
    final response = await _send('POST', 'logout/');
    _expectSuccess(response, 'Gagal mengakhiri sesi.');
    await _endSession();
  }

  /// Forgets the Django session; the next POST asks for a new CSRF token.
  Future<void> _endSession() async {
    _cookies.clear();
    _csrfToken = null;
    _currentProfile = null;
    if (_googleSession) {
      _googleSession = false;
      await _google.signOut();
    }
  }

  @override
  void close() {
    if (_ownsClient) _client.close();
  }

  Future<http.Response> _send(
    String method,
    String path, [
    Map<String, Object?>? body,
  ]) async {
    final unsafe = method != 'GET';
    if (unsafe) await _ensureCsrfToken();
    var response = await _request(method, path, body);
    if (unsafe && response.statusCode == 403 && _isCsrfFailure(response)) {
      // Token lama bisa hilang saat server dimulai ulang; ambil yang baru sekali.
      _csrfToken = null;
      await _ensureCsrfToken();
      response = await _request(method, path, body);
    }
    return response;
  }

  AccountProfile _signedIn(Map<String, dynamic> body) {
    // Django mengganti token CSRF setiap kali sesi login dibuat.
    _csrfToken = body['csrfToken'] as String?;
    final profile = _profileFrom(body['profile']);
    final resolved = body['new_account'] == true
        ? profile.asNewAccount()
        : profile;
    _currentProfile = resolved;
    // Hanya login Google yang mengirim new_account.
    return resolved;
  }

  Future<void> _ensureCsrfToken() async {
    if (_csrfToken != null) return;
    final response = await _request('GET', 'csrf/');
    _csrfToken =
        _expectSuccess(response, 'Token keamanan belum tersedia.')['csrfToken']
            as String?;
  }

  Future<http.Response> _request(
    String method,
    String path, [
    Map<String, Object?>? body,
  ]) async {
    final request = http.Request(
      method,
      Uri.parse('$baseUrl/api/accounts/$path'),
    )..headers['Accept'] = 'application/json';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    if (method != 'GET' && _csrfToken != null) {
      request.headers['X-CSRFToken'] = _csrfToken!;
    }
    if (!kIsWeb) {
      // Browser menolak header ini; di web cookie dan Origin diisi otomatis.
      request.headers['Referer'] = '$baseUrl/';
      if (_cookies.isNotEmpty) {
        request.headers['Cookie'] = _cookies.entries
            .map((cookie) => '${cookie.key}=${cookie.value}')
            .join('; ');
      }
    }

    try {
      final response = await http.Response.fromStream(
        await _client.send(request).timeout(_timeout),
      ).timeout(_timeout);
      _storeCookies(response);
      return response;
    } on TimeoutException {
      throw const AccountApiException(
        'Server tidak merespons. Silakan coba lagi.',
      );
    } on http.ClientException {
      throw AccountApiException(unreachableMessage(baseUrl));
    }
  }

  void _storeCookies(http.BaseResponse response) {
    for (final header
        in response.headersSplitValues['set-cookie'] ?? const []) {
      final pair = header.split(';').first;
      final separator = pair.indexOf('=');
      if (separator <= 0) continue;
      final name = pair.substring(0, separator).trim();
      final value = pair.substring(separator + 1).trim();
      if (value.isEmpty || value == '""') {
        _cookies.remove(name);
      } else {
        _cookies[name] = value;
      }
    }
  }

  Map<String, dynamic> _expectSuccess(http.Response response, String fallback) {
    final body = _decode(response);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body ?? const {};
    }
    if (response.statusCode == 401) {
      _cookies.remove('sessionid');
      _currentProfile = null;
      throw const AccountApiException(
        'Sesi berakhir. Silakan login kembali.',
        sessionExpired: true,
      );
    }
    final message = body == null ? '' : _errorMessage(body);
    throw AccountApiException(
      message.isNotEmpty ? message : '$fallback (kode ${response.statusCode})',
    );
  }

  static Map<String, dynamic>? _decode(http.Response response) {
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      return decoded is Map<String, dynamic> ? decoded : null;
    } on FormatException {
      return null;
    }
  }

  /// Flattens DRF errors (`detail`, `non_field_errors`, or per-field lists).
  static String _errorMessage(Map<String, dynamic> body) {
    final messages = <String>[];
    void collect(Object? value) {
      if (value is List) {
        value.forEach(collect);
      } else if (value is Map) {
        value.values.forEach(collect);
      } else if (value != null) {
        messages.add(value.toString());
      }
    }

    collect(body);
    return messages.join('\n');
  }

  static bool _isCsrfFailure(http.Response response) {
    final detail = _decode(response)?['detail'];
    return detail is String && detail.startsWith('CSRF Failed');
  }

  static AccountProfile _profileFrom(Object? json) {
    try {
      if (json is Map<String, dynamic>) return AccountProfile.fromJson(json);
    } on FormatException {
      // Ditangani di bawah dengan pesan yang sama.
    }
    throw const AccountApiException('Format profil dari server tidak sesuai.');
  }

  SettingsUpdate _settingsUpdate(http.Response response, String fallback) {
    final body = _expectSuccess(response, fallback);
    final detail = body['detail'];
    return (
      message: detail is String ? detail : 'Perubahan tersimpan.',
      settings: _settingsFrom(body['settings']),
    );
  }

  static AccountSettings _settingsFrom(Object? json) {
    try {
      if (json is Map<String, dynamic>) return AccountSettings.fromJson(json);
    } on FormatException {
      // Ditangani di bawah dengan pesan yang sama.
    }
    throw const AccountApiException(
      'Format pengaturan dari server tidak sesuai.',
    );
  }

  /// Saat debug, server yang tidak bisa dihubungi biasanya Django lokal yang
  /// belum dijalankan, bukan koneksi internet pengguna.
  static String unreachableMessage(String baseUrl) => kReleaseMode
      ? 'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.'
      : 'Server RePair di $baseUrl belum bisa dihubungi. Pastikan Django '
            'sudah berjalan (python manage.py runserver 0.0.0.0:8000), lalu '
            'tekan Coba lagi.';

  static String _trimSlash(String url) =>
      url.endsWith('/') ? url.substring(0, url.length - 1) : url;
}

/// See [AccountApiService.moduleClient].
class _ModuleClient extends http.BaseClient {
  _ModuleClient(this._accounts);

  final AccountApiService _accounts;

  static const _safeMethods = {'GET', 'HEAD', 'OPTIONS', 'TRACE'};

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final accounts = _accounts;
    if (!_safeMethods.contains(request.method.toUpperCase())) {
      await accounts._ensureCsrfToken();
      final token = accounts._csrfToken;
      if (token != null) request.headers['X-CSRFToken'] = token;
    }
    if (!kIsWeb && accounts._cookies.isNotEmpty) {
      // Cookie milik modul tetap dikirim; cookie sesi akun yang berlaku.
      final cookies = <String, String>{
        for (final pair in (request.headers['Cookie'] ?? '').split(';'))
          if (pair.indexOf('=') case final separator when separator > 0)
            pair.substring(0, separator).trim(): pair
                .substring(separator + 1)
                .trim(),
        ...accounts._cookies,
      };
      request.headers['Cookie'] = cookies.entries
          .map((cookie) => '${cookie.key}=${cookie.value}')
          .join('; ');
    }
    final response = await accounts._client.send(request);
    accounts._storeCookies(response);
    return response;
  }

  /// The connection belongs to [AccountApiService], which closes it.
  @override
  void close() {}
}
