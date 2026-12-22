import 'package:flutter/material.dart' as material;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/accounts/models/account_profile.dart';
import 'package:repair_mobile/accounts/models/account_settings.dart';
import 'package:repair_mobile/accounts/services/account_api_service.dart';
import 'package:repair_mobile/accounts/services/settings_service.dart';
import 'package:repair_mobile/barter/barter_page.dart';
import 'package:repair_mobile/cart/models/cart_item.dart';
import 'package:repair_mobile/cart/screens/cart_page.dart';
import 'package:repair_mobile/cart/services/cart_store.dart';
import 'package:repair_mobile/main.dart';
import 'package:repair_mobile/profile-post/models/profile_post_models.dart';
import 'package:repair_mobile/profile-post/post_page.dart';
import 'package:repair_mobile/profile-post/services/demo_profile_post_repository.dart';
import 'package:repair_mobile/profile-post/theme/profile_post_theme.dart';
import 'package:repair_mobile/profile-post/widgets/profile_banner.dart';
import 'package:repair_mobile/profile-post/widgets/repair_bottom_navbar.dart';
import 'package:repair_mobile/shared/repair_header_bar.dart';
import 'package:repair_mobile/shared/repair_theme.dart';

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

    // Keranjang bebas dummy data & tombol Tambah Demo.
    expect(find.text('Tambah Demo'), findsNothing);
    expect(find.text('Keranjang Saya'), findsOneWidget);
    expect(find.text('Keranjang Masih Kosong'), findsOneWidget);

    await tester.tap(find.text('Favorit').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Semua'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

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

  testWidgets(
    'MainShell shows unified rounded header without back button on all tabs',
    (tester) async {
      await _pumpApp(tester, _SignedIn());

      for (final tab in ['home', 'cart', 'settings', 'posts']) {
        if (tab != 'home') await _open(tester, tab);
        final header = find.byKey(const ValueKey('repair_header_bar'));
        expect(header, findsOneWidget, reason: tab);
        final widget = tester.widget<RepairHeaderBar>(header);
        expect(widget.showBackButton, isFalse, reason: tab);
        expect(widget.roundedBottom, isTrue, reason: tab);
        expect(
          find.descendant(
            of: header,
            matching: find.byIcon(Icons.arrow_back_ios_new_rounded),
          ),
          findsNothing,
          reason: tab,
        );
        expect(find.byType(material.AppBar), findsNothing, reason: tab);
        expect(find.byType(AppBar), findsNothing, reason: tab);
      }
    },
  );

  testWidgets(
    'Theme toggle switches between Light and Emerald Pine dark mode',
    (tester) async {
      await _pumpApp(tester, _SignedIn());

      final toggle = find.byKey(const ValueKey('theme_mode_toggle'));
      expect(toggle, findsOneWidget);

      await tester.tap(toggle);
      await tester.pumpAndSettle();

      expect(
        tester.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor,
        RepairPalette.darkScaffold,
      );

      await _open(tester, 'posts');
      // Posts memakai navbar bersama, yang ikut gelap.
      expect(
        tester
            .widget<DecoratedBox>(
              find
                  .descendant(of: _navbar, matching: find.byType(DecoratedBox))
                  .first,
            )
            .decoration,
        isA<BoxDecoration>().having(
          (d) => d.color,
          'dark navbar surface',
          RepairPalette.darkSurface,
        ),
      );

      await _open(tester, 'settings');
      expect(
        tester
            .widget<Scaffold>(find.byKey(const ValueKey('settings_page')))
            .backgroundColor,
        RepairPalette.darkScaffold,
      );

      await tester.tap(toggle);
      await tester.pumpAndSettle();

      // Terang: latar abu-abu muda Profile Post.
      expect(
        tester
            .widget<Scaffold>(find.byKey(const ValueKey('settings_page')))
            .backgroundColor,
        ProfilePostColors.pageBackground,
      );
    },
  );

  testWidgets(
    'Tab pages extend behind RepairHeaderBar without clipping content',
    (tester) async {
      await _pumpApp(tester, _SignedIn());

      final header = find.byKey(const ValueKey('repair_header_bar'));
      final headerRect = tester.getRect(header);
      expect(headerRect.top, 0.0);
      expect(headerRect.bottom, RepairHeaderBar.barHeight);

      expect(
        tester.getRect(find.byType(TextField)).top,
        greaterThanOrEqualTo(headerRect.bottom),
      );

      await _open(tester, 'posts');

      final bannerRect = tester.getRect(find.byType(ProfileBanner));
      expect(bannerRect.top, 0.0);

      final avatarRect = tester.getRect(
        find.descendant(
          of: find.byType(ProfileBanner),
          matching: find.byType(CircleAvatar),
        ),
      );
      expect(avatarRect.top, greaterThanOrEqualTo(headerRect.bottom));

      await _open(tester, 'cart');
      expect(
        tester.getRect(find.text('Keranjang Saya')).top,
        greaterThanOrEqualTo(headerRect.bottom),
      );

      // Banner hijau Profil & Pengaturan juga naik ke balik header, seperti Posts.
      await _open(tester, 'settings');
      final settingsBanner = find.byKey(const ValueKey('settings_banner'));
      expect(tester.getRect(settingsBanner).top, 0.0);
      expect(
        tester
            .getRect(
              find.descendant(
                of: settingsBanner,
                matching: find.byType(CircleAvatar),
              ),
            )
            .top,
        greaterThanOrEqualTo(headerRect.bottom),
      );
      expect(
        tester.getRect(find.text('Profil & Pengaturan')).top,
        greaterThanOrEqualTo(headerRect.bottom),
      );
    },
  );

  testWidgets(
    'RepairHeaderBar respects mobile status bar inset inside MainShell',
    (tester) async {
      tester.view.padding = const FakeViewPadding(top: 24);
      tester.view.viewPadding = const FakeViewPadding(top: 24);
      await _pumpApp(tester, _SignedIn());
      await _open(tester, 'posts');

      final headerRect = tester.getRect(
        find.byKey(const ValueKey('repair_header_bar')),
      );
      expect(headerRect.top, 0.0);
      expect(headerRect.bottom, 24.0 + RepairHeaderBar.barHeight);
      expect(tester.getRect(find.byType(ProfileBanner)).top, 0.0);
      expect(
        tester
            .getRect(
              find.descendant(
                of: find.byType(ProfileBanner),
                matching: find.byType(CircleAvatar),
              ),
            )
            .top,
        greaterThanOrEqualTo(headerRect.bottom),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'MainShell isolates CartStore between signed-in sessions on logout/login',
    (tester) async {
      final service = _ReSignInSignedIn();
      await _pumpApp(tester, service);

      final barterPage = tester.widget<BarterPage>(find.byType(BarterPage));
      final firstStore = barterPage.cartStore;
      expect(firstStore, isNotNull);
      expect(identical(firstStore, cartStore), isFalse);

      firstStore!.addItem(
        const CartItem(
          id: 'session-item-1',
          ownerId: 'seller',
          name: 'Sepeda Lipat',
          description: 'Mulus',
          category: 'Hobi',
          location: 'Depok',
          condition: 'Bekas - Layak Pakai',
          status: 'Tersedia',
        ),
      );

      await _open(tester, 'cart');
      expect(find.text('Sepeda Lipat'), findsOneWidget);
      expect(cartStore.items, isEmpty);

      await _open(tester, 'settings');
      final logout = find.byKey(const ValueKey('account_logout'));
      await tester.ensureVisible(logout);
      await tester.pumpAndSettle();
      await tester.tap(logout);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('login_username')),
        'budi',
      );
      await tester.enterText(
        find.byKey(const ValueKey('login_password')),
        'Rahasia-2026',
      );
      final submit = find.byKey(const ValueKey('login_submit'));
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.pumpAndSettle();

      await _open(tester, 'cart');
      expect(find.text('Sepeda Lipat'), findsNothing);
      expect(find.text('Keranjang Masih Kosong'), findsOneWidget);
    },
  );
}

class _ReSignInSignedIn extends _SignedIn {
  @override
  Future<AccountProfile> login({
    required String username,
    required String password,
  }) async {
    profile = AccountProfile(
      username: username,
      email: '$username@example.com',
      fullName: username,
      domicile: 'Kota Depok, Jawa Barat',
      socialContact: '@$username',
      isComplete: true,
    );
    return profile!;
  }
}
