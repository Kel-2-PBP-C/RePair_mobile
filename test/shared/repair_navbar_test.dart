import 'package:flutter/material.dart' as material;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/accounts/models/account_profile.dart';
import 'package:repair_mobile/accounts/models/account_settings.dart';
import 'package:repair_mobile/accounts/services/account_api_service.dart';
import 'package:repair_mobile/accounts/services/settings_service.dart';
import 'package:repair_mobile/barter/barter_page.dart';
import 'package:repair_mobile/cart/screens/cart_page.dart';
import 'package:repair_mobile/main.dart';
import 'package:repair_mobile/profile-post/models/profile_post_models.dart';
import 'package:repair_mobile/profile-post/post_page.dart';
import 'package:repair_mobile/profile-post/services/demo_profile_post_repository.dart';
import 'package:repair_mobile/profile-post/widgets/repair_bottom_navbar.dart';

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
  await tester.pumpWidget(
    MyApp(
      accountService: service,
      // Data Posts lokal milik modul profile-post, bukan server sungguhan.
      postRepository: DemoProfilePostRepository(
        userSummary: const ProfileUserSummary(
          displayName: 'Akun Uji Posts',
          defaultLocationCode: '3276',
          defaultLocationLabel: 'Kota Depok, Jawa Barat',
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _postsNav(String name) => find.byKey(ValueKey('nav_tab_$name'));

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

    // Home menampilkan halaman Barter dari modul barter.
    expect(_page('home'), findsOneWidget);
    expect(find.byType(BarterPage), findsOneWidget);
    expect(find.text(_placeholder), findsNothing);
    expect(_labelColor(tester, 'Home'), _active);
    expect(_labelColor(tester, 'Cart'), _inactive);
    expect(
      tester.getSemantics(_tab('home')),
      isSemantics(isSelected: true, isButton: true),
    );
    // Akun kini dibuka dari tab Settings, bukan tombol mengambang.
    expect(find.byKey(const ValueKey('account_entry')), findsNothing);
  });

  testWidgets('Cart shows the Keranjang page above the navbar', (tester) async {
    await _pumpApp(tester, _SignedIn());
    await _open(tester, 'cart');

    expect(_page('cart'), findsOneWidget);
    expect(find.byType(CartPage), findsOneWidget);
    expect(find.text(_placeholder), findsNothing);
    expect(_navbar, findsOneWidget);
    expect(_labelColor(tester, 'Cart'), _active);
    expect(tester.getSemantics(_tab('cart')), isSemantics(isSelected: true));

    // Keranjang memakai flutter/material: lembar pilihan dan SnackBar-nya
    // tetap berjalan di dalam aplikasi.
    await tester.tap(find.text('Tambah Demo'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih Barang Demo'), findsOneWidget);
    await tester.tap(find.byType(material.ListTile).first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(material.SnackBar), findsOneWidget);

    await _open(tester, 'home');
    expect(find.byType(BarterPage), findsOneWidget);
  });

  testWidgets('Posts shows Profile Post above the same navbar as other tabs', (
    tester,
  ) async {
    await _pumpApp(tester, _SignedIn());
    final homeNavbar = tester.getRect(_navbar);
    final homeTab = tester.getRect(_tab('home'));
    await _open(tester, 'posts');

    expect(_page('posts'), findsOneWidget);
    expect(find.byType(PostPage), findsOneWidget);
    // Data Posts datang dari repository yang diberikan aplikasi.
    expect(find.text('Akun Uji Posts'), findsWidgets);
    // Satu navbar bersama, dengan ukuran dan jarak tab yang sama.
    expect(_navbar, findsOneWidget);
    expect(find.byType(RepairBottomNavBar), findsNothing);
    expect(_postsNav('home'), findsNothing);
    expect(tester.getRect(_navbar), homeNavbar);
    expect(tester.getRect(_tab('home')), homeTab);
    expect(_labelColor(tester, 'Posts'), _active);

    for (final (tab, page) in [
      ('cart', find.byType(CartPage)),
      ('settings', find.text('Profil & Pengaturan')),
      ('home', find.byType(BarterPage)),
    ]) {
      await _open(tester, tab);
      expect(page, findsOneWidget, reason: tab);
      expect(find.byType(PostPage), findsNothing, reason: tab);
      expect(tester.getRect(_navbar), homeNavbar, reason: tab);
      await _open(tester, 'posts');
      expect(find.byType(PostPage), findsOneWidget, reason: tab);
    }
  });

  testWidgets('Profile Post on its own still shows its navbar', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PostPage(
          repository: DemoProfilePostRepository(),
          onNavTabSelected: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(RepairBottomNavBar), findsOneWidget);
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
