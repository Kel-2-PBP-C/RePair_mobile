import 'package:material_ui/material_ui.dart';

import '../theme/profile_post_theme.dart';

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
    return Container(
      decoration: BoxDecoration(
        color: ProfilePostColors.white,
        border: const Border(
          top: BorderSide(color: ProfilePostColors.borderLight),
        ),
        boxShadow: [
          BoxShadow(
            color: ProfilePostColors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: RepairNavTab.values.map((tab) {
              final isActive = tab == activeTab;
              final tintColor = isActive
                  ? ProfilePostColors.brandGreen
                  : const Color(0xFF6B7280);

              return Expanded(
                child: InkWell(
                  key: ValueKey('nav_tab_${tab.name}'),
                  onTap: () => onSelectTab(tab),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        width: 52,
                        height: 30,
                        decoration: BoxDecoration(
                          color: isActive
                              ? ProfilePostColors.brandGreenSoft
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Center(
                          child: Image.asset(
                            tab.assetPath,
                            width: 20,
                            height: 20,
                            color: tintColor,
                            errorBuilder: (context, error, stackTrace) {
                              return Icon(
                                _fallbackIcon(tab),
                                size: 20,
                                color: tintColor,
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        tab.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight:
                              isActive ? FontWeight.w700 : FontWeight.w500,
                          color: tintColor,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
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
