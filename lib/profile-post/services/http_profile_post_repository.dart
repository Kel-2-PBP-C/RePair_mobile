import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:repair_mobile/accounts/services/account_api_service.dart';

import '../models/profile_post_models.dart';
import 'profile_post_repository.dart';

/// Live Django REST Framework client for `/api/profile-post/posts/`.
///
/// Uses [AccountApiService.defaultBaseUrl] when [baseUrl] is omitted and
/// shares session/CSRF cookies via [AccountApiService.moduleClient] or [cookieProvider].
class HttpProfilePostRepository implements ProfilePostRepository {
  HttpProfilePostRepository({
    String? baseUrl,
    http.Client? client,
    this.cookieProvider,
    ProfileUserSummary? fallbackUserSummary,
  }) : baseUrl = _trimSlash(baseUrl ?? defaultBaseUrl),
       _client = client ?? http.Client(),
       _ownsClient = client == null,
       _fallbackUserSummary =
           fallbackUserSummary ??
           const ProfileUserSummary(
             displayName: 'Pengguna RePair',
             defaultLocationCode: '3276',
             defaultLocationLabel: 'Kota Depok, Jawa Barat',
           );

  static String get defaultBaseUrl => AccountApiService.defaultBaseUrl;
  static const Duration _timeout = Duration(seconds: 15);

  static String _trimSlash(String url) =>
      url.endsWith('/') ? url.substring(0, url.length - 1) : url;

  final String baseUrl;
  final http.Client _client;
  final bool _ownsClient;

  /// Exposes the session-backed HTTP client shared from `AccountApiService`.
  http.Client get sessionClient => _client;
  final Map<String, String> Function()? cookieProvider;
  final ProfileUserSummary _fallbackUserSummary;
  final Map<String, String> _cookies = {};
  final Map<String, Map<int, String>> _bidIdsByPost = {};

  void dispose() {
    if (_ownsClient) {
      _client.close();
    }
  }

  Uri _endpoint(String path, [Map<String, String>? queryParams]) {
    final normalizedBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final uri = Uri.parse('$normalizedBase$path');
    if (queryParams == null || queryParams.isEmpty) return uri;
    return uri.replace(queryParameters: queryParams);
  }

  Map<String, String> _headers({
    required bool includeCsrf,
    bool jsonBody = true,
  }) {
    final mergedCookies = <String, String>{
      ..._cookies,
      ...?cookieProvider?.call(),
    };
    final headers = <String, String>{
      'Accept': 'application/json',
      if (jsonBody) 'Content-Type': 'application/json',
    };
    if (!kIsWeb) {
      if (mergedCookies.isNotEmpty) {
        headers['Cookie'] = mergedCookies.entries
            .map((entry) => '${entry.key}=${entry.value}')
            .join('; ');
      }
      if (includeCsrf) {
        headers['Referer'] = '$baseUrl/';
      }
    }
    final csrf = mergedCookies['csrftoken'];
    if (includeCsrf && csrf != null && csrf.isNotEmpty) {
      headers['X-CSRFToken'] = csrf;
    }
    return headers;
  }

  void _captureCookies(http.Response response) {
    final setCookie = response.headers['set-cookie'];
    if (setCookie == null || setCookie.isEmpty) return;
    // Extract cookie name=value pairs from combined Set-Cookie header.
    final matches = RegExp(r'(?:^|,\s*)([A-Za-z0-9_.-]+)=([^;,\r\n]+)')
        .allMatches(setCookie);
    for (final match in matches) {
      final name = match.group(1);
      final value = match.group(2);
      if (name == null || value == null) continue;
      const ignoredAttributes = {
        'path',
        'domain',
        'expires',
        'max-age',
        'samesite',
      };
      if (!ignoredAttributes.contains(name.toLowerCase())) {
        _cookies[name] = value;
      }
    }
  }

  Future<http.Response> _send(
    Future<http.Response> Function() requestFn,
  ) async {
    try {
      final response = await requestFn().timeout(_timeout);
      _captureCookies(response);
      return response;
    } on TimeoutException {
      throw const ProfilePostException(
        'Koneksi ke server habis waktu. Silakan coba lagi.',
      );
    } on http.ClientException {
      throw const ProfilePostException(
        'Permintaan ke server gagal. Periksa koneksi Anda.',
      );
    }
  }

  dynamic _decodeBody(http.Response response) {
    if (response.bodyBytes.isEmpty) return null;
    final text = utf8.decode(response.bodyBytes);
    if (text.trim().isEmpty) return null;
    try {
      return jsonDecode(text);
    } on FormatException {
      return null;
    }
  }

  Never _throwHttpError(http.Response response, {required String fallback}) {
    final decoded = _decodeBody(response);
    final isAuth = response.statusCode == 401 || response.statusCode == 403;
    if (isAuth) {
      throw ProfilePostException(
        'Silakan login terlebih dahulu untuk mengakses daftar post Anda.',
        statusCode: response.statusCode,
        isAuthError: true,
      );
    }

    if (decoded is Map<String, dynamic>) {
      final fieldErrors = <String, String>{};
      final detail = decoded['detail']?.toString();
      for (final entry in decoded.entries) {
        if (entry.key == 'detail') continue;
        final value = entry.value;
        if (value is List && value.isNotEmpty) {
          fieldErrors[entry.key] = value.map((e) => e.toString()).join(' ');
        } else if (value != null) {
          fieldErrors[entry.key] = value.toString();
        }
      }
      final combinedFields = fieldErrors.values.join(' ').trim();
      final message = (detail != null && detail.isNotEmpty)
          ? detail
          : (combinedFields.isNotEmpty ? combinedFields : fallback);
      throw ProfilePostException(
        message,
        statusCode: response.statusCode,
        fieldErrors: fieldErrors,
      );
    }

    throw ProfilePostException(
      '$fallback (kode ${response.statusCode}).',
      statusCode: response.statusCode,
    );
  }

  @override
  Future<ProfileUserSummary> fetchUserSummary() async {
    final uri = _endpoint('/api/accounts/profile/');
    try {
      final response = await _send(
        () => _client.get(
          uri,
          headers: _headers(includeCsrf: false, jsonBody: false),
        ),
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return _fallbackUserSummary;
      }
      final decoded = _decodeBody(response);
      if (decoded is! Map<String, dynamic>) {
        return _fallbackUserSummary;
      }

      final fullName = (decoded['full_name'] ?? '').toString().trim();
      final username = (decoded['username'] ?? '').toString().trim();
      final domicile = (decoded['domicile'] ?? '').toString().trim();
      final domicileCode = (decoded['domicile_code'] ?? '').toString().trim();

      final displayName = fullName.isNotEmpty
          ? fullName
          : (username.isNotEmpty ? username : _fallbackUserSummary.displayName);
      final hasLocation = domicile.isNotEmpty || domicileCode.isNotEmpty;

      return ProfileUserSummary(
        displayName: displayName,
        defaultLocationCode: hasLocation
            ? domicileCode
            : _fallbackUserSummary.defaultLocationCode,
        defaultLocationLabel: hasLocation
            ? domicile
            : _fallbackUserSummary.defaultLocationLabel,
        subtitle: username.isNotEmpty ? '@$username' : '',
      );
    } on ProfilePostException {
      return _fallbackUserSummary;
    }
  }

  @override
  Future<ProfileStats> fetchStats(StatsPeriod period) async {
    final uri = _endpoint('/api/profile-post/posts/stats/', {
      'period': period.code,
    });
    final response = await _send(
      () => _client.get(
        uri,
        headers: _headers(includeCsrf: false, jsonBody: false),
      ),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      _throwHttpError(response, fallback: 'Gagal memuat statistik');
    }
    final decoded = _decodeBody(response);
    if (decoded is! Map<String, dynamic>) {
      throw const ProfilePostException('Format statistik server tidak valid.');
    }
    return ProfileStats.fromJson(decoded);
  }

  Future<List<Map<String, dynamic>>> _fetchBids({String? targetId}) async {
    final query = targetId != null && targetId.trim().isNotEmpty
        ? {'target': targetId.trim()}
        : null;
    final uri = _endpoint('/api/v1/bids/', query);
    try {
      final response = await _send(
        () => _client.get(
          uri,
          headers: _headers(includeCsrf: false, jsonBody: false),
        ),
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return const [];
      }
      final decoded = _decodeBody(response);
      final rawList = decoded is List
          ? decoded
          : (decoded is Map && decoded['results'] is List
                ? decoded['results'] as List
                : null);
      if (rawList == null) return const [];
      final bids = rawList
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      final normalizedTarget = targetId?.trim().toLowerCase() ?? '';
      if (normalizedTarget.isEmpty) return bids;
      return bids.where((bid) {
        final target = (bid['target'] ?? '').toString().trim().toLowerCase();
        return target.isEmpty || target == normalizedTarget;
      }).toList();
    } on ProfilePostException {
      return const [];
    } catch (_) {
      return const [];
    }
  }

  static bool _isBidRejected(Map<String, dynamic> bid) =>
      (bid['status'] ?? '').toString().trim().toLowerCase() == 'rejected';

  static bool _isBidAccepted(Map<String, dynamic> bid) =>
      (bid['status'] ?? '').toString().trim().toLowerCase() == 'accepted';

  static String _bidOffererName(Map<String, dynamic> bid) {
    final bidder = bid['bidder'];
    if (bidder is Map) {
      final mapName =
          (bidder['name'] ?? bidder['full_name'] ?? bidder['username'] ?? '')
              .toString()
              .trim();
      if (mapName.isNotEmpty) return mapName;
    }
    final direct =
        (bid['bidder_name'] ??
                bid['bidder_username'] ??
                bid['offerer_name'] ??
                '')
            .toString()
            .trim();
    if (direct.isNotEmpty) return direct;
    final bidderId = bidder?.toString().trim() ?? '';
    return bidderId.isNotEmpty ? 'Penawar #$bidderId' : 'Penawar';
  }

  static String _bidOffererContact(Map<String, dynamic> bid) {
    final bidder = bid['bidder'];
    if (bidder is Map) {
      final mapContact = (bidder['contact'] ?? bidder['social_contact'] ?? '')
          .toString()
          .trim();
      if (mapContact.isNotEmpty) return mapContact;
    }
    return (bid['bidder_contact'] ?? bid['offerer_contact'] ?? '')
        .toString()
        .trim();
  }

  static BarterOffer _bidToOffer(
    Map<String, dynamic> bid, {
    required int syntheticId,
    required String bidUuid,
  }) {
    final location = (bid['replacement_location'] ?? '').toString().trim();
    return BarterOffer(
      id: syntheticId,
      bidId: bidUuid,
      offererName: _bidOffererName(bid),
      offererDomicile: location,
      offererContact: _bidOffererContact(bid),
      offeredItemTitle: (bid['replacement_item'] ?? '').toString(),
      offeredItemDescription: (bid['replacement_description'] ?? '').toString(),
      offeredItemThumbnail: (bid['replacement_thumbnail'] ?? '').toString(),
      offeredItemLocation: location,
      offeredItemLocationCode: (bid['replacement_location_code'] ?? '')
          .toString(),
      offeredItemCategory: (bid['replacement_category'] ?? '').toString(),
      offeredItemCondition: (bid['condition'] ?? '').toString(),
      isSelected: _isBidAccepted(bid),
      createdAt: DateTime.tryParse((bid['created_at'] ?? '').toString()),
    );
  }

  static bool _matchesLegacyOffer(BarterOffer legacy, BarterOffer bidOffer) {
    if (legacy.offeredItemTitle.trim() != bidOffer.offeredItemTitle.trim()) {
      return false;
    }
    if (legacy.offeredItemDescription.trim() !=
        bidOffer.offeredItemDescription.trim()) {
      return false;
    }
    final legacyAt = legacy.createdAt;
    final bidAt = bidOffer.createdAt;
    if (legacyAt == null || bidAt == null) return false;
    return legacyAt.difference(bidAt).abs() <= const Duration(seconds: 5);
  }

  Future<List<ProfilePost>> _mergeBidsIntoPosts(
    List<ProfilePost> posts, {
    required PostSortOrder sortBy,
  }) async {
    if (posts.isEmpty) return posts;
    final bids = await _fetchBids();
    if (bids.isEmpty) return posts;

    final countsByTarget = <String, int>{};
    for (final bid in bids) {
      if (_isBidRejected(bid)) continue;
      final target = (bid['target'] ?? '').toString().trim().toLowerCase();
      if (target.isEmpty) continue;
      countsByTarget[target] = (countsByTarget[target] ?? 0) + 1;
    }
    if (countsByTarget.isEmpty) return posts;

    final indexed = [
      for (var i = 0; i < posts.length; i++)
        (
          index: i,
          post: switch (countsByTarget[posts[i].id.trim().toLowerCase()]) {
            final int bidCount when bidCount > 0 => posts[i].copyWith(
              offersCount: math.max(posts[i].offersCount, bidCount),
            ),
            _ => posts[i],
          },
        ),
    ];

    if (sortBy == PostSortOrder.offer) {
      indexed.sort((a, b) {
        final countCmp = b.post.offersCount.compareTo(a.post.offersCount);
        return countCmp != 0 ? countCmp : a.index.compareTo(b.index);
      });
    }
    return [for (final item in indexed) item.post];
  }

  @override
  Future<PostsPageResult> fetchPosts(PostFilterQuery query) async {
    final uri = _endpoint('/api/profile-post/posts/', query.toQueryParams());
    final response = await _send(
      () => _client.get(
        uri,
        headers: _headers(includeCsrf: false, jsonBody: false),
      ),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      _throwHttpError(response, fallback: 'Gagal memuat daftar post');
    }

    final decoded = _decodeBody(response);
    if (decoded is Map<String, dynamic>) {
      final rawResults = decoded['results'];
      final posts = rawResults is List
          ? rawResults
                .whereType<Map<String, dynamic>>()
                .map(ProfilePost.fromJson)
                .toList()
          : <ProfilePost>[];
      final enriched = await _mergeBidsIntoPosts(posts, sortBy: query.sort);
      return PostsPageResult(
        count: (decoded['count'] as num?)?.toInt() ?? enriched.length,
        currentPage: query.page,
        hasNext: decoded['next'] != null,
        results: enriched,
      );
    }
    if (decoded is List) {
      final posts = decoded
          .whereType<Map<String, dynamic>>()
          .map(ProfilePost.fromJson)
          .toList();
      final enriched = await _mergeBidsIntoPosts(posts, sortBy: query.sort);
      return PostsPageResult(
        count: enriched.length,
        currentPage: 1,
        hasNext: false,
        results: enriched,
      );
    }
    throw const ProfilePostException('Format daftar post server tidak valid.');
  }

  @override
  Future<ProfilePost> fetchPostDetail(String postId) async {
    final uri = _endpoint('/api/profile-post/posts/$postId/');
    final response = await _send(
      () => _client.get(
        uri,
        headers: _headers(includeCsrf: false, jsonBody: false),
      ),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      _throwHttpError(response, fallback: 'Gagal memuat detail post');
    }
    final decoded = _decodeBody(response);
    if (decoded is! Map<String, dynamic>) {
      throw const ProfilePostException('Format detail post tidak valid.');
    }
    var post = ProfilePost.fromJson(decoded);
    final bids = await _fetchBids(targetId: postId);
    if (bids.isNotEmpty) {
      final activeBids = bids.where((bid) => !_isBidRejected(bid)).toList();
      var selectedOffer = post.selectedOffer;
      if (selectedOffer == null) {
        for (var i = 0; i < activeBids.length; i++) {
          final bid = activeBids[i];
          if (_isBidAccepted(bid)) {
            final bidUuid = (bid['id'] ?? '').toString().trim();
            final syntheticId = -(i + 1);
            if (bidUuid.isNotEmpty) {
              _bidIdsByPost.putIfAbsent(postId, () => {})[syntheticId] =
                  bidUuid;
            }
            selectedOffer = SelectedOfferSummary(
              id: syntheticId,
              offererName: _bidOffererName(bid),
              offererContact: _bidOffererContact(bid),
              offeredItemTitle: (bid['replacement_item'] ?? '').toString(),
              offeredItemDescription: (bid['replacement_description'] ?? '')
                  .toString(),
            );
            break;
          }
        }
      }
      post = post.copyWith(
        offersCount: math.max(post.offersCount, activeBids.length),
        selectedOffer: selectedOffer,
      );
    }
    return post;
  }

  @override
  Future<ProfilePost> createPost(PostDraft draft) async {
    final uri = _endpoint('/api/profile-post/posts/');
    final response = await _send(
      () => _client.post(
        uri,
        headers: _headers(includeCsrf: true),
        body: jsonEncode(draft.toJson()),
      ),
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      _throwHttpError(response, fallback: 'Gagal menambahkan post');
    }
    final decoded = _decodeBody(response);
    if (decoded is! Map<String, dynamic>) {
      throw const ProfilePostException('Respon pembuatan post tidak valid.');
    }
    return ProfilePost.fromJson(decoded);
  }

  @override
  Future<ProfilePost> updatePost(String postId, PostDraft draft) async {
    final uri = _endpoint('/api/profile-post/posts/$postId/');
    final response = await _send(
      () => _client.patch(
        uri,
        headers: _headers(includeCsrf: true),
        body: jsonEncode(draft.toJson()),
      ),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      _throwHttpError(response, fallback: 'Gagal memperbarui post');
    }
    final decoded = _decodeBody(response);
    if (decoded is! Map<String, dynamic>) {
      throw const ProfilePostException('Respon pembaruan post tidak valid.');
    }
    return ProfilePost.fromJson(decoded);
  }

  @override
  Future<void> deletePost(String postId) async {
    final uri = _endpoint('/api/profile-post/posts/$postId/');
    final response = await _send(
      () => _client.delete(
        uri,
        headers: _headers(includeCsrf: true, jsonBody: false),
      ),
    );
    if (response.statusCode != 204 &&
        (response.statusCode < 200 || response.statusCode >= 300)) {
      _throwHttpError(response, fallback: 'Gagal menghapus post');
    }
  }

  @override
  Future<List<BarterOffer>> fetchOffers(String postId) async {
    final uri = _endpoint('/api/profile-post/posts/$postId/offers/');
    final response = await _send(
      () => _client.get(
        uri,
        headers: _headers(includeCsrf: false, jsonBody: false),
      ),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      _throwHttpError(response, fallback: 'Gagal memuat daftar penawar');
    }
    final decoded = _decodeBody(response);
    if (decoded is! Map<String, dynamic>) {
      throw const ProfilePostException('Format daftar penawar tidak valid.');
    }
    final rawOffers = decoded['offers'];
    final legacyOffers = rawOffers is List
        ? rawOffers
              .whereType<Map<String, dynamic>>()
              .map(BarterOffer.fromJson)
              .toList()
        : <BarterOffer>[];

    final bids = await _fetchBids(targetId: postId);
    final postBidMap = <int, String>{};
    final bidOffers = <BarterOffer>[];
    var nextNegativeId = -1;
    for (final bid in bids) {
      if (_isBidRejected(bid)) continue;
      final bidUuid = (bid['id'] ?? '').toString().trim();
      if (bidUuid.isEmpty) continue;
      final syntheticId = nextNegativeId--;
      final offer = _bidToOffer(
        bid,
        syntheticId: syntheticId,
        bidUuid: bidUuid,
      );
      if (legacyOffers.any((legacy) => _matchesLegacyOffer(legacy, offer))) {
        continue;
      }
      postBidMap[syntheticId] = bidUuid;
      bidOffers.add(offer);
    }

    if (postBidMap.isEmpty) {
      _bidIdsByPost.remove(postId);
    } else {
      _bidIdsByPost[postId] = postBidMap;
    }

    return [...legacyOffers, ...bidOffers];
  }

  @override
  Future<void> selectOffer(String postId, int offerId) async {
    final bidUuid = _bidIdsByPost[postId]?[offerId];
    if (bidUuid != null && bidUuid.isNotEmpty) {
      final uri = _endpoint(
        '/api/v1/bids/${Uri.encodeComponent(bidUuid)}/accept/',
      );
      final response = await _send(
        () => _client.post(uri, headers: _headers(includeCsrf: true)),
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        _throwHttpError(response, fallback: 'Gagal memilih penawar');
      }
      return;
    }

    final uri = _endpoint('/api/profile-post/posts/$postId/select-offer/');
    final response = await _send(
      () => _client.post(
        uri,
        headers: _headers(includeCsrf: true),
        body: jsonEncode({'offer_id': offerId}),
      ),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      _throwHttpError(response, fallback: 'Gagal memilih penawar');
    }
  }

  @override
  Future<void> cancelNegotiation(String postId) async {
    final uri = _endpoint(
      '/api/profile-post/posts/$postId/cancel-negotiation/',
    );
    final response = await _send(
      () => _client.post(uri, headers: _headers(includeCsrf: true)),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      _throwHttpError(response, fallback: 'Gagal membatalkan negosiasi');
    }
  }

  @override
  Future<void> completeBarter(String postId) async {
    final uri = _endpoint('/api/profile-post/posts/$postId/complete/');
    final response = await _send(
      () => _client.post(uri, headers: _headers(includeCsrf: true)),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      _throwHttpError(response, fallback: 'Gagal menyelesaikan barter');
    }
  }

  @override
  Future<BarterReviewEntry> submitReview(
    String postId, {
    required int rating,
    required String comment,
  }) async {
    final uri = _endpoint('/api/profile-post/posts/$postId/reviews/');
    final response = await _send(
      () => _client.post(
        uri,
        headers: _headers(includeCsrf: true),
        body: jsonEncode({'rating': rating, 'comment': comment.trim()}),
      ),
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      _throwHttpError(response, fallback: 'Gagal mengirim ulasan');
    }
    final decoded = _decodeBody(response);
    if (decoded is! Map<String, dynamic>) {
      throw const ProfilePostException('Respon ulasan tidak valid.');
    }
    return BarterReviewEntry.fromJson(decoded);
  }

  @override
  Future<List<RegionOption>> searchRegions(String query) async {
    final uri = _endpoint(
      '/api/profile-post/posts/regions/',
      query.trim().isNotEmpty ? {'q': query.trim()} : null,
    );
    final response = await _send(
      () => _client.get(
        uri,
        headers: _headers(includeCsrf: false, jsonBody: false),
      ),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      _throwHttpError(response, fallback: 'Gagal mengambil daftar wilayah');
    }
    final decoded = _decodeBody(response);
    if (decoded is! Map<String, dynamic>) return const [];
    final results = decoded['results'];
    if (results is! List) return const [];
    return results
        .whereType<Map<String, dynamic>>()
        .map(RegionOption.fromJson)
        .toList();
  }
}
