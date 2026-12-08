import 'dart:async';
import 'dart:convert';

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

/// Service untuk semua request Main Page ke Django REST Framework.
class BarterApiService {
  BarterApiService({
    http.Client? client,
    required String baseUrl,
    this.timeout = const Duration(seconds: 15),
  })  : _client = client ?? http.Client(),
        baseUrl = baseUrl.endsWith('/')
            ? baseUrl.substring(0, baseUrl.length - 1)
            : baseUrl;

  final http.Client _client;
  final String baseUrl;
  final Duration timeout;

  Uri get _listUri => Uri.parse('$baseUrl$barterListPath');

  /// READ: GET /add_items/api/barter/ -> daftar barang (JSON list).
  Future<List<Map<String, dynamic>>> fetchItems() async {
    final response = await _send(
      () => _client.get(_listUri, headers: {'Accept': 'application/json'}),
    );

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
