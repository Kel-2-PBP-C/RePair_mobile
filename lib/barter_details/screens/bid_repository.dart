import 'dart:async';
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
  BidRepository({required this.baseUrl, this.getToken, http.Client? client})
    : _client = client ?? http.Client();

  static const Duration _timeout = Duration(seconds: 15);

  final String baseUrl;
  final Future<String?> Function()? getToken;
  final http.Client _client;

  String get _trimmedBaseUrl => baseUrl.endsWith('/')
      ? baseUrl.substring(0, baseUrl.length - 1)
      : baseUrl;

  Future<http.Response> _send(
    Future<http.Response> Function() requestFn,
  ) async {
    try {
      return await requestFn().timeout(_timeout);
    } on TimeoutException {
      throw BidException('Koneksi ke server habis waktu. Silakan coba lagi.');
    } catch (e) {
      debugPrint('bid error: $e');
      throw BidException('Tidak bisa terhubung ke server.');
    }
  }

  Map<String, String> _apiHeaders(
    String? token, {
    bool includeJsonBody = true,
  }) {
    return <String, String>{
      'Accept': 'application/json',
      if (includeJsonBody) 'Content-Type': 'application/json',
      if (!kIsWeb) 'Referer': '$_trimmedBaseUrl/',
      if (token != null && token.isNotEmpty) 'Authorization': 'Token $token',
    };
  }

  /// Fetches the current user's non-rejected bid for [targetId] when the detail
  /// endpoint does not yet return `my_offer` directly.
  Future<Bid?> fetchMyBidForTarget(String targetId) async {
    try {
      final token = await getToken?.call();
      final uri = Uri.parse('$_trimmedBaseUrl/api/v1/bids/')
          .replace(queryParameters: {'target': targetId, 'mine': '1'});
      final res = await _client
          .get(uri, headers: _apiHeaders(token, includeJsonBody: false))
          .timeout(_timeout);
      if (res.statusCode != 200) return null;
      final decoded = _decodeBody(res);
      final items = decoded is List
          ? decoded
          : (decoded is Map && decoded['results'] is List
                ? decoded['results'] as List
                : null);
      if (items == null || items.isEmpty) return null;
      for (final raw in items.whereType<Map>()) {
        final bid = Bid.fromJson(Map<String, dynamic>.from(raw));
        if (bid.status != BidStatus.rejected) {
          return bid;
        }
      }
    } catch (_) {
      // Optional legacy-backend check; failures should not block detail loading.
    }
    return null;
  }

  Future<Bid> submit(BidRequest request) async {
    final token = await getToken?.call();
    final apiHeaders = _apiHeaders(token);

    final res = await _send(
      () => _client.post(
        Uri.parse('$_trimmedBaseUrl/api/v1/bids/'),
        headers: apiHeaders,
        body: jsonEncode(request.toJson()),
      ),
    );

    if (res.statusCode == 404) {
      if (kIsWeb) {
        throw BidException(
          'Endpoint penawaran (/api/v1/bids/) mengembalikan 404 di server. '
          'Pastikan backend Django RePair sudah diperbarui (git pull & migrate).',
        );
      }
      return _submitWebAjaxFallback(request, token: token);
    }

    final body = _decodeBody(res);
    if (res.statusCode == 200 || res.statusCode == 201) {
      if (body is Map<String, dynamic>) {
        return Bid.fromJson(body);
      }
      throw BidException('Respon server tidak valid. Silakan login kembali.');
    }
    throw BidException(_errorMessage(res.statusCode, body));
  }

  /// Updates an existing pending bid owned by the signed-in user.
  Future<Bid> updateBid(String bidId, BidRequest request) async {
    final token = await getToken?.call();
    final payload = Map<String, dynamic>.from(request.toJson())
      ..remove('target');
    final res = await _send(
      () => _client.patch(
        Uri.parse(
          '$_trimmedBaseUrl/api/v1/bids/${Uri.encodeComponent(bidId)}/',
        ),
        headers: _apiHeaders(token),
        body: jsonEncode(payload),
      ),
    );

    if (res.statusCode == 404) {
      if (kIsWeb) {
        throw BidException(
          'Penawaran tidak ditemukan atau endpoint belum diperbarui.',
        );
      }
      return _submitWebAjaxFallback(request, token: token);
    }

    final body = _decodeBody(res);
    if (res.statusCode == 200 || res.statusCode == 201) {
      if (body is Map<String, dynamic>) {
        return Bid.fromJson(body);
      }
      throw BidException('Respon server tidak valid. Silakan login kembali.');
    }
    throw BidException(_errorMessage(res.statusCode, body));
  }

  /// Cancels (deletes) an existing pending bid owned by the signed-in user.
  Future<void> cancelBid(String bidId, {required String targetId}) async {
    final token = await getToken?.call();
    final res = await _send(
      () => _client.delete(
        Uri.parse(
          '$_trimmedBaseUrl/api/v1/bids/${Uri.encodeComponent(bidId)}/',
        ),
        headers: _apiHeaders(token, includeJsonBody: false),
      ),
    );

    if (res.statusCode == 200 || res.statusCode == 204) return;

    if (res.statusCode == 404 && !kIsWeb) {
      final fallbackRes = await _send(
        () => _client.post(
          Uri.parse(
            '$_trimmedBaseUrl/barter/${Uri.encodeComponent(targetId)}/bid/cancel/',
          ),
          headers: {
            ..._apiHeaders(token, includeJsonBody: false),
            'X-Requested-With': 'XMLHttpRequest',
          },
        ),
      );
      if (fallbackRes.statusCode == 200 || fallbackRes.statusCode == 204) {
        return;
      }
      throw BidException(
        _errorMessage(fallbackRes.statusCode, _decodeBody(fallbackRes)),
      );
    }

    throw BidException(_errorMessage(res.statusCode, _decodeBody(res)));
  }

  /// Live PWS deployments expose `POST /barter/<uuid>/bid/` (form-encoded
  /// Django AJAX view creating `BarterOffer`) when `/api/v1/bids/` returns 404.
  Future<Bid> _submitWebAjaxFallback(
    BidRequest request, {
    String? token,
  }) async {
    final location =
        request.replacementLocation != null &&
            request.replacementLocation!.trim().isNotEmpty
        ? request.replacementLocation!.trim()
        : 'Kota Depok, Jawa Barat';
    final locationCode =
        request.replacementLocationCode != null &&
            request.replacementLocationCode!.trim().isNotEmpty
        ? request.replacementLocationCode!.trim()
        : '3276';
    final category =
        request.replacementCategory != null &&
            request.replacementCategory!.trim().isNotEmpty
        ? request.replacementCategory!.trim()
        : 'hobi';
    final condition = request.condition.trim().isNotEmpty
        ? request.condition.trim()
        : BidCondition.good;

    final res = await _send(
      () => _client.post(
        Uri.parse(
          '$_trimmedBaseUrl/barter/${Uri.encodeComponent(request.target)}/bid/',
        ),
        headers: {
          'Accept': 'application/json',
          'X-Requested-With': 'XMLHttpRequest',
          if (!kIsWeb) 'Referer': '$_trimmedBaseUrl/',
          if (token != null) 'Authorization': 'Token $token',
        },
        body: <String, String>{
          'replacement_type': request.replacementType,
          'replacement_item': request.replacementItem,
          'replacement_description': request.replacementDescription,
          'replacement_thumbnail': request.replacementThumbnail ?? '',
          'replacement_location': location,
          'replacement_location_code': locationCode,
          'replacement_category': category,
          'condition': condition,
        },
      ),
    );

    final body = _decodeBody(res);
    if (res.statusCode == 200 || res.statusCode == 201) {
      if (body is Map<String, dynamic> && body.containsKey('id')) {
        return Bid.fromJson(body);
      }
      return Bid(
        id: 'bid-${DateTime.now().millisecondsSinceEpoch}',
        target: request.target,
        replacementType: request.replacementType,
        replacementItem: request.replacementItem,
        replacementDescription: request.replacementDescription,
        replacementThumbnail: request.replacementThumbnail ?? '',
        replacementLocation: location,
        replacementLocationCode: locationCode,
        replacementCategory: category,
        itemYear: request.itemYear,
        condition: condition,
        status: BidStatus.pending,
        createdAt: DateTime.now(),
      );
    }
    throw BidException(_errorMessage(res.statusCode, body));
  }

  dynamic _decodeBody(http.Response res) {
    try {
      return res.body.isEmpty ? null : jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {
      return null;
    }
  }

  String _errorMessage(int status, dynamic body) {
    if (status == 401 || status == 403) {
      final detail = body is Map
          ? (body['detail'] ?? body['message'])?.toString()
          : null;
      return detail ?? 'Silakan login terlebih dahulu.';
    }
    if (body is Map && body.isNotEmpty) {
      if (body['detail'] != null) return body['detail'].toString();
      if (body['message'] != null) return body['message'].toString();
      final errors = body['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final firstField = errors.entries.first;
        final fieldErrors = firstField.value;
        if (fieldErrors is List && fieldErrors.isNotEmpty) {
          final firstError = fieldErrors.first;
          if (firstError is Map && firstError['message'] != null) {
            return '${firstField.key}: ${firstError['message']}';
          }
          return '${firstField.key}: $firstError';
        }
      }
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
