import 'package:flutter/material.dart' as material;
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/barter/barter_api_service.dart';
import 'package:repair_mobile/barter/barter_page.dart';
import 'package:repair_mobile/cart/screens/cart_page.dart';
import 'package:repair_mobile/cart/services/cart_store.dart';
import 'package:repair_mobile/profile-post/post_page.dart';
import 'package:repair_mobile/profile-post/services/http_profile_post_repository.dart';
import 'package:repair_mobile/profile-post/services/profile_post_repository.dart';
import 'package:repair_mobile/shared/repair_header_bar.dart';
import 'package:repair_mobile/shared/repair_navbar.dart';
import 'package:repair_mobile/shared/repair_theme.dart';

/// The signed-in app: one unified top header, one page per tab, and a bottom
/// navbar matching the web build.
class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    required this.settings,
    required this.postRepository,
    this.barterBaseUrl,
    this.barterAuthProvider,
    this.barterClient,
  });

  /// Profil & Pengaturan from the accounts module.
  final Widget settings;

  /// Profile Post data, sent with the signed-in session.
  final ProfilePostRepository postRepository;

  /// Base URL backend untuk Home (`BarterPage`).
  final String? barterBaseUrl;

  /// Penyedia sesi login untuk Home (`BarterPage`).
  final BarterAuthProvider? barterAuthProvider;

  /// HTTP client bersama sesi login untuk Home (`BarterPage`).
  final http.Client? barterClient;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final CartStore _cartStore = CartStore(currentUserId: '');
  RepairTab _tab = RepairTab.home;

  @override
  void dispose() {
    _cartStore.dispose();
    super.dispose();
  }

  void _select(RepairTab tab) => setState(() => _tab = tab);

  @override
  Widget build(BuildContext context) {
    final postRepository = widget.postRepository;
    final httpRepo = postRepository is HttpProfilePostRepository
        ? postRepository
        : null;
    final page = switch (_tab) {
      RepairTab.home => _MaterialModule(
        child: BarterPage(
          showAppBar: false,
          baseUrl: widget.barterBaseUrl,
          authProvider: widget.barterAuthProvider,
          client: widget.barterClient,
          postRepository: widget.postRepository,
          cartStore: _cartStore,
        ),
      ),
      RepairTab.cart => _MaterialModule(
        child: CartPage(
          store: _cartStore,
          showAppBar: false,
          postRepository: widget.postRepository,
          baseUrl: httpRepo?.baseUrl,
          client: httpRepo?.sessionClient,
        ),
      ),
      // Header dan navbar bersama digambar di bawah untuk semua tab, termasuk
      // Posts, agar ukuran dan jarak tabnya sama; tombol "Buka Pengaturan Akun"
      // Profile Post pindah tab di sini.
      RepairTab.posts => PostPage(
        repository: widget.postRepository,
        showHeaderBar: false,
        showNavBar: false,
        onNavTabSelected: (tab) => _select(RepairTab.values.byName(tab.name)),
      ),
      RepairTab.settings => widget.settings,
    };

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: RepairPalette.scaffoldBg(context),
      appBar: const RepairHeaderBar(
        key: ValueKey('repair_header_bar'),
        showBackButton: false,
        roundedBottom: true,
      ),
      body: KeyedSubtree(key: ValueKey('page_${_tab.name}'), child: page),
      bottomNavigationBar: RepairNavbar(
        key: const ValueKey('repair_navbar'),
        current: _tab,
        onSelect: _select,
      ),
    );
  }
}

/// Shared Material theme helper so `package:flutter/material` screens match the
/// active Light / Emerald Pine Dark theme everywhere, including pushed routes.
abstract final class RepairMaterialBridge {
  static material.ThemeData themeData({required bool isDark}) {
    if (isDark) {
      return material.ThemeData(
        useMaterial3: true,
        brightness: material.Brightness.dark,
        fontFamily: RepairAppTheme.fontFamily,
        colorScheme: material.ColorScheme.fromSeed(
          seedColor: RepairPalette.darkAccentGreen,
          brightness: material.Brightness.dark,
          primary: RepairPalette.darkAccentGreen,
          onPrimary: const material.Color(0xFF081B10),
          surface: RepairPalette.darkSurface,
          onSurface: RepairPalette.darkTextPrimary,
          surfaceContainerHighest: RepairPalette.darkInputFill,
        ),
        scaffoldBackgroundColor: RepairPalette.darkScaffold,
        cardTheme: material.CardThemeData(
          color: RepairPalette.darkSurface,
          surfaceTintColor: material.Colors.transparent,
          shape: material.RoundedRectangleBorder(
            borderRadius: material.BorderRadius.circular(16),
          ),
        ),
        dialogTheme: const material.DialogThemeData(
          backgroundColor: RepairPalette.darkSurface,
          surfaceTintColor: material.Colors.transparent,
        ),
        bottomSheetTheme: const material.BottomSheetThemeData(
          backgroundColor: RepairPalette.darkSurface,
          surfaceTintColor: material.Colors.transparent,
        ),
        floatingActionButtonTheme: const material.FloatingActionButtonThemeData(
          backgroundColor: RepairPalette.darkBrandFill,
          foregroundColor: material.Colors.white,
        ),
      );
    }
    return material.ThemeData(
      useMaterial3: true,
      fontFamily: RepairAppTheme.fontFamily,
      colorScheme: material.ColorScheme.fromSeed(
        seedColor: RepairPalette.lightBrandGreen,
        primary: RepairPalette.lightBrandGreen,
        surface: RepairPalette.lightScaffold,
      ),
      scaffoldBackgroundColor: RepairPalette.lightScaffold,
    );
  }
}

/// Barter and Keranjang are built with `package:flutter/material`, so they get
/// a matching light/dark Material theme and a ScaffoldMessenger for SnackBars.
class _MaterialModule extends StatelessWidget {
  const _MaterialModule({required this.child});

  final Widget child;

  static final _lightTheme = RepairMaterialBridge.themeData(isDark: false);
  static final _darkTheme = RepairMaterialBridge.themeData(isDark: true);

  @override
  Widget build(BuildContext context) {
    final isDark = RepairPalette.isDark(context);
    return material.Theme(
      data: isDark ? _darkTheme : _lightTheme,
      child: material.ScaffoldMessenger(child: child),
    );
  }
}
