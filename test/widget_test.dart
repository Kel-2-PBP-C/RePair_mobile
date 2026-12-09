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

class _TestAccounts implements AccountService {
  AccountProfile? profile;
  AccountApiException? readError;
  Completer<void>? logoutResponse;
  ({String username, String password})? registration;

  /// Email yang diisi kemudian di Profil & Pengaturan; Register tidak memintanya.
  String email = '';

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
    required String password,
  }) async {
    final error = registerError;
    if (error != null) throw error;
    registration = (username: username, password: password);
    return profile = AccountProfile(username: username, email: email);
  }

  AccountApiException? registerError;

  @override
  Future<AccountProfile> login({
    required String username,
    required String password,
  }) async {
    final registered = registration;
    // Sama seperti web: kolom login menerima username atau email.
    if (registered == null ||
        (registered.username != username &&
            (email.isEmpty || email != username)) ||
        registered.password != password) {
      throw const AccountApiException('Username atau password salah.');
    }
    return profile = AccountProfile(
      username: registered.username,
      email: email,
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
  Future<AccountProfile> skipProfileCompletion() async =>
      profile = AccountProfile(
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
  ..registration = (username: 'noe', password: 'password123')
  ..email = 'noe@example.com';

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

/// The main page: the shell with the shared bottom navbar.
final _main = find.byKey(const ValueKey('repair_navbar'));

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
      expect(_main, findsNothing);
    });

    testWidgets('An existing session opens straight to the main page', (
      tester,
    ) async {
      await pumpApp(
        tester,
        service: _TestAccounts()..profile = _completeProfile,
      );

      expect(_main, findsOneWidget);
      expect(_loginUsername, findsNothing);
    });

    testWidgets(
      'Logging in opens the main page even when the profile is incomplete',
      (tester) async {
        await pumpApp(tester, service: _withAccount());
        await logIn(tester);

        expect(_main, findsOneWidget);
        expect(find.text('Lengkapi Profil'), findsNothing);
        expect(_loginUsername, findsNothing);

        // Main menjadi halaman paling bawah; Back tidak membuka login lagi.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(_main, findsOneWidget);
        expect(_loginUsername, findsNothing);
      },
    );

    testWidgets(
      'Registering signs the user in and opens Lengkapi Profil first',
      (tester) async {
        final service = _TestAccounts();
        await pumpApp(tester, service: service);
        await tapVisible(tester, find.text('Belum punya akun? Register'));

        // Revisi: Register hanya username, password, dan konfirmasi password.
        expect(find.byKey(const ValueKey('register_email')), findsNothing);
        expect(find.text('Email'), findsNothing);
        for (final label in ['Username', 'Password', 'Konfirmasi password']) {
          expect(find.text(label), findsOneWidget, reason: label);
        }

        await enterField(tester, 'register_username', 'baru');
        await enterField(tester, 'register_password', 'password123');
        await enterField(tester, 'register_confirm_password', 'password123');
        await tapVisible(tester, find.byKey(const ValueKey('register_submit')));

        expect(service.registration, (
          username: 'baru',
          password: 'password123',
        ));
        // Akun baru melengkapi profil dulu, seperti complete_profile di web.
        expect(find.text('Lengkapi Profil'), findsOneWidget);
        expect(_main, findsNothing);
        expect(_loginUsername, findsNothing);
        expect(find.byKey(const ValueKey('register_submit')), findsNothing);

        await tapVisible(tester, find.byKey(const ValueKey('complete_skip')));
        expect(_main, findsOneWidget);
      },
    );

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
        expect(_main, findsNothing);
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

        await tapVisible(tester, find.byKey(const ValueKey('register_submit')));
        expect(find.text('Masukkan username.'), findsOneWidget);
        expect(find.text('Password minimal 8 karakter.'), findsOneWidget);
        expect(find.text('Ulangi password.'), findsOneWidget);

        await enterField(tester, 'register_username', 'mobile');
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
        // Halaman berikutnya bukan bagian form; ukur form register saja.
        tester.view.physicalSize = const Size(400, 800);
        tester.platformDispatcher.clearTextScaleFactorTestValue();
        await tester.pumpAndSettle();
        await tapVisible(tester, find.byKey(const ValueKey('register_submit')));

        expect(find.text('Lengkapi Profil'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Register shows the server error and the password eye buttons work',
      (tester) async {
        final service = _TestAccounts()
          ..registerError = const AccountApiException(
            'Username ini sudah digunakan. Pilih username lain.',
          );
        await pumpApp(tester, service: service);
        await tapVisible(tester, find.text('Belum punya akun? Register'));

        bool obscured(String key) => tester
            .widget<EditableText>(
              find.descendant(
                of: find.byKey(ValueKey(key)),
                matching: find.byType(EditableText),
              ),
            )
            .obscureText;
        expect(obscured('register_password'), isTrue);
        await tapVisible(tester, find.byTooltip('Tampilkan password'));
        expect(obscured('register_password'), isFalse);
        await tapVisible(
          tester,
          find.byTooltip('Tampilkan konfirmasi password'),
        );
        expect(obscured('register_confirm_password'), isFalse);

        await enterField(tester, 'register_username', 'dipakai');
        await enterField(tester, 'register_password', 'password123');
        await enterField(tester, 'register_confirm_password', 'password123');
        // Tombol Done di keyboard juga mengirim form.
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(
          find.text('Username ini sudah digunakan. Pilih username lain.'),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('register_submit')), findsOneWidget);

        // Mengetik lagi menghapus pesan error.
        await enterField(tester, 'register_username', 'baru');
        expect(
          find.text('Username ini sudah digunakan. Pilih username lain.'),
          findsNothing,
        );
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
      expect(_main, findsNothing);
      service.readError = null;
      await tapVisible(tester, find.text('Coba lagi'));
      expect(_main, findsOneWidget);
    });
  });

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
      expect(_main, findsOneWidget);
      // Revisi: tidak ada langkah membuat username/password.
      expect(_loginUsername, findsNothing);
      expect(find.text('Lengkapi Profil'), findsNothing);
    });

    testWidgets(
      'Google from the register form goes straight to the main page',
      (tester) async {
        final service = _TestAccounts()..googleAccount = googleProfile;
        await pumpApp(tester, service: service);
        await tapVisible(tester, find.text('Belum punya akun? Register'));
        await tapVisible(tester, googleButton);

        expect(service.googleAttempts, 1);
        expect(_main, findsOneWidget);
        expect(find.byKey(const ValueKey('register_submit')), findsNothing);
      },
    );

    testWidgets(
      'A returning Google account goes to main even with an unfinished profile',
      (tester) async {
        // Akun lama (misalnya dibuat lewat Register) tidak diminta mengisi apa pun lagi.
        final service = _TestAccounts()
          ..googleAccount = const AccountProfile(
            username: 'barter',
            email: 'noe.andrew@gmail.com',
          );
        await pumpApp(tester, service: service);
        await tapVisible(tester, googleButton);

        expect(_main, findsOneWidget);
        expect(find.text('Lengkapi Profil'), findsNothing);
        expect(_loginUsername, findsNothing);
      },
    );

    testWidgets('A new Google account from Register opens Lengkapi Profil', (
      tester,
    ) async {
      final service = _TestAccounts()
        ..googleAccount = const AccountProfile(
          username: 'noe.andrew',
          email: 'noe.andrew@gmail.com',
          isNewAccount: true,
        );
      await pumpApp(tester, service: service);
      await tapVisible(tester, find.text('Belum punya akun? Register'));
      await tapVisible(tester, googleButton);

      expect(find.text('Lengkapi Profil'), findsOneWidget);
      expect(_main, findsNothing);
    });

    testWidgets('Closing the Google account picker keeps the form quietly', (
      tester,
    ) async {
      final service = _TestAccounts();
      await pumpApp(tester, service: service);
      await tapVisible(tester, googleButton);

      expect(service.googleAttempts, 1);
      expect(_loginUsername, findsOneWidget);
      expect(_main, findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.textContaining('Google'), findsOneWidget);
    });

    testWidgets('A Google error is shown on the form', (tester) async {
      const message = 'Akun ini tidak aktif. Hubungi pengelola aplikasi.';
      await pumpApp(
        tester,
        service: _TestAccounts()
          ..googleError = const AccountApiException(message),
      );
      await tapVisible(tester, googleButton);

      expect(find.text(message), findsOneWidget);
      expect(_loginUsername, findsOneWidget);
      expect(_main, findsNothing);
    });

    testWidgets('Login accepts a username or an email, like the web', (
      tester,
    ) async {
      await pumpApp(tester, service: _withAccount());
      expect(find.text('Username atau email'), findsOneWidget);

      await logIn(tester, username: 'noe@example.com');
      expect(_main, findsOneWidget);
    });
  });
}
