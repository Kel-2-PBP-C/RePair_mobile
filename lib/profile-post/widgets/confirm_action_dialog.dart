import 'package:material_ui/material_ui.dart';

import '../theme/profile_post_theme.dart';

/// Displays a confirmation modal matching the Figma Confirmation Modal card.
Future<bool> showConfirmActionDialog(
  BuildContext context, {
  required String title,
  required String message,
  String cancelLabel = 'Batal',
  String confirmLabel = 'Hapus',
  bool isDestructive = true,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return ConfirmActionDialog(
        title: title,
        message: message,
        cancelLabel: cancelLabel,
        confirmLabel: confirmLabel,
        isDestructive: isDestructive,
        onCancel: () => Navigator.of(dialogContext).pop(false),
        onConfirm: () => Navigator.of(dialogContext).pop(true),
      );
    },
  );
  return result ?? false;
}

class ConfirmActionDialog extends StatelessWidget {
  const ConfirmActionDialog({
    super.key,
    required this.title,
    required this.message,
    required this.cancelLabel,
    required this.confirmLabel,
    required this.isDestructive,
    required this.onCancel,
    required this.onConfirm,
  });

  final String title;
  final String message;
  final String cancelLabel;
  final String confirmLabel;
  final bool isDestructive;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: ProfilePostColors.surfaceOf(context),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: ProfilePostColors.textPrimaryOf(context),
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                message,
                style: TextStyle(
                  color: ProfilePostColors.mutedTextOf(context),
                  fontSize: 12.5,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (isDestructive)
                    FilledButton(
                      key: const ValueKey('confirm_dialog_cancel'),
                      style: ProfilePostStyles.primaryButton(context: context),
                      onPressed: onCancel,
                      child: Text(cancelLabel),
                    )
                  else
                    OutlinedButton(
                      key: const ValueKey('confirm_dialog_cancel'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: ProfilePostColors.textBodyOf(context),
                        side: BorderSide(
                          color: ProfilePostColors.borderOf(context),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 11,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: onCancel,
                      child: Text(cancelLabel),
                    ),
                  const SizedBox(width: 10),
                  FilledButton(
                    key: const ValueKey('confirm_dialog_submit'),
                    style: isDestructive
                        ? ProfilePostStyles.dangerButton(context: context)
                        : ProfilePostStyles.primaryButton(context: context),
                    onPressed: onConfirm,
                    child: Text(confirmLabel),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
