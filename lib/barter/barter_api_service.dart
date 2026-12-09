import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

// Endpoint DRF list & create barang (lihat add_items/urls.py di Django).
// Base URL-nya ditentukan di barter_config.dart.
const String barterListPath = '/add_items/api/barter/';

/// Error dari API barter, dengan pesan yang bisa langsung ditampilkan ke user.
class BarterApiException implements Exception {
  const BarterApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Data sesi login Django yang dipakai untuk request yang butuh login.
///
/// Diisi dari sistem login kelompok (AccountApiService milik modul accounts),
/// bukan dibuat sendiri oleh Main Page.
class BarterAuth {
  const BarterAuth({this.cookieHeader, this.csrfToken, this.username});

  /// Isi header `Cookie` (berisi sessionid & csrftoken). Di web null,
  /// karena cookie dikirim otomatis oleh browser.
  final String? cookieHeader;

  /// Nilai cookie `csrftoken`, dikirim lewat header `X-CSRFToken` karena
  /// SessionAuthentication DRF mewajibkan CSRF untuk POST/PATCH/DELETE.
  final String? csrfToken;

  /// Username yang sedang login (kalau dikirim oleh endpoint login).
  final String? username;
}

typedef BarterAuthProvider = Future<BarterAuth?> Function();

/// Service untuk semua request Main Page ke Django REST Framework.
class BarterApiService {
  BarterApiService({
    http.Client? client,
    required String baseUrl,
    this.timeout = const Duration(seconds: 15),
    this.authProvider,
  }) : _client = client ?? http.Client(),
       baseUrl = baseUrl.endsWith('/')
           ? baseUrl.substring(0, baseUrl.length - 1)
           : baseUrl;

  final http.Client _client;
  final String baseUrl;
  final Duration timeout;
  final BarterAuthProvider? authProvider;

  Uri get _listUri => Uri.parse('$baseUrl$barterListPath');

  /// Sesi login saat ini, atau null kalau belum login.
  Future<BarterAuth?> currentAuth() async {
    final provider = authProvider;
    if (provider == null) return null;
    try {
      return await provider();
    } catch (_) {
      return null;
    }
  }

  void close() => _client.close();

  /// READ: GET /add_items/api/barter/ -> daftar barang (JSON list).
  Future<List<Map<String, dynamic>>> fetchItems() async {
    final headers = await _headers();
    final response = await _send(() => _client.get(_listUri, headers: headers));

    if (response.statusCode != 200) {
      throw BarterApiException(
        _messageForStatus(response.statusCode),
        statusCode: response.statusCode,
      );
    }

    final decoded = _decodeJson(response);
    // DRF bisa balikin list langsung, atau {"results": [...]} kalau pakai pagination.
    final rawList = decoded is List
        ? decoded
        : (decoded is Map && decoded['results'] is List
              ? decoded['results'] as List
              : null);

    if (rawList == null) {
      throw const BarterApiException('Format data dari server tidak sesuai.');
    }

    return rawList
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  /// READ: `GET /api/profile-post/posts/forum/` -> daftar item marketplace publik
  /// yang aktif di server Django (`RePair/profile_post/api_views.py`).
  Future<List<Map<String, dynamic>>> fetchForumPosts() async {
    final headers = await _headers();
    final uri = Uri.parse('$baseUrl/api/profile-post/posts/forum/');
    final response = await _send(() => _client.get(uri, headers: headers));

    if (response.statusCode != 200) {
      throw BarterApiException(
        _messageForStatus(response.statusCode),
        statusCode: response.statusCode,
      );
    }

    final decoded = _decodeJson(response);
    final rawList = decoded is Map ? decoded['forum_posts'] : null;
    if (rawList is! List) {
      throw const BarterApiException(
        'Format data forum dari server tidak sesuai.',
      );
    }

    return rawList
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  /// CREATE: POST /add_items/api/barter/ -> barang baru (HTTP 201).
  ///
  /// `owner` tidak dikirim: backend mengisinya dari user yang login.
  Future<Map<String, dynamic>> createItem(Map<String, dynamic> data) async {
    final headers = await _headers(write: true);
    final response = await _send(
      () => _client.post(_listUri, headers: headers, body: jsonEncode(data)),
    );

    if (response.statusCode != 201) {
      throw _writeError(response, 'menambahkan barang');
    }
    return _decodeObject(response);
  }

  /// UPDATE: `PATCH /add_items/api/barter/<uuid>/` -> barang terbaru (HTTP 200).
  ///
  /// Pakai PATCH (bukan PUT) supaya hanya field yang dikirim yang berubah.
  Future<Map<String, dynamic>> updateItem(
    String id,
    Map<String, dynamic> changes,
  ) async {
    final headers = await _headers(write: true);
    final response = await _send(
      () => _client.patch(
        _detailUri(id),
        headers: headers,
        body: jsonEncode(changes),
      ),
    );

    if (response.statusCode != 200) {
      throw _writeError(response, 'mengubah barang');
    }
    return _decodeObject(response);
  }

  /// DELETE: `DELETE /add_items/api/barter/<uuid>/` -> HTTP 204 (body kosong).
  Future<void> deleteItem(String id) async {
    final headers = await _headers(write: true);
    final response = await _send(
      () => _client.delete(_detailUri(id), headers: headers),
    );

    // 204 No Content: sukses, dan body sengaja tidak di-decode.
    if (response.statusCode == 204 || response.statusCode == 200) return;
    throw _writeError(response, 'menghapus barang');
  }

  Uri _detailUri(String id) =>
      Uri.parse('$baseUrl$barterListPath${Uri.encodeComponent(id)}/');

  Future<Map<String, String>> _headers({bool write = false}) async {
    final headers = <String, String>{'Accept': 'application/json'};
    final auth = await currentAuth();

    if (write) {
      headers['Content-Type'] = 'application/json; charset=UTF-8';
      // Django mengecek Referer untuk request HTTPS; browser menolak header ini di web.
      if (!kIsWeb) {
        headers['Referer'] = '$baseUrl/';
      }
    }
    if (auth != null) {
      final cookie = auth.cookieHeader;
      if (cookie != null && cookie.isNotEmpty) headers['Cookie'] = cookie;
      final csrf = auth.csrfToken;
      if (write && csrf != null && csrf.isNotEmpty) {
        headers['X-CSRFToken'] = csrf;
      }
    }
    return headers;
  }

  Map<String, dynamic> _decodeObject(http.Response response) {
    final decoded = _decodeJson(response);
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    throw BarterApiException(
      'Format data dari server tidak sesuai.',
      statusCode: response.statusCode,
    );
  }

  /// Ubah respons gagal (400/401/403/404/5xx) jadi pesan yang mudah dipahami.
  BarterApiException _writeError(http.Response response, String action) {
    final status = response.statusCode;
    dynamic body;
    try {
      body = jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      body = null;
    }

    if (status == 400 && body is Map) {
      final lines = <String>[];
      body.forEach((key, value) {
        final label = _fieldLabels[key] ?? key.toString();
        final text = value is List ? value.join(' ') : value.toString();
        lines.add('$label: $text');
      });
      return BarterApiException(
        lines.isEmpty ? 'Data tidak valid.' : lines.join('\n'),
        statusCode: status,
      );
    }

    final detail = body is Map
        ? (body['detail'] ?? body['message'])?.toString()
        : null;

    if (status == 401 ||
        (status == 403 &&
            detail != null &&
            detail.contains('credentials were not provided'))) {
      return BarterApiException(
        'Kamu harus login terlebih dahulu untuk $action.',
        statusCode: status,
      );
    }
    if (status == 403 && detail != null && detail.contains('CSRF')) {
      return BarterApiException(
        'Sesi login tidak valid (CSRF). Silakan logout lalu login ulang.',
        statusCode: status,
      );
    }
    if (status == 403) {
      return BarterApiException(
        detail ?? 'Kamu tidak punya akses untuk $action.',
        statusCode: status,
      );
    }
    if (status == 404) {
      return BarterApiException(
        'Barang tidak ditemukan. Mungkin sudah dihapus.',
        statusCode: status,
      );
    }
    if (status >= 300 && status < 400) {
      return BarterApiException(
        'Server meminta login ulang atau melengkapi profil di website.',
        statusCode: status,
      );
    }
    if (status >= 500) {
      return BarterApiException(
        'Server sedang bermasalah ($status). Coba lagi nanti.',
        statusCode: status,
      );
    }
    return BarterApiException(
      'Gagal $action (status $status).',
      statusCode: status,
    );
  }

  static const Map<String, String> _fieldLabels = {
    'title': 'Nama barang',
    'thumbnail': 'URL foto',
    'description': 'Deskripsi',
    'category': 'Kategori barang',
    'condition': 'Kondisi barang',
    'condition_percentage': 'Kondisi (%)',
    'shipping_method': 'Metode pengiriman',
    'status': 'Status',
    'item_year': 'Tahun barang',
    'item_replacement': 'Barang yang diinginkan',
    'item_location': 'Lokasi',
    'location_code': 'Kode lokasi',
    'non_field_errors': 'Error',
    'detail': 'Error',
  };

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      return await request().timeout(timeout);
    } on TimeoutException {
      throw const BarterApiException(
        'Server tidak merespons. Periksa koneksi lalu coba lagi.',
      );
    } catch (_) {
      // Contoh: server Django mati, salah alamat, atau diblok CORS (web).
      throw BarterApiException(
        'Tidak dapat terhubung ke server.\n'
        'Pastikan server Django berjalan di $baseUrl',
      );
    }
  }

  dynamic _decodeJson(http.Response response) {
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw BarterApiException(
        'Respons server bukan JSON yang valid.',
        statusCode: response.statusCode,
      );
    }
  }

  String _messageForStatus(int statusCode) {
    if (statusCode == 404) {
      return 'Data atau endpoint barang tidak ditemukan (404).';
    }
    if (statusCode >= 500) {
      return 'Server sedang bermasalah ($statusCode). Coba lagi nanti.';
    }
    return 'Gagal memuat data (status $statusCode).';
  }
}
