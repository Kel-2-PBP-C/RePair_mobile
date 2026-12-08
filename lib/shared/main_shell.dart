import 'package:flutter/material.dart' as material;
import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/barter/barter_page.dart';
import 'package:repair_mobile/cart/screens/cart_page.dart';
import 'package:repair_mobile/profile-post/post_page.dart';
import 'package:repair_mobile/profile-post/services/profile_post_repository.dart';
import 'package:repair_mobile/shared/repair_header_bar.dart';
import 'package:repair_mobile/shared/repair_navbar.dart';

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
      backgroundColor: const Color(0xFFF5F6F5),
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

/// Barter and Keranjang are built with `package:flutter/material`, so they get
/// that package's theme (the app's purple seed) and a ScaffoldMessenger for
/// their SnackBars.
class _MaterialModule extends StatelessWidget {
  const _MaterialModule({required this.child});

  final Widget child;

  static final _theme = material.ThemeData(
    colorScheme: material.ColorScheme.fromSeed(
      seedColor: material.Colors.deepPurple,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return material.Theme(
      data: _theme,
      child: material.ScaffoldMessenger(child: child),
    );
  }
}
