import 'package:flutter/material.dart' as material;
import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/barter/barter_page.dart';
import 'package:repair_mobile/cart/screens/cart_page.dart';
import 'package:repair_mobile/profile-post/post_page.dart';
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
  });

  /// Profil & Pengaturan from the accounts module.
  final Widget settings;

  /// Profile Post data, sent with the signed-in session.
  final ProfilePostRepository postRepository;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  RepairTab _tab = RepairTab.home;

  void _select(RepairTab tab) => setState(() => _tab = tab);

  @override
  Widget build(BuildContext context) {
    final page = switch (_tab) {
      RepairTab.home => const _MaterialModule(
        child: BarterPage(showAppBar: false),
      ),
      RepairTab.cart => const _MaterialModule(
        child: CartPage(showAppBar: false),
      ),
      // Navbar Profile Post memakai tab yang sama, jadi pindah tab di sini.
      RepairTab.posts => PostPage(
        repository: widget.postRepository,
        showHeaderBar: false,
        onNavTabSelected: (tab) => _select(RepairTab.values.byName(tab.name)),
      ),
      RepairTab.settings => widget.settings,
    };

    return Scaffold(
      backgroundColor: RepairPalette.scaffoldBg(context),
      body: Column(
        // Paint tab content before the header so the rounded header's drop
        // shadow renders cleanly above every tab without double top insets.
        verticalDirection: VerticalDirection.up,
        children: [
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeTop: true,
              child: KeyedSubtree(
                key: ValueKey('page_${_tab.name}'),
                child: page,
              ),
            ),
          ),
          const RepairHeaderBar(
            key: ValueKey('repair_header_bar'),
            showBackButton: false,
            roundedBottom: true,
          ),
        ],
      ),
      // Profile Post sudah menggambar navbar yang sama di halamannya sendiri.
      bottomNavigationBar: _tab == RepairTab.posts
          ? null
          : RepairNavbar(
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
