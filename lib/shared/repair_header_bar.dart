import 'package:material_ui/material_ui.dart';

/// Shared rounded top header bar featuring the RePair logo and optional back
/// navigation.
class RepairHeaderBar extends StatelessWidget {
  const RepairHeaderBar({
    super.key,
    this.showBackButton = false,
    this.onBack,
    this.roundedBottom = false,
    this.trailing,
  });

  final bool showBackButton;
  final VoidCallback? onBack;
  final bool roundedBottom;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: roundedBottom
            ? const BorderRadius.vertical(bottom: Radius.circular(20))
            : null,
        boxShadow: roundedBottom
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              if (showBackButton) ...[
                IconButton(
                  tooltip: 'Kembali',
                  onPressed: onBack ?? () => Navigator.maybePop(context),
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 18,
                    color: Color(0xFF005A32),
                  ),
                ),
                const SizedBox(width: 2),
              ],
              Image.asset(
                'assets/images/repair_logo.png',
                height: 30,
                fit: BoxFit.contain,
                semanticLabel: 'RePair',
              ),
              const Spacer(),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}
