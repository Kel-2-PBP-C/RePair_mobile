import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/profile_post_theme.dart';

OverlayEntry? _activeToastEntry;

/// Displays a floating Re&Pair toast card matching the Figma notification spec.
void showRepairToast(
  BuildContext context, {
  required String message,
  bool isError = false,
  Duration duration = const Duration(seconds: 3),
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;

  _activeToastEntry?.remove();
  _activeToastEntry = null;

  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _RepairToastOverlay(
      message: message,
      isError: isError,
      duration: duration,
      onDismissed: () {
        if (_activeToastEntry == entry) {
          _activeToastEntry = null;
        }
        if (entry.mounted) {
          entry.remove();
        }
      },
    ),
  );
  _activeToastEntry = entry;
  overlay.insert(entry);
}

class _RepairToastOverlay extends StatefulWidget {
  const _RepairToastOverlay({
    required this.message,
    required this.isError,
    required this.duration,
    required this.onDismissed,
  });

  final String message;
  final bool isError;
  final Duration duration;
  final VoidCallback onDismissed;

  @override
  State<_RepairToastOverlay> createState() => _RepairToastOverlayState();
}

class _RepairToastOverlayState extends State<_RepairToastOverlay> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.duration, widget.onDismissed);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: MediaQuery.paddingOf(context).top + 16,
      left: 16,
      right: 16,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Material(
            color: Colors.transparent,
            child: RepairToastCard(
              message: widget.message,
              isError: widget.isError,
              onClose: () {
                _timer?.cancel();
                widget.onDismissed();
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Visual card for Re&Pair toast notifications (used directly in tests too).
class RepairToastCard extends StatelessWidget {
  const RepairToastCard({
    super.key,
    required this.message,
    this.isError = false,
    this.onClose,
  });

  final String message;
  final bool isError;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final isDark = ProfilePostColors.isDark(context);
    final accentColor = isError
        ? ProfilePostColors.dangerTextOf(context)
        : ProfilePostColors.brandGreenOf(context);
    final badgeColor = isError
        ? ProfilePostColors.dangerSoftOf(context)
        : ProfilePostColors.successBadgeBgOf(context);
    final iconData = isError ? Icons.close_rounded : Icons.check_rounded;

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: ProfilePostColors.surfaceOf(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: ProfilePostColors.borderOf(context)),
          boxShadow: [
            BoxShadow(
              color: ProfilePostColors.black.withValues(
                alpha: isDark ? 0.36 : 0.10,
              ),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: IntrinsicHeight(
          child: Row(
            children: [
              Container(
                width: 5,
                constraints: const BoxConstraints(minHeight: 34),
                decoration: BoxDecoration(
                  color: accentColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: ProfilePostColors.textPrimaryOf(context),
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              GestureDetector(
                onTap: onClose,
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: badgeColor,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    iconData,
                    color: isDark ? accentColor : ProfilePostColors.white,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
