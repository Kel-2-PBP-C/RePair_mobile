import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/shared/repair_theme.dart';

OverlayEntry? _activeToastEntry;
int _nextToastId = 0;

/// Displays a swipeable floating Re&Pair toast card anchored near the bottom
/// edge of the screen so notifications never cover top navigation or block
/// impatient users.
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

  final toastId = ++_nextToastId;
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _RepairToastOverlay(
      toastId: toastId,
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
    required this.toastId,
    required this.message,
    required this.isError,
    required this.duration,
    required this.onDismissed,
  });

  final int toastId;
  final String message;
  final bool isError;
  final Duration duration;
  final VoidCallback onDismissed;

  @override
  State<_RepairToastOverlay> createState() => _RepairToastOverlayState();
}

class _RepairToastOverlayState extends State<_RepairToastOverlay> {
  Timer? _timer;
  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.duration, _dismissNow);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _dismissNow() {
    if (_dismissed) return;
    _dismissed = true;
    _timer?.cancel();
    widget.onDismissed();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final bottomOffset = media.viewInsets.bottom + media.padding.bottom + 16;

    return Positioned(
      bottom: bottomOffset,
      left: 16,
      right: 16,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Material(
            color: Colors.transparent,
            child: Dismissible(
              key: ValueKey('repair_toast_down_${widget.toastId}'),
              direction: DismissDirection.down,
              onDismissed: (_) => _dismissNow(),
              child: Dismissible(
                key: ValueKey('repair_toast_horizontal_${widget.toastId}'),
                direction: DismissDirection.horizontal,
                onDismissed: (_) => _dismissNow(),
                child: RepairToastCard(
                  message: widget.message,
                  isError: widget.isError,
                  onClose: _dismissNow,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// High-contrast floating card for Re&Pair toast notifications.
///
/// Renders white with an emerald/red stripe in light mode and elevated
/// Emerald Pine dark surfaces in dark mode so contrast remains sharp.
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
    final isDark = RepairPalette.isDark(context);
    final accentColor = isError
        ? RepairPalette.dangerText(context)
        : RepairPalette.brandGreen(context);
    final badgeColor = isError
        ? RepairPalette.dangerSoft(context)
        : (isDark ? const Color(0xFF1E442F) : const Color(0xFFB5DFB9));
    final cardBg = isDark
        ? RepairPalette.darkSurfaceElevated
        : RepairPalette.lightSurface;
    final cardBorder = isDark
        ? accentColor.withValues(alpha: 0.45)
        : RepairPalette.lightBorder;
    final iconData = isError ? Icons.close_rounded : Icons.check_rounded;

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: cardBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.48 : 0.12),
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
                    color: RepairPalette.textPrimary(context),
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
                    color: isDark ? accentColor : Colors.white,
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
