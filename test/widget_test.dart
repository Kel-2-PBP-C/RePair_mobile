// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:repair_mobile/accounts/models/account_profile.dart';
import 'package:repair_mobile/accounts/services/account_api_service.dart';
import 'package:repair_mobile/main.dart';
import 'package:repair_mobile/shared/navi.dart';

class _TestAccounts implements AccountService {
  AccountProfile? profile;
  AccountApiException? readError;
  Completer<void>? logoutResponse;
  ({String username, String email, String password})? registration;

  @override
  Future<AccountProfile?> getProfile() async {
    final error = readError;
    if (error != null) throw error;
    return profile;
  }

  @override
  Future<void> register({
    required String username,
    required String email,
    required String password,
  }) async {
    registration = (username: username, email: email, password: password);
  }

  @override
  Future<AccountProfile> login({
    required String username,
    required String password,
  }) async {
    final registered = registration;
    if (registered == null ||
        registered.username != username ||
        registered.password != password) {
      throw const AccountApiException('Username atau password salah.');
    }
    return profile = AccountProfile(
      username: username,
      email: registered.email,
    );
  }

  @override
  Future<AccountProfile> updateProfile({
    required String fullName,
    required String domicile,
    required String socialContact,
  }) async {
    return profile = AccountProfile(
      username: profile!.username,
      email: profile!.email,
      fullName: fullName,
      domicile: domicile,
      socialContact: socialContact,
      isComplete: true,
    );
  }

  @override
  Future<void> logout() async {
    await logoutResponse?.future;
    profile = null;
  }

  @override
  void close() {}
}

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> enterField(WidgetTester tester, String key, String value) async {
  final finder = find.byKey(ValueKey(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.enterText(finder, value);
  await tester.pumpAndSettle();
}

Future<void> openAccounts(WidgetTester tester) async {
  await tapVisible(tester, find.byKey(const ValueKey('account_entry')));
}

Future<void> pumpApp(WidgetTester tester, {AccountService? service}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(400, 800);
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  await tester.pumpWidget(MyApp(accountService: service ?? _TestAccounts()));
}

void main() {
  testWidgets('Existing navigation remains and Akun opens the account module', (
    tester,
  ) async {
    await pumpApp(tester);

    expect(find.byType(Nav), findsOneWidget);
    expect(find.text('Posts'), findsOneWidget);
    expect(find.text('Keranjang'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);

    await openAccounts(tester);

    expect(find.text('Barang lama, cerita baru.'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
    expect(find.text('Register'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(Nav), findsOneWidget);
  });

  testWidgets(
    'Restoring an existing session can be retried after a network failure',
    (tester) async {
      final service = _TestAccounts()
        ..profile = const AccountProfile(
          username: 'lama',
          email: 'lama@example.com',
          fullName: 'Nama Lama',
          domicile: 'Depok',
          socialContact: '@lama',
          isComplete: true,
        )
        ..readError = const AccountApiException('Koneksi terputus.');
      await pumpApp(tester, service: service);
      await openAccounts(tester);
      expect(find.text('Koneksi terputus.'), findsOneWidget);
      service.readError = null;
      await tapVisible(tester, find.text('Coba lagi'));
      expect(find.text('Nama Lama'), findsOneWidget);
      expect(find.text('Profil & Settings'), findsOneWidget);
    },
  );

  testWidgets('Account flow saves edits, retains state, and logs out safely', (
    tester,
  ) async {
    await pumpApp(tester);
    await openAccounts(tester);
    await tapVisible(tester, find.text('Register'));

    await enterField(tester, 'register_username', 'noe');
    await enterField(tester, 'register_email', 'noe@example.com');
    await enterField(tester, 'register_password', 'password123');
    await enterField(tester, 'register_confirm_password', 'password123');
    await tapVisible(tester, find.byKey(const ValueKey('register_submit')));

    expect(find.byKey(const ValueKey('login_username')), findsOneWidget);
    await enterField(tester, 'login_username', 'noe');
    await enterField(tester, 'login_password', 'password123');
    await tapVisible(tester, find.byKey(const ValueKey('login_submit')));

    expect(find.text('Lengkapi Profil'), findsOneWidget);
    await enterField(tester, 'profile_full_name', 'Noe Andrew');
    await enterField(tester, 'profile_domicile', 'Depok, Jawa Barat');
    await enterField(tester, 'profile_social_contact', 'Instagram @noe');
    await tapVisible(tester, find.byKey(const ValueKey('profile_save')));

    expect(find.text('Profil & Settings'), findsOneWidget);
    expect(find.text('Noe Andrew'), findsOneWidget);
    expect(find.text('Depok, Jawa Barat'), findsOneWidget);
    expect(find.text('Instagram @noe'), findsOneWidget);

    await tapVisible(tester, find.byKey(const ValueKey('profile_edit')));
    expect(
      tester
          .widget<TextFormField>(
            find.byKey(const ValueKey('profile_full_name')),
          )
          .controller!
          .text,
      'Noe Andrew',
    );
    await enterField(tester, 'profile_domicile', 'Bogor, Jawa Barat');
    await tapVisible(tester, find.byKey(const ValueKey('profile_save')));
    expect(find.text('Bogor, Jawa Barat'), findsOneWidget);
    expect(find.text('Depok, Jawa Barat'), findsNothing);

    // Closing and reopening the module keeps this app session's account.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(Nav), findsOneWidget);
    await openAccounts(tester);
    expect(find.text('Profil & Settings'), findsOneWidget);
    expect(find.text('Bogor, Jawa Barat'), findsOneWidget);

    await tapVisible(tester, find.byKey(const ValueKey('account_logout')));
    expect(find.byKey(const ValueKey('login_username')), findsOneWidget);
    expect(find.text('Noe Andrew'), findsNothing);

    // A system Back action after logout must never reveal the old profile.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Barang lama, cerita baru.'), findsOneWidget);
    expect(find.text('Profil & Settings'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await openAccounts(tester);
    expect(find.text('Barang lama, cerita baru.'), findsOneWidget);
    expect(find.text('Noe Andrew'), findsNothing);
  });

  testWidgets(
    'A failed logout can be retried without losing the active profile',
    (tester) async {
      final pending = Completer<void>();
      final service = _TestAccounts()
        ..profile = const AccountProfile(
          username: 'lama',
          email: 'lama@example.com',
          isComplete: true,
        )
        ..logoutResponse = pending;
      await pumpApp(tester, service: service);
      await openAccounts(tester);
      final logout = find.byKey(const ValueKey('account_logout'));
      await tester.ensureVisible(logout);
      await tester.tap(logout);
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.binding.handlePopRoute();
      pending.completeError(
        const AccountApiException('Gagal mengakhiri sesi.'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Gagal mengakhiri sesi.'), findsOneWidget);
      expect(find.text('Profil & Settings'), findsOneWidget);
      service.logoutResponse = null;
      await tapVisible(tester, logout);
      expect(find.byKey(const ValueKey('login_username')), findsOneWidget);
    },
  );

  testWidgets(
    'Login validates required fields and rejects unknown credentials',
    (tester) async {
      await pumpApp(tester);
      await openAccounts(tester);
      await tapVisible(tester, find.text('Login'));
      await tapVisible(tester, find.byKey(const ValueKey('login_submit')));

      expect(find.text('Masukkan username.'), findsOneWidget);
      expect(find.text('Masukkan password.'), findsOneWidget);

      await enterField(tester, 'login_username', 'unknown');
      await enterField(tester, 'login_password', 'wrong-password');
      await tapVisible(tester, find.byKey(const ValueKey('login_submit')));

      expect(find.text('Username atau password salah.'), findsOneWidget);
      expect(find.byKey(const ValueKey('login_username')), findsOneWidget);
      expect(find.text('Profil & Settings'), findsNothing);
    },
  );

  testWidgets(
    'Register scrolls on small screens and checks password agreement',
    (tester) async {
      await pumpApp(tester);
      await openAccounts(tester);

      // Resize after leaving the shared navigation to exercise the owned forms.
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      tester.platformDispatcher.textScaleFactorTestValue = 1.4;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      });
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Register'));

      await enterField(tester, 'register_username', 'mobile');
      await enterField(tester, 'register_email', 'mobile@example.com');
      await enterField(tester, 'register_password', 'password123');
      await enterField(
        tester,
        'register_confirm_password',
        'different-password',
      );
      await tapVisible(tester, find.byKey(const ValueKey('register_submit')));

      expect(find.text('Konfirmasi password belum sama.'), findsOneWidget);
      expect(find.byKey(const ValueKey('register_submit')), findsOneWidget);

      await enterField(tester, 'register_confirm_password', 'password123');
      await tapVisible(tester, find.byKey(const ValueKey('register_submit')));

      expect(find.byKey(const ValueKey('login_username')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
