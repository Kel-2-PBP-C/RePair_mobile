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

  /// Akun yang dipilih di Google; null berarti pengguna menutup pemilih akun.
  AccountProfile? googleAccount;
  AccountApiException? googleError;
  int googleAttempts = 0;

  @override
  Future<AccountProfile?> getProfile() async {
    final error = readError;
    if (error != null) throw error;
    return profile;
  }

  /// Register langsung membuat sesi, sama seperti `POST /api/accounts/register/`.
  @override
  Future<AccountProfile> register({
    required String username,
    required String email,
    required String password,
  }) async {
    registration = (username: username, email: email, password: password);
    return profile = AccountProfile(username: username, email: email);
  }

  @override
  Future<AccountProfile> login({
    required String username,
    required String password,
  }) async {
    final registered = registration;
    // Sama seperti web: kolom login menerima username atau email.
    if (registered == null ||
        (registered.username != username && registered.email != username) ||
        registered.password != password) {
      throw const AccountApiException('Username atau password salah.');
    }
    return profile = AccountProfile(
      username: registered.username,
      email: registered.email,
    );
  }

  @override
  Future<AccountProfile?> loginWithGoogle() async {
    googleAttempts++;
    final error = googleError;
    if (error != null) throw error;
    final account = googleAccount;
    if (account != null) profile = account;
    return account;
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
  Future<AccountProfile> completeProfile({
    required String username,
    required String domicile,
    required String domicileCode,
    required List<String> categories,
  }) async => profile = AccountProfile(
    username: username,
    email: profile!.email,
    domicile: domicile,
    isComplete: true,
  );

  @override
  Future<AccountProfile> skipProfileCompletion() async => profile =
      AccountProfile(
        username: profile!.username,
        email: profile!.email,
        isComplete: true,
      );

  @override
  void close() {}
}

const _completeProfile = AccountProfile(
  username: 'lama',
  email: 'lama@example.com',
  fullName: 'Nama Lama',
  domicile: 'Depok',
  socialContact: '@lama',
  isComplete: true,
);

_TestAccounts _withAccount() => _TestAccounts()
  ..registration = (
    username: 'noe',
    email: 'noe@example.com',
    password: 'password123',
  );

final _loginUsername = find.byKey(const ValueKey('login_username'));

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

Future<void> logIn(
  WidgetTester tester, {
  String username = 'noe',
  String password = 'password123',
}) async {
  await enterField(tester, 'login_username', username);
  await enterField(tester, 'login_password', password);
  await tapVisible(tester, find.byKey(const ValueKey('login_submit')));
}

Future<void> pumpApp(WidgetTester tester, {AccountService? service}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(400, 800);
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  await tester.pumpWidget(MyApp(accountService: service ?? _TestAccounts()));
  await tester.pumpAndSettle();
}

void main() {
  group('Revisi: login/register dulu, lalu langsung ke main', () {
    testWidgets('Opening the app without a session shows the login form', (
      tester,
    ) async {
      await pumpApp(tester);

      expect(_loginUsername, findsOneWidget);
      expect(find.byKey(const ValueKey('login_password')), findsOneWidget);
      expect(find.byKey(const ValueKey('login_submit')), findsOneWidget);
      expect(find.text('Belum punya akun? Register'), findsOneWidget);
      expect(find.byType(Nav), findsNothing);
    });

    testWidgets('An existing session opens straight to the main page', (
      tester,
    ) async {
      await pumpApp(
        tester,
        service: _TestAccounts()..profile = _completeProfile,
      );

      expect(find.byType(Nav), findsOneWidget);
      expect(_loginUsername, findsNothing);
    });

    testWidgets(
      'Logging in opens the main page even when the profile is incomplete',
      (tester) async {
        await pumpApp(tester, service: _withAccount());
        await logIn(tester);

        expect(find.byType(Nav), findsOneWidget);
        expect(find.text('Lengkapi Profil'), findsNothing);
        expect(_loginUsername, findsNothing);

        // Main menjadi halaman paling bawah; Back tidak membuka login lagi.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(Nav), findsOneWidget);
        expect(_loginUsername, findsNothing);
      },
    );

    testWidgets('Registering signs the user in and opens Lengkapi Profil first', (
      tester,
    ) async {
      final service = _TestAccounts();
      await pumpApp(tester, service: service);
      await tapVisible(tester, find.text('Belum punya akun? Register'));

      await enterField(tester, 'register_username', 'baru');
      await enterField(tester, 'register_email', 'baru@example.com');
      await enterField(tester, 'register_password', 'password123');
      await enterField(tester, 'register_confirm_password', 'password123');
      await tapVisible(tester, find.byKey(const ValueKey('register_submit')));

      expect(service.registration?.username, 'baru');
      expect(service.registration?.email, 'baru@example.com');
      // Akun baru melengkapi profil dulu, seperti complete_profile di web.
      expect(find.text('Lengkapi Profil'), findsOneWidget);
      expect(find.byType(Nav), findsNothing);
      expect(_loginUsername, findsNothing);
      expect(find.byKey(const ValueKey('register_submit')), findsNothing);

      await tapVisible(tester, find.byKey(const ValueKey('complete_skip')));
      expect(find.byType(Nav), findsOneWidget);
    });

    testWidgets(
      'Login validates required fields and rejects unknown credentials',
      (tester) async {
        await pumpApp(tester);
        await tapVisible(tester, find.byKey(const ValueKey('login_submit')));

        expect(find.text('Masukkan username.'), findsOneWidget);
        expect(find.text('Masukkan password.'), findsOneWidget);

        await logIn(tester, username: 'unknown', password: 'wrong-password');

        expect(find.text('Username atau password salah.'), findsOneWidget);
        expect(_loginUsername, findsOneWidget);
        expect(find.byType(Nav), findsNothing);
      },
    );

    testWidgets(
      'Register scrolls on small screens and checks password agreement',
      (tester) async {
        await pumpApp(tester);
        tester.view.physicalSize = const Size(320, 640);
        tester.platformDispatcher.textScaleFactorTestValue = 1.4;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpAndSettle();
        await tapVisible(tester, find.text('Belum punya akun? Register'));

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
        // Main (Nav) milik modul lain; ukur form register saja di layar kecil.
        tester.view.physicalSize = const Size(400, 800);
        tester.platformDispatcher.clearTextScaleFactorTestValue();
        await tester.pumpAndSettle();
        await tapVisible(tester, find.byKey(const ValueKey('register_submit')));

        expect(find.text('Lengkapi Profil'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('A session check can be retried after a network failure', (
      tester,
    ) async {
      final service = _TestAccounts()
        ..profile = _completeProfile
        ..readError = const AccountApiException('Koneksi terputus.');
      await pumpApp(tester, service: service);

      expect(find.text('Koneksi terputus.'), findsOneWidget);
      expect(find.byType(Nav), findsNothing);
      service.readError = null;
      await tapVisible(tester, find.text('Coba lagi'));
      expect(find.byType(Nav), findsOneWidget);
    });
  });

  testWidgets(
    'Profile is completed and edited from Akun, and logout returns to login',
    (tester) async {
      await pumpApp(tester, service: _withAccount());
      await logIn(tester);
      await openAccounts(tester);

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

      // Menutup dan membuka Akun lagi tetap memakai sesi yang sama.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(Nav), findsOneWidget);
      await openAccounts(tester);
      expect(find.text('Bogor, Jawa Barat'), findsOneWidget);

      await tapVisible(tester, find.byKey(const ValueKey('account_logout')));
      expect(_loginUsername, findsOneWidget);
      expect(find.byType(Nav), findsNothing);
      expect(find.text('Noe Andrew'), findsNothing);

      // Back setelah logout tidak boleh membuka main atau profil lama.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(Nav), findsNothing);
      expect(find.text('Profil & Settings'), findsNothing);
    },
  );

  testWidgets(
    'A failed logout can be retried without losing the active profile',
    (tester) async {
      final pending = Completer<void>();
      final service = _TestAccounts()
        ..profile = _completeProfile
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
      expect(_loginUsername, findsOneWidget);
      expect(find.byType(Nav), findsNothing);
    },
  );

  group('Google sebagai pilihan di Login dan Register', () {
    final googleButton = find.byKey(const ValueKey('google_sign_in'));
    // Akun Google yang sudah pernah melengkapi profil; akun Google baru
    // diuji di test/accounts/complete_profile_test.dart.
    const googleProfile = AccountProfile(
      username: 'noe.andrew',
      email: 'noe.andrew@gmail.com',
      fullName: 'Noe Andrew',
      isComplete: true,
    );

    testWidgets('Login and Register both offer Google as an option', (
      tester,
    ) async {
      await pumpApp(tester);
      expect(googleButton, findsOneWidget);
      expect(find.text('Lanjutkan dengan Google'), findsOneWidget);

      await tapVisible(tester, find.text('Belum punya akun? Register'));
      expect(find.byKey(const ValueKey('register_submit')), findsOneWidget);
      expect(googleButton, findsOneWidget);
    });

    testWidgets('Google from the login form goes straight to the main page', (
      tester,
    ) async {
      final service = _TestAccounts()..googleAccount = googleProfile;
      await pumpApp(tester, service: service);
      await tapVisible(tester, googleButton);

      expect(service.googleAttempts, 1);
      expect(find.byType(Nav), findsOneWidget);
      // Revisi: tidak ada langkah membuat username/password.
      expect(_loginUsername, findsNothing);
      expect(find.text('Lengkapi Profil'), findsNothing);
    });

    testWidgets('Google from the register form goes straight to the main page', (
      tester,
    ) async {
      final service = _TestAccounts()..googleAccount = googleProfile;
      await pumpApp(tester, service: service);
      await tapVisible(tester, find.text('Belum punya akun? Register'));
      await tapVisible(tester, googleButton);

      expect(service.googleAttempts, 1);
      expect(find.byType(Nav), findsOneWidget);
      expect(find.byKey(const ValueKey('register_submit')), findsNothing);
    });

    testWidgets('Closing the Google account picker keeps the form quietly', (
      tester,
    ) async {
      final service = _TestAccounts();
      await pumpApp(tester, service: service);
      await tapVisible(tester, googleButton);

      expect(service.googleAttempts, 1);
      expect(_loginUsername, findsOneWidget);
      expect(find.byType(Nav), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.textContaining('Google'), findsOneWidget);
    });

    testWidgets('A Google error is shown on the form', (tester) async {
      const message =
          'Email ini sudah terdaftar di RePair. Masuk dengan username dan password.';
      await pumpApp(
        tester,
        service: _TestAccounts()
          ..googleError = const AccountApiException(message),
      );
      await tapVisible(tester, googleButton);

      expect(find.text(message), findsOneWidget);
      expect(_loginUsername, findsOneWidget);
      expect(find.byType(Nav), findsNothing);
    });

    testWidgets('Login accepts a username or an email, like the web', (
      tester,
    ) async {
      await pumpApp(tester, service: _withAccount());
      expect(find.text('Username atau email'), findsOneWidget);

      await logIn(tester, username: 'noe@example.com');
      expect(find.byType(Nav), findsOneWidget);
    });
  });
}
