import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/accounts/models/account_profile.dart';
import 'package:repair_mobile/accounts/models/account_settings.dart';
import 'package:repair_mobile/accounts/services/account_api_service.dart';
import 'package:repair_mobile/accounts/services/settings_service.dart';
import 'package:repair_mobile/accounts/widgets/brand.dart';
import 'package:repair_mobile/main.dart';
import 'package:repair_mobile/profile-post/theme/profile_post_theme.dart';
import 'package:repair_mobile/profile-post/widgets/repair_header_bar.dart';

const _deleted =
    'Akun dan data milikmu berhasil dihapus permanen. '
    'Kamu dapat mendaftar lagi dengan email yang sama.';

const _settings = AccountSettings(
  username: 'noew',
  email: 'noe@example.com',
  fullName: 'Noe Andrew',
  initials: 'NA',
  domicile: 'Kota Medan, Sumatera Utara',
  domicileCode: '12.71',
  birthDate: '2005-05-17',
  socialContact: '@noe',
  preferredCategories: ['buku', 'pakaian'],
  emailNotifications: true,
  profileVisibility: true,
  language: 'id',
  isGoogleAccount: false,
  canChangePassword: true,
  deleteRequiresGoogle: false,
  passwordHelp: ['Your password must contain at least 8 characters.'],
);

typedef _Profile = ({
  String username,
  String fullName,
  String email,
  String domicile,
  String domicileCode,
  List<String> categories,
  String birthDate,
  String socialContact,
});

/// A signed-in user whose Profil & Pengaturan comes from Django.
class _Accounts implements AccountService, SettingsService {
  _Accounts({AccountSettings settings = _settings}) : current = settings;

  AccountSettings current;
  bool signedIn = true;
  _Profile? savedProfile;
  ({bool email, bool visible, String language})? savedPreferences;
  ({String old, String newPassword, String confirmation})? changedPassword;
  ({String? password})? deleted;
  AccountApiException? profileError;
  Completer<void>? logoutResponse;

  ({String message, AccountSettings settings}) _updated(String message) =>
      (message: message, settings: current);

  @override
  Future<AccountProfile?> getProfile() async => signedIn
      ? AccountProfile(
          username: current.username,
          email: current.email,
          isComplete: true,
        )
      : null;

  @override
  Future<AccountSettings> getSettings() async => current;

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
  }) async {
    final error = profileError;
    if (error != null) throw error;
    savedProfile = (
      username: username,
      fullName: fullName,
      email: email,
      domicile: domicile,
      domicileCode: domicileCode,
      categories: categories,
      birthDate: birthDate,
      socialContact: socialContact,
    );
    current = AccountSettings(
      username: username,
      email: email,
      fullName: fullName,
      initials: 'NS',
      domicile: domicile,
      domicileCode: domicileCode,
      birthDate: birthDate,
      socialContact: socialContact,
      preferredCategories: categories,
      passwordHelp: current.passwordHelp,
    );
    return _updated('Profil berhasil diperbarui.');
  }

  @override
  Future<({String message, AccountSettings settings})> savePreferences({
    required bool emailNotifications,
    required bool profileVisibility,
    required String language,
  }) async {
    savedPreferences = (
      email: emailNotifications,
      visible: profileVisibility,
      language: language,
    );
    return _updated('Preferensi berhasil disimpan.');
  }

  @override
  Future<({String message, AccountSettings settings})> changePassword({
    required String oldPassword,
    required String newPassword,
    required String confirmation,
  }) async {
    changedPassword = (
      old: oldPassword,
      newPassword: newPassword,
      confirmation: confirmation,
    );
    return _updated('Password berhasil diubah.');
  }

  @override
  Future<String?> deleteAccount({String? password}) async {
    deleted = (password: password);
    signedIn = false;
    return _deleted;
  }

  @override
  Future<void> logout() async {
    await logoutResponse?.future;
    signedIn = false;
  }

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
  Future<AccountProfile?> loginWithGoogle() => throw UnimplementedError();

  @override
  Future<AccountProfile> updateProfile({
    required String fullName,
    required String domicile,
    required String socialContact,
  }) => throw UnimplementedError();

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

Finder _key(String key) => find.byKey(ValueKey(key));

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _enter(WidgetTester tester, String key, String text) async {
  await tester.ensureVisible(_key(key));
  await tester.enterText(_key(key), text);
  await tester.pumpAndSettle();
}

bool _readOnly(WidgetTester tester, String key) => tester
    .widget<EditableText>(
      find.descendant(of: _key(key), matching: find.byType(EditableText)),
    )
    .readOnly;

Future<void> _openSettings(WidgetTester tester, _Accounts accounts) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(400, 800);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MyApp(accountService: accounts));
  await tester.pumpAndSettle();
  await _tap(tester, _key('nav_settings'));
}

void main() {
  testWidgets('Profil & Pengaturan looks like Profile Post', (tester) async {
    await _openSettings(tester, _Accounts());

    // Latar, header logo, dan banner hijau sama dengan tab Profile Post.
    expect(
      tester.widget<Scaffold>(_key('settings_page')).backgroundColor,
      ProfilePostColors.pageBackground,
    );
    expect(find.byType(RepairHeaderBar), findsOneWidget);
    final banner = tester.widget<Container>(_key('settings_banner'));
    expect(
      (banner.decoration! as BoxDecoration).gradient,
      ProfilePostColors.bannerGradient,
    );
    for (final text in ['NA', 'Noe Andrew', '@noew', 'noe@example.com']) {
      expect(
        find.descendant(of: _key('settings_banner'), matching: find.text(text)),
        findsOneWidget,
        reason: text,
      );
    }
    expect(
      tester.widget<Text>(_key('settings_banner_location')).data,
      'Kota Medan, Sumatera Utara',
    );
    // Font tetap Plus Jakarta Sans seperti web, bukan font bawaan Profile Post.
    for (final text in ['Profil & Pengaturan', 'Noe Andrew', 'Username']) {
      expect(
        tester.widget<Text>(find.text(text)).style?.fontFamily,
        Brand.fontFamily,
        reason: text,
      );
    }
    for (final text in [
      'Profil & Pengaturan',
      'Kelola data diri, kategori favorit, dan keamanan akunmu.',
      'NA',
      'Noe Andrew',
      'noe@example.com',
      'Username',
      'Lokasi',
      'Barang Ditukar',
      'Reputasi',
      'Edit Profil',
      'Keluar dari Akun',
      'Preferensi',
      'Keamanan',
      'Hapus akun',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    for (final category in [
      'Elektronik',
      'Buku',
      'Pakaian',
      'Perabot',
      'Hobi',
    ]) {
      expect(find.text(category), findsOneWidget, reason: category);
    }
    // Statistik belum punya data, sama seperti web.
    expect(find.text('—'), findsNWidgets(2));
    expect(find.text('Belum ada data'), findsNWidgets(2));

    // Sebelum Edit Profil, username dan lokasi hanya bisa dibaca.
    expect(_readOnly(tester, 'settings_username'), isTrue);
    expect(_readOnly(tester, 'settings_location'), isTrue);
    expect(_key('settings_full_name'), findsNothing);
    expect(tester.widget(_key('settings_edit')), isA<BrandButton>());
  });

  testWidgets('Edit Profil unlocks every field and Simpan Profil saves them', (
    tester,
  ) async {
    final accounts = _Accounts();
    await _openSettings(tester, accounts);

    await _tap(tester, _key('settings_edit'));
    expect(_readOnly(tester, 'settings_username'), isFalse);
    for (final label in [
      'Nama lengkap',
      'Email',
      'Tanggal lahir',
      'Kontak pilihan',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(find.text('Simpan Profil'), findsOneWidget);
    expect(find.text('Batal'), findsOneWidget);

    await _enter(tester, 'settings_username', 'noe_baru');
    await _enter(tester, 'settings_full_name', 'Noe Andrew Silalahi');
    await _enter(tester, 'settings_email', 'noe.baru@example.com');
    await _enter(tester, 'settings_birth_date', '2005-05-18');
    await _enter(tester, 'settings_social_contact', '@noe.baru');
    await _tap(tester, find.text('Hobi'));
    await _tap(tester, find.text('Pakaian'));
    await _tap(tester, _key('settings_save'));

    final saved = accounts.savedProfile!;
    expect(saved.username, 'noe_baru');
    expect(saved.fullName, 'Noe Andrew Silalahi');
    expect(saved.email, 'noe.baru@example.com');
    expect(saved.domicile, 'Kota Medan, Sumatera Utara');
    expect(saved.domicileCode, '12.71');
    expect(saved.categories, ['buku', 'hobi']);
    expect(saved.birthDate, '2005-05-18');
    expect(saved.socialContact, '@noe.baru');
    expect(find.text('Profil berhasil diperbarui.'), findsOneWidget);
    expect(find.text('NS'), findsOneWidget);
    expect(_key('settings_edit'), findsOneWidget);
    expect(_readOnly(tester, 'settings_username'), isTrue);
  });

  testWidgets('Batal puts the saved values back', (tester) async {
    final accounts = _Accounts();
    await _openSettings(tester, accounts);

    await _tap(tester, _key('settings_edit'));
    await _enter(tester, 'settings_username', 'tidak_jadi');
    await _tap(tester, _key('settings_cancel'));

    expect(
      tester
          .widget<EditableText>(
            find.descendant(
              of: _key('settings_username'),
              matching: find.byType(EditableText),
            ),
          )
          .controller
          .text,
      'noew',
    );
    expect(_key('settings_full_name'), findsNothing);
    expect(accounts.savedProfile, isNull);
  });

  testWidgets('Profile errors from Django stay on the form', (tester) async {
    final accounts = _Accounts()
      ..profileError = const AccountApiException(
        'Username ini sudah digunakan oleh akun lain.',
      );
    await _openSettings(tester, accounts);

    await _tap(tester, _key('settings_edit'));
    await _tap(tester, _key('settings_save'));

    expect(
      find.text('Username ini sudah digunakan oleh akun lain.'),
      findsOneWidget,
    );
    expect(_key('settings_save'), findsOneWidget);
  });

  testWidgets('Preferensi saves notifications, visibility and language', (
    tester,
  ) async {
    final accounts = _Accounts();
    await _openSettings(tester, accounts);

    await _tap(tester, find.text('Preferensi'));
    expect(
      find.text('Sesuaikan notifikasi, privasi profil, dan bahasa aplikasi.'),
      findsOneWidget,
    );
    expect(find.text('Notifikasi email'), findsOneWidget);
    expect(find.text('Profil dapat dilihat pengguna lain'), findsOneWidget);
    expect(find.text('Bahasa Indonesia'), findsOneWidget);

    await _tap(tester, _key('pref_email_notifications'));
    await _tap(tester, _key('pref_language'));
    await _tap(tester, find.text('English').last);
    expect(tester.widget(_key('pref_save')), isA<BrandButton>());
    await _tap(tester, _key('pref_save'));

    expect(accounts.savedPreferences, (
      email: false,
      visible: true,
      language: 'en',
    ));
    expect(find.text('Preferensi berhasil disimpan.'), findsOneWidget);
  });

  testWidgets('Keamanan changes the RePair password', (tester) async {
    final accounts = _Accounts();
    await _openSettings(tester, accounts);

    await _tap(tester, find.text('Keamanan'));
    for (final text in [
      'Ubah kata sandi RePair',
      'Masukkan kata sandi saat ini sebelum membuat kata sandi baru.',
      'Old password',
      'New password',
      'New password confirmation',
      'Your password must contain at least 8 characters.',
      'Enter the same password as before, for verification.',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.text('Akun Google'), findsNothing);

    await _enter(tester, 'password_old', 'Rahasia-Kuat-2026');
    await _enter(tester, 'password_new', 'Kata-Sandi-Baru-2026');
    await _enter(tester, 'password_confirm', 'Kata-Sandi-Baru-2026');
    expect(tester.widget(_key('password_save')), isA<BrandButton>());
    await _tap(tester, _key('password_save'));

    expect(accounts.changedPassword, (
      old: 'Rahasia-Kuat-2026',
      newPassword: 'Kata-Sandi-Baru-2026',
      confirmation: 'Kata-Sandi-Baru-2026',
    ));
    expect(find.text('Password berhasil diubah.'), findsOneWidget);
  });

  testWidgets('Google accounts without a password see the Google note', (
    tester,
  ) async {
    await _openSettings(
      tester,
      _Accounts(
        settings: const AccountSettings(
          username: 'noe.andrew',
          email: 'noe.andrew@gmail.com',
          fullName: 'Noe Andrew',
          initials: 'NA',
          isGoogleAccount: true,
          canChangePassword: false,
          deleteRequiresGoogle: true,
        ),
      ),
    );

    await _tap(tester, find.text('Keamanan'));
    expect(find.text('Akun Google'), findsOneWidget);
    expect(
      find.text(
        'Akunmu terhubung dengan Google. Gunakan username dan password '
        'RePair setelah verifikasi Google.',
      ),
      findsOneWidget,
    );
    expect(find.text('Ubah kata sandi RePair'), findsNothing);
  });

  testWidgets('Hapus akun needs the password and confirmation, then Login', (
    tester,
  ) async {
    final accounts = _Accounts();
    await _openSettings(tester, accounts);

    await _tap(tester, find.text('Hapus akun'));
    expect(
      find.text(
        'Akun, profil, postingan barang, dan semua data milikmu akan dihapus '
        'permanen dan tidak dapat dipulihkan. Kamu akan keluar dari semua '
        'perangkat. Setelahnya, kamu dapat mendaftar lagi dengan email dan '
        'akun Google yang sama.',
      ),
      findsOneWidget,
    );
    expect(find.text('Password saat ini'), findsOneWidget);
    expect(
      find.text(
        'Saya memahami bahwa akun, profil, dan semua data milik saya akan '
        'dihapus permanen dan tidak dapat dipulihkan.',
      ),
      findsOneWidget,
    );

    await _enter(tester, 'delete_password', 'Rahasia-Kuat-2026');
    await _tap(tester, _key('delete_submit'));
    expect(
      find.text('Centang konfirmasi untuk menghapus akun.'),
      findsOneWidget,
    );
    expect(accounts.deleted, isNull);

    await _tap(tester, _key('delete_confirm'));
    await _tap(tester, _key('delete_submit'));

    expect(accounts.deleted?.password, 'Rahasia-Kuat-2026');
    expect(find.byKey(const ValueKey('login_username')), findsOneWidget);
    expect(find.byKey(const ValueKey('repair_navbar')), findsNothing);
    expect(find.text(_deleted), findsOneWidget);
  });

  testWidgets('Google-only accounts verify with Google instead of a password', (
    tester,
  ) async {
    final accounts = _Accounts(
      settings: const AccountSettings(
        username: 'noe.andrew',
        email: 'noe.andrew@gmail.com',
        isGoogleAccount: true,
        canChangePassword: false,
        deleteRequiresGoogle: true,
      ),
    );
    await _openSettings(tester, accounts);

    await _tap(tester, find.text('Hapus akun'));
    expect(_key('delete_password'), findsNothing);
    await _tap(tester, _key('delete_confirm'));
    await _tap(tester, _key('delete_submit'));

    expect(accounts.deleted, (password: null));
    expect(find.byKey(const ValueKey('login_username')), findsOneWidget);
  });

  testWidgets('Keluar dari Akun can be retried after a failure', (
    tester,
  ) async {
    final pending = Completer<void>();
    final accounts = _Accounts()..logoutResponse = pending;
    await _openSettings(tester, accounts);

    final logout = _key('account_logout');
    await tester.ensureVisible(logout);
    await tester.tap(logout);
    await tester.pump();
    pending.completeError(const AccountApiException('Gagal mengakhiri sesi.'));
    await tester.pumpAndSettle();
    expect(find.text('Gagal mengakhiri sesi.'), findsOneWidget);
    expect(find.text('Profil & Pengaturan'), findsOneWidget);

    accounts.logoutResponse = null;
    await _tap(tester, logout);
    expect(find.byKey(const ValueKey('login_username')), findsOneWidget);
  });
}
