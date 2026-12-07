import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/accounts/models/account_profile.dart';
import 'package:repair_mobile/accounts/models/account_settings.dart';
import 'package:repair_mobile/accounts/services/account_api_service.dart';
import 'package:repair_mobile/accounts/services/settings_service.dart';
import 'package:repair_mobile/main.dart';

/// A user who is already signed in with a complete profile.
class _SignedIn implements AccountService, SettingsService {
  AccountProfile? profile = const AccountProfile(
    username: 'noe',
    email: 'noe@example.com',
    fullName: 'Noe Andrew',
    domicile: 'Kota Depok, Jawa Barat',
    socialContact: '@noe',
    isComplete: true,
  );

  @override
  Future<AccountProfile?> getProfile() async => profile;

  @override
  Future<void> logout() async => profile = null;

  @override
  Future<AccountSettings> getSettings() async => const AccountSettings(
    username: 'noe',
    email: 'noe@example.com',
    fullName: 'Noe Andrew',
    initials: 'NA',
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

  @override
  Future<AccountProfile> register({
    required String username,
    required String email,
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

const _placeholder = 'kerjain guys -noe';
const _active = Color(0xFF005A32);
const _inactive = Color(0xFF6B7280);

final _navbar = find.byKey(const ValueKey('repair_navbar'));
Finder _tab(String name) => find.byKey(ValueKey('nav_$name'));
Finder _page(String name) => find.byKey(ValueKey('page_$name'));

Color? _labelColor(WidgetTester tester, String label) => tester
    .widget<Text>(find.descendant(of: _navbar, matching: find.text(label)))
    .style
    ?.color;

Future<void> _pumpApp(WidgetTester tester, AccountService service) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(400, 800);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MyApp(accountService: service));
  await tester.pumpAndSettle();
}

Future<void> _open(WidgetTester tester, String name) async {
  await tester.tap(_tab(name));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('The main page has the web navbar at the bottom, Home first', (
    tester,
  ) async {
    await _pumpApp(tester, _SignedIn());

    expect(_navbar, findsOneWidget);
    // Navbar menempel di bawah layar, seperti .repair-navbar pada mobile.
    expect(tester.getBottomLeft(_navbar).dy, 800);
    for (final label in ['Home', 'Cart', 'Posts', 'Settings']) {
      expect(
        find.descendant(of: _navbar, matching: find.text(label)),
        findsOneWidget,
        reason: label,
      );
    }

    expect(_page('home'), findsOneWidget);
    expect(find.text(_placeholder), findsOneWidget);
    expect(_labelColor(tester, 'Home'), _active);
    expect(_labelColor(tester, 'Cart'), _inactive);
    expect(
      tester.getSemantics(_tab('home')),
      isSemantics(isSelected: true, isButton: true),
    );
    // Akun kini dibuka dari tab Settings, bukan tombol mengambang.
    expect(find.byKey(const ValueKey('account_entry')), findsNothing);
  });

  testWidgets('Cart and Posts are placeholders for the other modules', (
    tester,
  ) async {
    await _pumpApp(tester, _SignedIn());

    for (final name in ['cart', 'posts']) {
      await _open(tester, name);
      expect(_page(name), findsOneWidget, reason: name);
      expect(_page('home'), findsNothing, reason: name);
      expect(find.text(_placeholder), findsOneWidget, reason: name);
      expect(
        tester.getSemantics(_tab(name)),
        isSemantics(isSelected: true),
        reason: name,
      );
    }
    expect(_labelColor(tester, 'Posts'), _active);
    expect(_labelColor(tester, 'Home'), _inactive);

    await _open(tester, 'home');
    expect(_page('home'), findsOneWidget);
  });

  testWidgets('Settings shows Profil & Pengaturan above the navbar', (
    tester,
  ) async {
    await _pumpApp(tester, _SignedIn());
    await _open(tester, 'settings');

    expect(find.text('Profil & Pengaturan'), findsOneWidget);
    expect(find.text('Noe Andrew'), findsOneWidget);
    expect(find.text(_placeholder), findsNothing);
    expect(_navbar, findsOneWidget);
    expect(_labelColor(tester, 'Settings'), _active);
  });

  testWidgets('Logging out from Settings leaves the navbar for Login', (
    tester,
  ) async {
    await _pumpApp(tester, _SignedIn());
    await _open(tester, 'settings');

    final logout = find.byKey(const ValueKey('account_logout'));
    await tester.ensureVisible(logout);
    await tester.pumpAndSettle();
    await tester.tap(logout);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('login_username')), findsOneWidget);
    expect(_navbar, findsNothing);
  });
}
