import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class CartException implements Exception {
  CartException(this.message);
  final String message;

  @override
  String toString() => message;
}

class CartRepository {
  CartRepository({required this.baseUrl, this.getToken, http.Client? client})
    : _client = client ?? http.Client();

  static const Duration _timeout = Duration(seconds: 15);

  final String baseUrl;
  final Future<String?> Function()? getToken;
  final http.Client _client;

  String get _trimmedBaseUrl => baseUrl.endsWith('/')
      ? baseUrl.substring(0, baseUrl.length - 1)
      : baseUrl;

  Future<void> add(String barterId) async {
    final token = await getToken?.call();
    final http.Response res;
    try {
      res = await _client
          .post(
            Uri.parse('$_trimmedBaseUrl/api/v1/cart/'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              if (!kIsWeb) 'Referer': '$_trimmedBaseUrl/',
              if (token != null) 'Authorization': 'Token $token',
            },
            body: jsonEncode({'barter': barterId}),
          )
          .timeout(_timeout);
    } on TimeoutException {
      throw CartException('Koneksi ke server habis waktu. Silakan coba lagi.');
    } catch (e) {
      debugPrint('cart error: $e');
      throw CartException('Tidak bisa terhubung ke server.');
    }

    if (res.statusCode == 200 || res.statusCode == 201) return;

    dynamic body;
    try {
      body = jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {
      body = null;
    }
    final detail = body is Map ? body['detail']?.toString() : null;

    if (res.statusCode == 401 || res.statusCode == 403) {
      throw CartException(detail ?? 'Silakan login terlebih dahulu.');
    }
    throw CartException(
      detail ?? 'Gagal menambah ke keranjang (kode ${res.statusCode}).',
    );
  }
}
