import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/accounts/auth_gate.dart';
import 'package:repair_mobile/accounts/models/account_profile.dart';
import 'package:repair_mobile/accounts/models/account_settings.dart';
import 'package:repair_mobile/accounts/services/account_api_service.dart';
import 'package:repair_mobile/accounts/services/legal_service.dart';
import 'package:repair_mobile/accounts/services/region_service.dart';
import 'package:repair_mobile/accounts/services/settings_service.dart';
import 'package:repair_mobile/accounts/widgets/brand.dart';
import 'package:repair_mobile/main.dart';
import 'package:repair_mobile/shared/repair_theme.dart';

typedef _Completion = ({
  String username,
  String domicile,
  String domicileCode,
  List<String> categories,
});

class _Accounts implements AccountService {
  AccountProfile? profile;
  AccountProfile? googleAccount;
  _Completion? completed;
  AccountApiException? completeError;
  bool skipped = false;

  @override
  Future<AccountProfile?> getProfile() async => profile;

  @override
  Future<AccountProfile> register({
    required String username,
    required String password,
  }) async => profile = AccountProfile(username: username, email: '');

  /// Akun lama yang profilnya belum lengkap tetap langsung ke main.
  @override
  Future<AccountProfile> login({
    required String username,
    required String password,
  }) async => profile = AccountProfile(
    username: username,
    email: '$username@example.com',
  );

  @override
  Future<AccountProfile?> loginWithGoogle() async => profile = googleAccount;

  @override
  Future<AccountProfile> completeProfile({
    required String username,
    required String domicile,
    required String domicileCode,
    required List<String> categories,
  }) async {
    final error = completeError;
    if (error != null) throw error;
    completed = (
      username: username,
      domicile: domicile,
      domicileCode: domicileCode,
      categories: categories,
    );
    return profile = AccountProfile(
      username: username,
      email: profile!.email,
      domicile: domicile,
      domicileCode: domicileCode,
      preferredCategories: categories,
      isComplete: true,
    );
  }

  @override
  Future<AccountProfile> skipProfileCompletion() async {
    skipped = true;
    return profile = AccountProfile(
      username: profile!.username,
      email: profile!.email,
      isComplete: true,
    );
  }

  @override
  Future<AccountProfile> updateProfile({
    required String fullName,
    required String domicile,
    required String socialContact,
  }) => throw UnimplementedError();

  @override
  Future<void> logout() async {}

  @override
  void close() {}
}

/// Hasil BogorTech yang dikirim Django lewat /api/accounts/regions/.
class _Regions implements RegionService {
  final queries = <String>[];
  AccountApiException? error;

  static const _cities = [
    RegionOption(code: '31.71', label: 'Kota Jakarta Pusat, DKI Jakarta'),
    RegionOption(code: '32.73', label: 'Kota Bandung, Jawa Barat'),
    RegionOption(code: '32.76', label: 'Kota Depok, Jawa Barat'),
  ];

  @override
  Future<List<RegionOption>> searchRegions(String query) async {
    queries.add(query);
    final failure = error;
    if (failure != null) throw failure;
    return _cities
        .where((city) => city.label.toLowerCase().contains(query.toLowerCase()))
        .toList();
  }
}

final _username = find.byKey(const ValueKey('complete_username'));
final _location = find.byKey(const ValueKey('complete_location'));
final _options = find.byKey(const ValueKey('location_options'));
final _save = find.byKey(const ValueKey('complete_save'));
final _skip = find.byKey(const ValueKey('complete_skip'));

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, Finder field, String text) async {
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  // Pencarian kota menunggu 300 ms setelah berhenti mengetik, seperti di web.
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pumpAndSettle();
}

String _text(WidgetTester tester, Finder field) => tester
    .widget<TextField>(
      find.descendant(of: field, matching: find.byType(TextField)),
    )
    .controller!
    .text;

Future<void> _pumpApp(
  WidgetTester tester,
  _Accounts accounts,
  _Regions regions,
) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(400, 800);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MyApp(accountService: accounts, regionService: regions),
  );
  await tester.pumpAndSettle();
}

Future<void> _register(WidgetTester tester, String username) async {
  await _tap(tester, find.text('Belum punya akun? Register'));
  for (final (key, value) in [
    ('register_username', username),
    ('register_password', 'password123'),
    ('register_confirm_password', 'password123'),
  ]) {
    final field = find.byKey(ValueKey(key));
    await tester.ensureVisible(field);
    await tester.enterText(field, value);
  }
  await _tap(tester, find.byKey(const ValueKey('register_submit')));
}

/// The main page: the shell with the shared bottom navbar.
final _main = find.byKey(const ValueKey('repair_navbar'));

void main() {
  late _Accounts accounts;
  late _Regions regions;

  setUp(() {
    accounts = _Accounts();
    regions = _Regions();
  });

  testWidgets(
    'Registering opens Lengkapi Profil like the web, username ready',
    (tester) async {
      await _pumpApp(tester, accounts, regions);
      await _register(tester, 'baru');

      expect(find.text('Lengkapi Profil'), findsOneWidget);
      expect(_main, findsNothing);
      for (final label in [
        'USERNAME',
        'LOCATION',
        'KATEGORI BARANG PREFERRED',
        'Elektronik',
        'Buku',
        'Pakaian',
        'Perabot',
        'Hobi',
        'Simpan & Lanjutkan',
        'Lewati Dulu',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(_text(tester, _username), 'baru');
      expect(tester.widget(_save), isA<BrandButton>());
    },
  );

  testWidgets(
    'The location dropdown lists BogorTech cities and fills the field',
    (tester) async {
      await _pumpApp(tester, accounts, regions);
      await _register(tester, 'baru');

      await _tap(tester, _location);
      expect(regions.queries, ['']);
      expect(_options, findsOneWidget);
      expect(find.text('Kota Bandung, Jawa Barat'), findsOneWidget);

      await _type(tester, _location, 'depok');
      expect(regions.queries.last, 'depok');
      expect(find.text('Kota Bandung, Jawa Barat'), findsNothing);

      await _tap(tester, find.text('Kota Depok, Jawa Barat'));
      expect(_text(tester, _location), 'Kota Depok, Jawa Barat');
      expect(_options, findsNothing);

      // Tombol panah membuka dan menutup daftar, seperti .brand-location-toggle.
      await _tap(tester, find.byKey(const ValueKey('location_toggle')));
      expect(_options, findsOneWidget);
      await _tap(tester, find.byKey(const ValueKey('location_toggle')));
      expect(_options, findsNothing);
    },
  );

  testWidgets(
    'Unknown cities and outages say the location can still be typed',
    (tester) async {
      await _pumpApp(tester, accounts, regions);
      await _register(tester, 'baru');

      await _tap(tester, _location);
      await _type(tester, _location, 'zzz');
      expect(
        find.text(
          'Kota tidak ditemukan. Kamu tetap bisa mengetik lokasi sendiri.',
        ),
        findsOneWidget,
      );

      regions.error = const AccountApiException(
        'Daftar kota sementara tidak tersedia. Coba lagi sebentar.',
      );
      await _type(tester, _location, 'bogor');
      expect(
        find.text(
          'Daftar kota sementara tidak tersedia. Coba lagi sebentar. '
          'Kamu tetap bisa mengetik lokasi sendiri.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Simpan & Lanjutkan saves username, city and categories, then main',
    (tester) async {
      await _pumpApp(tester, accounts, regions);
      await _register(tester, 'baru');

      await tester.enterText(_username, 'noe_andrew');
      await _tap(tester, _location);
      await _type(tester, _location, 'depok');
      await _tap(tester, find.text('Kota Depok, Jawa Barat'));
      await _tap(tester, find.text('Buku'));
      await _tap(tester, find.text('Hobi'));
      await _tap(tester, _save);

      // Record berisi List tidak sama lewat ==, jadi bandingkan per field.
      final completed = accounts.completed!;
      expect(completed.username, 'noe_andrew');
      expect(completed.domicile, 'Kota Depok, Jawa Barat');
      expect(completed.domicileCode, '32.76');
      expect(completed.categories, ['buku', 'hobi']);
      expect(_main, findsOneWidget);
    },
  );

  testWidgets('A typed location is saved as text without a city code', (
    tester,
  ) async {
    await _pumpApp(tester, accounts, regions);
    await _register(tester, 'baru');

    // Memilih kota lalu mengubah teksnya membuang kode kota yang lama.
    await _tap(tester, _location);
    await _type(tester, _location, 'depok');
    await _tap(tester, find.text('Kota Depok, Jawa Barat'));
    await _type(tester, _location, 'Pulau Seribu');
    await _tap(tester, _save);

    expect(accounts.completed?.domicile, 'Pulau Seribu');
    expect(accounts.completed?.domicileCode, '');
    expect(accounts.completed?.categories, isEmpty);
  });

  testWidgets('Required fields and server errors stay on Lengkapi Profil', (
    tester,
  ) async {
    await _pumpApp(tester, accounts, regions);
    await _register(tester, 'baru');

    await tester.enterText(_username, '');
    await _tap(tester, _save);
    expect(find.text('Masukkan username.'), findsOneWidget);
    expect(find.text('Pilih atau ketik lokasi.'), findsOneWidget);
    expect(accounts.completed, isNull);

    accounts.completeError = const AccountApiException(
      'Username ini sudah digunakan oleh akun lain.',
    );
    await tester.enterText(_username, 'dipakai');
    await _type(tester, _location, 'Depok');
    await _tap(tester, _save);
    expect(
      find.text('Username ini sudah digunakan oleh akun lain.'),
      findsOneWidget,
    );
    expect(_main, findsNothing);
  });

  testWidgets('Lewati Dulu skips without saving and opens main', (
    tester,
  ) async {
    await _pumpApp(tester, accounts, regions);
    await _register(tester, 'baru');

    await tester.enterText(_username, 'tidak_disimpan');
    await _tap(tester, _skip);

    expect(accounts.skipped, isTrue);
    expect(accounts.completed, isNull);
    expect(_main, findsOneWidget);
  });

  testWidgets('A new Google account completes its profile first', (
    tester,
  ) async {
    // Django menandai akun yang baru dibuat oleh login Google ini.
    accounts.googleAccount = const AccountProfile(
      username: 'noe.andrew',
      email: 'noe.andrew@gmail.com',
      fullName: 'Noe Andrew',
      isNewAccount: true,
    );
    await _pumpApp(tester, accounts, regions);
    await _tap(tester, find.byKey(const ValueKey('google_sign_in')));

    expect(find.text('Lengkapi Profil'), findsOneWidget);
    expect(_text(tester, _username), 'noe.andrew');
  });

  testWidgets('Logging in with a password still goes straight to main', (
    tester,
  ) async {
    await _pumpApp(tester, accounts, regions);
    await tester.enterText(
      find.byKey(const ValueKey('login_username')),
      'lama',
    );
    await tester.enterText(
      find.byKey(const ValueKey('login_password')),
      'rahasia',
    );
    await _tap(tester, find.byKey(const ValueKey('login_submit')));

    expect(_main, findsOneWidget);
    expect(find.text('Lengkapi Profil'), findsNothing);
  });

  testWidgets(
    'Login and Register enforce Light Mode and reset Dark Mode back to Light',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(400, 800);
      addTearDown(tester.view.reset);

      final themeController = RepairThemeController();
      addTearDown(themeController.dispose);

      await tester.pumpWidget(
        RepairThemeScope(
          controller: themeController,
          child: ValueListenableBuilder<ThemeMode>(
            valueListenable: themeController,
            builder: (context, themeMode, _) => MaterialApp(
              theme: RepairAppTheme.light(),
              darkTheme: RepairAppTheme.dark(),
              themeMode: themeMode,
              home: AuthGate(
                service: accounts,
                legalService: const _StubLegal(),
                regionService: regions,
                settingsService: const _StubSettings(),
                mainBuilder: (_, settings) => settings,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('login_username')),
        'lama',
      );
      await tester.enterText(
        find.byKey(const ValueKey('login_password')),
        'rahasia',
      );
      await _tap(tester, find.byKey(const ValueKey('login_submit')));
      expect(find.byKey(const ValueKey('account_logout')), findsOneWidget);

      themeController.setDark(true);
      await tester.pumpAndSettle();
      expect(themeController.isDark, isTrue);
      expect(
        Theme.of(tester.element(find.byKey(const ValueKey('account_logout'))))
            .brightness,
        Brightness.dark,
      );

      await _tap(tester, find.byKey(const ValueKey('account_logout')));

      expect(find.byKey(const ValueKey('login_username')), findsOneWidget);
      expect(themeController.isDark, isFalse);

      final loginBackdrop = tester.widget<Scaffold>(
        find
            .descendant(
              of: find.byType(BrandBackdrop),
              matching: find.byType(Scaffold),
            )
            .first,
      );
      expect(loginBackdrop.backgroundColor, Brand.backgroundFallback);
      expect(
        Theme.of(tester.element(find.byKey(const ValueKey('login_username'))))
            .brightness,
        Brightness.light,
      );

      await _tap(tester, find.text('Belum punya akun? Register'));
      expect(find.byKey(const ValueKey('register_username')), findsOneWidget);

      // Even if dark mode is flipped externally, AccountShell keeps Register light.
      themeController.setDark(true);
      await tester.pumpAndSettle();
      expect(themeController.isDark, isFalse);

      final registerBackdrop = tester.widget<Scaffold>(
        find
            .descendant(
              of: find.byType(BrandBackdrop),
              matching: find.byType(Scaffold),
            )
            .first,
      );
      expect(registerBackdrop.backgroundColor, Brand.backgroundFallback);
      expect(
        Theme.of(
          tester.element(find.byKey(const ValueKey('register_username'))),
        ).brightness,
        Brightness.light,
      );
    },
  );
}

class _StubLegal implements LegalService {
  const _StubLegal();

  @override
  Future<LegalDocument> document(String slug) async =>
      LegalDocument(slug: slug, title: slug, html: '<p>ok</p>');
}

class _StubSettings implements SettingsService {
  const _StubSettings();

  @override
  Future<AccountSettings> getSettings() async => const AccountSettings(
    username: 'lama',
    email: 'lama@example.com',
    fullName: 'Lama',
    initials: 'LA',
    domicile: 'Kota Depok, Jawa Barat',
  );

  @override
  Future<({String message, AccountSettings settings})> saveProfile({
    required String username,
    required String fullName,
    required String email,
    required String domicile,
    required String domicileCode,
    required List<String> categories,
    required String birthDate,
    required String socialContact,
  }) => throw UnimplementedError();

  @override
  Future<({String message, AccountSettings settings})> savePreferences({
    required bool emailNotifications,
    required bool profileVisibility,
    required String language,
  }) => throw UnimplementedError();

  @override
  Future<({String message, AccountSettings settings})> changePassword({
    required String oldPassword,
    required String newPassword,
    required String confirmation,
  }) => throw UnimplementedError();

  @override
  Future<String?> deleteAccount({String? password}) =>
      throw UnimplementedError();
}
