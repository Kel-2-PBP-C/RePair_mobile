import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/accounts/widgets/brand.dart';
import 'package:repair_mobile/shared/repair_navbar.dart';

/// The signed-in app: one page per navbar tab, with the shared navbar below.
///
/// Home, Cart and Posts belong to the other modules; until they plug their
/// pages in here, each tab shows a small placeholder.
class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.settings});

  /// Profil & Settings from the accounts module.
  final Widget settings;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  RepairTab _tab = RepairTab.home;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: switch (_tab) {
        RepairTab.settings => widget.settings,
        _ => _PlaceholderPage(key: ValueKey('page_${_tab.name}')),
      },
      bottomNavigationBar: RepairNavbar(
        key: const ValueKey('repair_navbar'),
        current: _tab,
        onSelect: (tab) => setState(() => _tab = tab),
      ),
    );
  }
}

class _PlaceholderPage extends StatelessWidget {
  const _PlaceholderPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        'kerjain guys -noe',
        style: Brand.text(12, FontWeight.w500, color: const Color(0xFF9CA3AF)),
      ),
    );
  }
}
