import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'account_api_service.dart';

/// Syarat & Ketentuan atau Kebijakan Privasi, sama dengan halaman web.
class LegalDocument {
  const LegalDocument({
    required this.slug,
    required this.title,
    required this.html,
  });

  factory LegalDocument.fromJson(Map<String, dynamic> json) {
    if (json case {
      'slug': String slug,
      'title': String title,
      'html': String html,
    }) {
      return LegalDocument(slug: slug, title: title, html: html);
    }
    throw const FormatException('Format dokumen dari server tidak sesuai.');
  }

  final String slug;
  final String title;

  /// The web page's body (`core/partials/*_body.html`), rendered by Django.
  final String html;
}

/// Loads the legal documents that the consent text links to.
abstract interface class LegalService {
  Future<LegalDocument> document(String slug);
}

/// Reads `GET /api/legal/<slug>/` from Django.
class LegalApiService implements LegalService {
  LegalApiService({String? baseUrl, http.Client? client})
    : baseUrl = _trimSlash(baseUrl ?? AccountApiService.defaultBaseUrl),
      _client = client ?? http.Client(),
      _ownsClient = client == null;

  static const Duration _timeout = Duration(seconds: 15);

  final String baseUrl;
  final http.Client _client;
  final bool _ownsClient;

  @override
  Future<LegalDocument> document(String slug) async {
    final http.Response response;
    try {
      response = await _client
          .get(
            Uri.parse('$baseUrl/api/legal/$slug/'),
            headers: const {'Accept': 'application/json'},
          )
          .timeout(_timeout);
    } on TimeoutException {
      throw const AccountApiException(
        'Server tidak merespons. Silakan coba lagi.',
      );
    } on http.ClientException {
      throw AccountApiException(AccountApiService.unreachableMessage(baseUrl));
    }
    if (response.statusCode != 200) {
      throw AccountApiException(
        'Dokumen belum dapat dimuat (kode ${response.statusCode}).',
      );
    }
    try {
      return LegalDocument.fromJson(
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      );
    } on Object {
      throw const AccountApiException(
        'Format dokumen dari server tidak sesuai.',
      );
    }
  }

  void close() {
    if (_ownsClient) _client.close();
  }

  static String _trimSlash(String url) =>
      url.endsWith('/') ? url.substring(0, url.length - 1) : url;
}
