import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:repair_mobile/accounts/services/account_api_service.dart';
import 'package:repair_mobile/accounts/services/session_client.dart';

import '../models/cart_item.dart';

/// Parsed server cart item plus its persisted favorite flag.
class CartRemoteEntry {
  final CartItem item;
  final bool isFavorite;

  const CartRemoteEntry({required this.item, required this.isFavorite});
}

/// Exception raised when syncing or mutating cart items on Django fails.
class CartApiException implements Exception {
  CartApiException(this.message, {this.statusCode, this.isAuthError = false});

  final String message;
  final int? statusCode;
  final bool isAuthError;

  @override
  String toString() => message;
}

/// Live client for Django's `keranjang` API under `/api/v1/cart/`.
class CartApiService {
  CartApiService({String? baseUrl, http.Client? client, this.getToken})
    : baseUrl = _trimSlash(baseUrl ?? AccountApiService.defaultBaseUrl),
      _client = client ?? createSessionClient(),
      _ownsClient = client == null;

  static const Duration _timeout = Duration(seconds: 15);

  final String baseUrl;
  final Future<String?> Function()? getToken;
  final http.Client _client;
  final bool _ownsClient;

  static String _trimSlash(String url) =>
      url.endsWith('/') ? url.substring(0, url.length - 1) : url;

  void dispose() {
    if (_ownsClient) {
      _client.close();
    }
  }

  Future<Map<String, String>> _headers({bool jsonBody = false}) async {
    final token = (await getToken?.call())?.trim();
    return {
      'Accept': 'application/json',
      if (jsonBody) 'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Token $token',
    };
  }

  Future<http.Response> _send(
    Future<http.Response> Function() requestFn,
  ) async {
    try {
      return await requestFn().timeout(_timeout);
    } on TimeoutException {
      throw CartApiException(
        'Koneksi ke server habis waktu. Silakan coba lagi.',
      );
    } on http.ClientException {
      throw CartApiException('Tidak bisa terhubung ke server.');
    }
  }

  dynamic _decodeBody(http.Response response) {
    if (response.bodyBytes.isEmpty) return null;
    final text = utf8.decode(response.bodyBytes).trim();
    if (text.isEmpty) return null;
    try {
      return jsonDecode(text);
    } on FormatException {
      return null;
    }
  }

  String? _extractDetail(dynamic decoded) {
    if (decoded is! Map) return null;
    for (final key in const ['detail', 'message', 'error']) {
      final value = decoded[key]?.toString().trim() ?? '';
      if (value.isNotEmpty) return value;
    }
    return null;
  }

  Never _throwHttpError(http.Response response, {required String fallback}) {
    final decoded = _decodeBody(response);
    final detail = _extractDetail(decoded);
    final code = response.statusCode;
    if (code == 401 || code == 403) {
      throw CartApiException(
        detail ?? 'Silakan login terlebih dahulu.',
        statusCode: code,
        isAuthError: true,
      );
    }
    if (code == 404) {
      throw CartApiException(
        detail ?? 'Barang tidak ditemukan di keranjang server.',
        statusCode: code,
      );
    }
    throw CartApiException(
      detail ?? '$fallback (kode $code).',
      statusCode: code,
    );
  }

  /// Fetches saved cart items via `GET /api/v1/cart/`.
  Future<List<CartRemoteEntry>> fetchItems() async {
    final uri = Uri.parse('$baseUrl/api/v1/cart/');
    final headers = await _headers();
    final response = await _send(() => _client.get(uri, headers: headers));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      _throwHttpError(response, fallback: 'Gagal memuat keranjang');
    }

    final decoded = _decodeBody(response);
    final rawList = decoded is List
        ? decoded
        : (decoded is Map && decoded['results'] is List
              ? decoded['results'] as List
              : null);
    if (rawList == null) {
      throw CartApiException('Format data keranjang server tidak valid.');
    }

    final entries = <CartRemoteEntry>[];
    for (final raw in rawList) {
      if (raw is! Map) continue;
      final map = Map<String, dynamic>.from(raw);
      final item = CartItem.fromApiJson(map, baseUrl: baseUrl);
      if (item.id.isEmpty) continue;
      entries.add(
        CartRemoteEntry(item: item, isFavorite: map['is_favorite'] == true),
      );
    }
    return entries;
  }

  /// Sets favorite status on server via `POST /api/v1/cart/<barterId>/favorite/`.
  Future<bool> setFavorite(String barterId, {required bool isFavorite}) async {
    final uri = Uri.parse(
      '$baseUrl/api/v1/cart/${Uri.encodeComponent(barterId)}/favorite/',
    );
    final headers = await _headers(jsonBody: true);
    final response = await _send(
      () => _client.post(
        uri,
        headers: headers,
        body: jsonEncode({'is_favorite': isFavorite}),
      ),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      _throwHttpError(response, fallback: 'Gagal memperbarui favorit');
    }

    final decoded = _decodeBody(response);
    if (decoded is Map && decoded['is_favorite'] is bool) {
      return decoded['is_favorite'] as bool;
    }
    return isFavorite;
  }

  /// Removes a saved item via `DELETE /api/v1/cart/<barterId>/`.
  Future<void> removeItem(String barterId) async {
    final uri = Uri.parse(
      '$baseUrl/api/v1/cart/${Uri.encodeComponent(barterId)}/',
    );
    final headers = await _headers();
    final response = await _send(() => _client.delete(uri, headers: headers));

    if (response.statusCode == 204 ||
        (response.statusCode >= 200 && response.statusCode < 300)) {
      return;
    }
    _throwHttpError(
      response,
      fallback: 'Gagal menghapus barang dari keranjang',
    );
  }
}
