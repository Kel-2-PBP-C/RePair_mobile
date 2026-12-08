import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/shared/repair_theme.dart';

enum RepairNavTab {
  home('Home', 'assets/images/nav_home.png'),
  cart('Cart', 'assets/images/nav_cart.png'),
  posts('Posts', 'assets/images/nav_posts.png'),
  settings('Settings', 'assets/images/nav_settings.png');

  const RepairNavTab(this.label, this.assetPath);

  final String label;
  final String assetPath;
}

/// 4-tab mobile bottom navbar matching the web build (`core/context_processors.py`).
class RepairBottomNavBar extends StatelessWidget {
  const RepairBottomNavBar({
    super.key,
    required this.activeTab,
    required this.onSelectTab,
  });

  final RepairNavTab activeTab;
  final ValueChanged<RepairNavTab> onSelectTab;

  @override
  Widget build(BuildContext context) {
    final isDark = RepairPalette.isDark(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: RepairPalette.surface(context),
        border: Border(
          top: BorderSide(color: RepairPalette.border(context)),
        ),
        boxShadow: [
          BoxShadow(
            color: isDark ? const Color(0x66000000) : const Color(0x38111827),
            offset: const Offset(0, -8),
            blurRadius: 24,
            spreadRadius: -14,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Center(
            // Match RepairNavbar: cap 4 tabs at 4 x 112px (+ 8px padding) on wide viewports.
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 8 + RepairNavTab.values.length * 112.0,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  children: [
                    for (final tab in RepairNavTab.values)
                      Expanded(
                        child: _NavTabItem(
                          tab: tab,
                          isActive: tab == activeTab,
                          onTap: () => onSelectTab(tab),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTabItem extends StatefulWidget {
  const _NavTabItem({
    required this.tab,
    required this.isActive,
    required this.onTap,
  });

  final RepairNavTab tab;
  final bool isActive;
  final VoidCallback onTap;

  @override
  State<_NavTabItem> createState() => _NavTabItemState();
}

class _NavTabItemState extends State<_NavTabItem> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = RepairPalette.isDark(context);
    final tintColor = widget.isActive
        ? RepairPalette.brandGreen(context)
        : RepairPalette.textMuted(context);
    final pillColor = widget.isActive
        ? RepairPalette.brandGreenSoft(context)
        : _pressed
        ? (isDark ? const Color(0xFF25352C) : const Color(0xFFE5E7EB))
        : Colors.transparent;

    return Semantics(
      key: ValueKey('nav_tab_${widget.tab.name}'),
      button: true,
      selected: widget.isActive,
      label: widget.tab.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(2, 6, 2, 4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 56,
                height: 30,
                decoration: BoxDecoration(
                  color: pillColor,
                  borderRadius: BorderRadius.circular(15),
                ),
                alignment: Alignment.center,
                child: Image.asset(
                  widget.tab.assetPath,
                  width: 22,
                  height: 22,
                  color: tintColor,
                  colorBlendMode: BlendMode.srcIn,
                  excludeFromSemantics: true,
                  errorBuilder: (context, error, stackTrace) {
                    return Icon(
                      _fallbackIcon(widget.tab),
                      size: 22,
                      color: tintColor,
                    );
                  },
                ),
              ),
              const SizedBox(height: 2),
              Text(
                widget.tab.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  fontVariations: const [FontVariation.weight(600)],
                  color: tintColor,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _fallbackIcon(RepairNavTab tab) {
    return switch (tab) {
      RepairNavTab.home => Icons.home_rounded,
      RepairNavTab.cart => Icons.shopping_cart_outlined,
      RepairNavTab.posts => Icons.photo_library_outlined,
      RepairNavTab.settings => Icons.settings_outlined,
    };
  }
}
