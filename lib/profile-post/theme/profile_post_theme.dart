import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/shared/repair_theme.dart';

/// Design tokens for the Re&Pair Profile Post module.
///
/// Combines the shared base palette with the Emerald Pine dark-mode overrides
/// from [RepairPalette].
abstract final class ProfilePostColors {
  static const Color white = Color(0xFFFFFFFF);
  static const Color offWhite = Color(0xFFFCFFFE);
  static const Color inputFill = Color(0xFFEDEDED);
  static const Color black = Color(0xFF000000);
  static const Color dangerRed = Color(0xFFCF0000);
  static const Color dangerRedSoft = Color(0xFFF7D6D6);
  static const Color brandGreen = Color(0xFF005A32);
  static const Color brandGreenLight = Color(0xFF41AB5D);
  static const Color brandGreenSoft = Color(0xFFE6F3EB);
  static const Color successBadgeBg = Color(0xFFB5DFB9);
  static const Color mutedGrey = Color(0xFF8E8E8E);

  static const Color pageBackground = Color(0xFFF5F6F5);
  static const Color borderLight = Color(0xFFE5E7EB);
  static const Color textBody = Color(0xFF334155);
  static const Color filterYellow = Color(0xFFF2CC26);
  static const Color starAmber = Color(0xFFEAB308);
  static const Color negotiatingAmber = Color(0xFFB45309);
  static const Color negotiatingAmberBg = Color(0xFFFEF3C7);
  static const Color barteredBg = Color(0xFFF1F5F9);
  static const Color barteredText = Color(0xFF475569);

  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [brandGreenLight, brandGreen],
  );

  static const LinearGradient bannerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [brandGreenLight, Color(0xFF1A7F4B), brandGreen],
  );

  static bool isDark(BuildContext context) => RepairPalette.isDark(context);

  static Color pageBackgroundOf(BuildContext context) =>
      RepairPalette.scaffoldBg(context);

  static Color surfaceOf(BuildContext context) =>
      RepairPalette.surface(context);

  static Color offWhiteOf(BuildContext context) =>
      RepairPalette.surfaceElevated(context);

  static Color inputFillOf(BuildContext context) =>
      RepairPalette.inputFill(context);

  static Color borderOf(BuildContext context) => RepairPalette.border(context);

  static Color textPrimaryOf(BuildContext context) =>
      RepairPalette.textPrimary(context);

  static Color textBodyOf(BuildContext context) =>
      RepairPalette.textBody(context);

  static Color mutedTextOf(BuildContext context) =>
      isDark(context) ? RepairPalette.darkTextMuted : mutedGrey;

  /// Foreground green (links, icons, outlined buttons, active nav labels).
  static Color brandGreenOf(BuildContext context) =>
      RepairPalette.brandGreen(context);

  /// Deep emerald fill used for buttons that carry white text.
  static Color brandFillOf(BuildContext context) =>
      RepairPalette.brandFill(context);

  static Color brandGreenSoftOf(BuildContext context) =>
      RepairPalette.brandGreenSoft(context);

  static Color dangerFillOf(BuildContext context) =>
      RepairPalette.dangerFill(context);

  static Color dangerTextOf(BuildContext context) =>
      RepairPalette.dangerText(context);

  static Color dangerSoftOf(BuildContext context) =>
      RepairPalette.dangerSoft(context);

  static Color successBadgeBgOf(BuildContext context) =>
      isDark(context) ? const Color(0xFF183826) : successBadgeBg;

  static Color negotiatingBgOf(BuildContext context) =>
      isDark(context) ? RepairPalette.darkNegotiatingBg : negotiatingAmberBg;

  static Color negotiatingTextOf(BuildContext context) =>
      isDark(context) ? RepairPalette.darkNegotiatingText : negotiatingAmber;

  static Color barteredBgOf(BuildContext context) =>
      isDark(context) ? RepairPalette.darkBarteredBg : barteredBg;

  static Color barteredTextOf(BuildContext context) =>
      isDark(context) ? RepairPalette.darkTextMuted : barteredText;

  static LinearGradient bannerGradientOf(BuildContext context) =>
      RepairPalette.bannerGradient(context);

  static Color imagePlaceholderBgOf(BuildContext context) =>
      isDark(context) ? const Color(0xFF1A241E) : const Color(0xFFF3F4F6);

  static Color filterYellowForegroundOf(BuildContext context) =>
      isDark(context) ? const Color(0xFF14140F) : white;
}

/// Shared button and input styles matching the Re&Pair design system.
abstract final class ProfilePostStyles {
  static ButtonStyle primaryButton({
    BuildContext? context,
    Color? backgroundColor,
  }) {
    final bg = backgroundColor ??
        (context != null
            ? ProfilePostColors.brandFillOf(context)
            : ProfilePostColors.brandGreen);
    return FilledButton.styleFrom(
      backgroundColor: bg,
      foregroundColor: ProfilePostColors.white,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
    );
  }

  static ButtonStyle dangerButton({BuildContext? context}) {
    return primaryButton(
      context: context,
      backgroundColor: context != null
          ? ProfilePostColors.dangerFillOf(context)
          : ProfilePostColors.dangerRed,
    );
  }

  static InputDecoration filledInput({
    BuildContext? context,
    String? hintText,
    Widget? prefixIcon,
    Widget? suffixIcon,
    String? suffixText,
  }) {
    final fill = context != null
        ? ProfilePostColors.inputFillOf(context)
        : ProfilePostColors.inputFill;
    final muted = context != null
        ? ProfilePostColors.mutedTextOf(context)
        : ProfilePostColors.mutedGrey;
    final bodyText = context != null
        ? ProfilePostColors.textBodyOf(context)
        : ProfilePostColors.textBody;
    final focusColor = context != null
        ? ProfilePostColors.brandGreenOf(context)
        : ProfilePostColors.brandGreen;
    final errorColor = context != null
        ? ProfilePostColors.dangerTextOf(context)
        : ProfilePostColors.dangerRed;

    return InputDecoration(
      hintText: hintText,
      hintStyle: TextStyle(color: muted, fontSize: 13),
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      suffixText: suffixText,
      suffixStyle: TextStyle(
        color: bodyText,
        fontWeight: FontWeight.w600,
      ),
      filled: true,
      fillColor: fill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: focusColor, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: errorColor, width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: errorColor, width: 1.5),
      ),
    );
  }
}
