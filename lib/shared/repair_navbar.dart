import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/accounts/widgets/brand.dart';
import 'package:repair_mobile/shared/repair_theme.dart';

/// The four pages of the shared navbar, in the web's order
/// (`core/context_processors.py`).
enum RepairTab {
  home('Home', 'assets/images/nav_home.png'),
  cart('Cart', 'assets/images/nav_cart.png'),
  posts('Posts', 'assets/images/nav_posts.png'),
  settings('Settings', 'assets/images/nav_settings.png');

  const RepairTab(this.label, this.icon);

  final String label;

  /// The same PNG the web masks with the text colour.
  final String icon;
}

/// The web's mobile `.repair-navbar`: a bottom tab bar shared by all modules.
class RepairNavbar extends StatelessWidget {
  const RepairNavbar({
    super.key,
    required this.current,
    required this.onSelect,
  });

  final RepairTab current;
  final ValueChanged<RepairTab> onSelect;

  @override
  Widget build(BuildContext context) {
    final isDark = RepairPalette.isDark(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: RepairPalette.surface(context),
        border: Border(top: BorderSide(color: RepairPalette.border(context))),
        // box-shadow: 0 -8px 24px -14px rgb(17 24 39 / 22%)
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
            // Tiap tab `flex: 1` dengan max-width 112px, jadi menu paling lebar 4 × 112.
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 8 + RepairTab.values.length * 112.0,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  children: [
                    for (final tab in RepairTab.values)
                      Expanded(
                        child: _NavItem(
                          tab: tab,
                          active: tab == current,
                          onTap: () => onSelect(tab),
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

class _NavItem extends StatefulWidget {
  const _NavItem({
    required this.tab,
    required this.active,
    required this.onTap,
  });

  final RepairTab tab;
  final bool active;
  final VoidCallback onTap;

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = RepairPalette.isDark(context);
    final color = widget.active
        ? RepairPalette.brandGreen(context)
        : RepairPalette.textMuted(context);
    // Pill terisi untuk halaman aktif dan saat ditekan.
    final pill = widget.active
        ? RepairPalette.brandGreenSoft(context)
        : _pressed
        ? (isDark ? const Color(0xFF25352C) : const Color(0xFFE5E7EB))
        : Colors.transparent;

    return Semantics(
      key: ValueKey('nav_${widget.tab.name}'),
      button: true,
      selected: widget.active,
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
                  color: pill,
                  borderRadius: BorderRadius.circular(15),
                ),
                alignment: Alignment.center,
                child: Image.asset(
                  widget.tab.icon,
                  width: 22,
                  height: 22,
                  color: color,
                  colorBlendMode: BlendMode.srcIn,
                  excludeFromSemantics: true,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                widget.tab.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Brand.text(
                  11,
                  FontWeight.w600,
                  color: color,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
