import 'package:material_ui/material_ui.dart';

import 'repair_theme.dart';

/// Shared rounded top header bar featuring the RePair logo and optional
/// back navigation / theme toggle.
class RepairHeaderBar extends StatelessWidget implements PreferredSizeWidget {
  const RepairHeaderBar({
    super.key,
    this.showBackButton = false,
    this.onBack,
    this.roundedBottom = false,
    this.trailing,
    this.showThemeToggle = true,
  });

  /// Fixed toolbar content height below the system status bar.
  static const double barHeight = 52.0;

  @override
  Size get preferredSize => const Size.fromHeight(barHeight);

  final bool showBackButton;
  final VoidCallback? onBack;
  final bool roundedBottom;
  final Widget? trailing;
  final bool showThemeToggle;

  @override
  Widget build(BuildContext context) {
    final isDark = RepairPalette.isDark(context);
    final themeController = RepairThemeScope.maybeOf(context);
    final effectiveTrailing = trailing ??
        (showThemeToggle && themeController != null
            ? _ThemeToggleButton(
                isDark: isDark,
                onPressed: themeController.toggle,
              )
            : null);

    return Container(
      decoration: BoxDecoration(
        color: RepairPalette.surface(context),
        borderRadius: roundedBottom
            ? const BorderRadius.vertical(bottom: Radius.circular(20))
            : null,
        boxShadow: roundedBottom
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
                  blurRadius: isDark ? 12 : 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: SafeArea(
        bottom: false,
        child: Container(
          height: barHeight,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          child: Row(
            children: [
              if (showBackButton) ...[
                IconButton(
                  tooltip: 'Kembali',
                  onPressed: onBack ?? () => Navigator.maybePop(context),
                  icon: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 18,
                    color: RepairPalette.brandGreen(context),
                  ),
                ),
                const SizedBox(width: 2),
              ],
              const RepairBrandLogo(height: 30),
              const Spacer(),
              ?effectiveTrailing,
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemeToggleButton extends StatelessWidget {
  const _ThemeToggleButton({
    required this.isDark,
    required this.onPressed,
  });

  final bool isDark;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: isDark ? 'Mode Terang' : 'Mode Gelap',
      child: Material(
        color: RepairPalette.inputFill(context),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: RepairPalette.border(context)),
        ),
        child: InkWell(
          key: const ValueKey('theme_mode_toggle'),
          onTap: onPressed,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                  size: 17,
                  color: RepairPalette.brandGreen(context),
                ),
                const SizedBox(width: 5),
                Text(
                  isDark ? 'Light' : 'Dark',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: RepairPalette.textPrimary(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
