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

  Future<http.Response> _sendPost(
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

  Future<Bid> submit(BidRequest request) async {
    final token = await getToken?.call();
    final apiHeaders = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (!kIsWeb) 'Referer': '$_trimmedBaseUrl/',
      if (token != null) 'Authorization': 'Token $token',
    };

    final res = await _sendPost(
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

    final res = await _sendPost(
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
        conditionPercentage: request.conditionPercentage,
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
