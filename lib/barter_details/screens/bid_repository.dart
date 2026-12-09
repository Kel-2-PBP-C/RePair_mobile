import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:repair_mobile/barter_details/models/bid_response.dart';

class BidException implements Exception {
  BidException(this.message);
  final String message;

  @override
  String toString() => message;
}

class BidRepository {
  BidRepository({
    required this.baseUrl,
    this.getToken,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String baseUrl;
  final Future<String?> Function()? getToken;
  final http.Client _client;

  Future<Bid> submit(BidRequest request) async {
    final token = await getToken?.call();
    final http.Response res;
    try {
      res = await _client.post(
        Uri.parse('$baseUrl/api/v1/bids/'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Token $token',
        },
        body: jsonEncode(request.toJson()),
      );
    } catch (e) {
      debugPrint('bid error: $e');
      throw BidException('Tidak bisa terhubung ke server.');
    }

    dynamic body;
    try {
      body = res.body.isEmpty ? null : jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {
      body = null;
    }

    if (res.statusCode == 201 && body is Map<String, dynamic>) {
      return Bid.fromJson(body);
    }
    throw BidException(_errorMessage(res.statusCode, body));
  }

  String _errorMessage(int status, dynamic body) {
    if (status == 401 || status == 403) {
      final detail = body is Map ? body['detail']?.toString() : null;
      return detail ?? 'Silakan login terlebih dahulu.';
    }
    if (body is Map && body.isNotEmpty) {
      if (body['detail'] != null) return body['detail'].toString();
      final entry = body.entries.first;
      final value = entry.value is List && (entry.value as List).isNotEmpty
          ? (entry.value as List).first
          : entry.value;
      return entry.key == 'non_field_errors'
          ? value.toString()
          : '${entry.key}: $value';
    }
    return 'Gagal mengajukan penawaran (kode $status).';
  }
}