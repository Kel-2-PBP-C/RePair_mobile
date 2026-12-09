import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/accounts/models/account_profile.dart';
import 'package:repair_mobile/accounts/services/account_api_service.dart';
import 'package:repair_mobile/accounts/services/legal_service.dart';
import 'package:repair_mobile/accounts/widgets/brand.dart';
import 'package:repair_mobile/main.dart';

const _termsTitle = 'Syarat & Ketentuan dan Kebijakan Privasi.';
const _privacyTitle = 'Kebijakan Privasi RePair';

/// Sama bentuknya dengan isi halaman /terms/ web yang dikirim Django.
const _termsHtml = '''
<p class="brand-legal-meta">Terakhir diperbarui: <time datetime="2026-10-09">9 Oktober 2026</time></p>
<p class="brand-legal-intro">Dengan membuat akun dan memakai RePair, kamu menyetujui syarat berikut.</p>
<p class="brand-legal-intro">Informasi lengkap tentang data pribadi tersedia di <a href="/privacy/">Kebijakan Privasi RePair</a>.</p>
<div class="brand-legal-content">
    <p id="about"><strong>Tentang RePair:</strong> Platform untuk menukar (barter) barang bekas.</p>
</div>
''';

const _privacyHtml = '''
<p class="brand-legal-intro">Kebijakan ini menjelaskan pengelolaan data pribadi.</p>
<div class="brand-legal-content">
    <section>
        <h2 class="brand-legal-subtitle">1. Pengelola dan layanan</h2>
        <p>RePair dikelola oleh tim RePair.</p>
    </section>
</div>
''';

class _FakeLegal implements LegalService {
  final requested = <String>[];
  AccountApiException? error;

  @override
  Future<LegalDocument> document(String slug) async {
    requested.add(slug);
    final failure = error;
    if (failure != null) throw failure;
    return slug == 'privacy'
        ? const LegalDocument(
            slug: 'privacy',
            title: _privacyTitle,
            html: _privacyHtml,
          )
        : const LegalDocument(
            slug: 'terms',
            title: _termsTitle,
            html: _termsHtml,
          );
  }
}

/// An app user who has not logged in yet.
class _SignedOut implements AccountService {
  @override
  Future<AccountProfile?> getProfile() async => null;

  @override
  Future<AccountProfile> register({
    required String username,
    required String password,
  }) => throw UnimplementedError();

  @override
  Future<AccountProfile> login({
    required String username,
    required String password,
  }) => throw UnimplementedError();

  @override
  Future<AccountProfile?> loginWithGoogle() async => null;

  @override
  Future<AccountProfile> updateProfile({
    required String fullName,
    required String domicile,
    required String socialContact,
  }) => throw UnimplementedError();

  @override
  Future<void> logout() async {}

  @override
  Future<AccountProfile> completeProfile({
    required String username,
    required String domicile,
    required String domicileCode,
    required List<String> categories,
  }) => throw UnimplementedError();

  @override
  Future<AccountProfile> skipProfileCompletion() => throw UnimplementedError();

  @override
  void close() {}
}

final _termsLink = find.byKey(const ValueKey('terms_link'));
final _close = find.byKey(const ValueKey('legal_close'));

Future<_FakeLegal> _pumpApp(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(400, 800);
  addTearDown(tester.view.reset);
  final legal = _FakeLegal();
  await tester.pumpWidget(
    MyApp(accountService: _SignedOut(), legalService: legal),
  );
  await tester.pumpAndSettle();
  return legal;
}

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  group('Syarat & Ketentuan dan Kebijakan Privasi', () {
    testWidgets(
      'The consent link opens the terms from Django; Tutup closes it',
      (tester) async {
        final legal = await _pumpApp(tester);
        await tapVisible(tester, _termsLink);

        expect(legal.requested, ['terms']);
        expect(find.text(_termsTitle), findsOneWidget);
        expect(
          find.textContaining('9 Oktober 2026', findRichText: true),
          findsOneWidget,
        );
        expect(
          find.textContaining('Platform untuk menukar', findRichText: true),
          findsOneWidget,
        );

        await tapVisible(tester, _close);
        expect(find.byKey(const ValueKey('login_username')), findsOneWidget);
        expect(_close, findsNothing);
      },
    );

    testWidgets('Register links to the same terms', (tester) async {
      final legal = await _pumpApp(tester);
      await tapVisible(tester, find.text('Belum punya akun? Register'));
      await tapVisible(tester, _termsLink);

      expect(legal.requested, ['terms']);
      expect(find.text(_termsTitle), findsOneWidget);
    });

    testWidgets('The privacy link inside the terms opens the privacy policy', (
      tester,
    ) async {
      final legal = await _pumpApp(tester);
      await tapVisible(tester, _termsLink);

      await tester.tapOnText(
        find.textRange.ofSubstring('Kebijakan Privasi RePair'),
      );
      await tester.pumpAndSettle();

      expect(legal.requested, ['terms', 'privacy']);
      expect(find.text(_privacyTitle), findsOneWidget);
      expect(
        find.textContaining('1. Pengelola dan layanan', findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets('A failed load shows the reason and can be retried', (
      tester,
    ) async {
      final legal = await _pumpApp(tester);
      legal.error = const AccountApiException('Server belum bisa dihubungi.');
      await tapVisible(tester, _termsLink);

      expect(find.text('Server belum bisa dihubungi.'), findsOneWidget);
      legal.error = null;
      await tapVisible(tester, find.text('Coba lagi'));
      expect(find.text(_termsTitle), findsOneWidget);
    });
  });

  testWidgets('Every button uses the same RePair green gradient', (
    tester,
  ) async {
    await _pumpApp(tester);
    final googleButton = find.byKey(const ValueKey('google_sign_in'));

    // Tombol Google memakai gaya yang sama dengan Login, termasuk di web.
    expect(
      tester.widget(find.byKey(const ValueKey('login_submit'))),
      isA<BrandButton>(),
    );
    expect(tester.widget(googleButton), isA<BrandButton>());

    await tapVisible(tester, find.text('Belum punya akun? Register'));
    expect(
      tester.widget(find.byKey(const ValueKey('register_submit'))),
      isA<BrandButton>(),
    );
    expect(tester.widget(googleButton), isA<BrandButton>());

    await tapVisible(tester, _termsLink);
    expect(tester.widget(_close), isA<BrandButton>());
  });

  test('LegalApiService loads a document from /api/legal/<slug>/', () async {
    final requests = <http.Request>[];
    final service = LegalApiService(
      baseUrl: 'http://test.local',
      client: MockClient((request) async {
        requests.add(request);
        return http.Response(
          jsonEncode({
            'slug': 'terms',
            'title': _termsTitle,
            'html': _termsHtml,
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    final document = await service.document('terms');

    expect(requests.single.method, 'GET');
    expect(
      requests.single.url.toString(),
      'http://test.local/api/legal/terms/',
    );
    expect(document.title, _termsTitle);
    expect(document.html, contains('Tentang RePair:'));
  });

  group('LegalApiService failures become messages for the page', () {
    Future<String> failure(Future<http.Response> Function() respond) async {
      final service = LegalApiService(
        baseUrl: 'http://test.local/',
        client: MockClient((_) => respond()),
      );
      try {
        await service.document('terms');
      } on AccountApiException catch (error) {
        return error.message;
      } finally {
        service.close();
      }
      fail('document() should have failed');
    }

    test('an unreachable server names the address', () async {
      expect(
        await failure(() async => throw http.ClientException('offline')),
        contains('http://test.local'),
      );
    });

    test('a missing document shows the status code', () async {
      expect(
        await failure(() async => http.Response('Not found', 404)),
        'Dokumen belum dapat dimuat (kode 404).',
      );
    });

    test('an unexpected body is reported as a format problem', () async {
      for (final body in [
        '<html></html>',
        jsonEncode({'slug': 'terms'}),
      ]) {
        expect(
          await failure(() async => http.Response(body, 200)),
          'Format dokumen dari server tidak sesuai.',
          reason: body,
        );
      }
    });
  });
}
