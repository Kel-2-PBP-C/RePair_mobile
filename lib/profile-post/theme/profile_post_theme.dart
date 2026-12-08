import 'package:material_ui/material_ui.dart';

/// Design tokens for the Re&Pair Profile Post module.
///
/// Combines the shared base palette with the brand gradients and status colors
/// from the Re&Pair web application and mobile Figma specification.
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
}

/// Shared button and input styles matching the Re&Pair design system.
abstract final class ProfilePostStyles {
  static ButtonStyle primaryButton({Color backgroundColor = ProfilePostColors.brandGreen}) {
    return FilledButton.styleFrom(
      backgroundColor: backgroundColor,
      foregroundColor: ProfilePostColors.white,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
    );
  }

  static ButtonStyle dangerButton() {
    return primaryButton(backgroundColor: ProfilePostColors.dangerRed);
  }

  static InputDecoration filledInput({
    String? hintText,
    Widget? prefixIcon,
    Widget? suffixIcon,
    String? suffixText,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(color: ProfilePostColors.mutedGrey, fontSize: 13),
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      suffixText: suffixText,
      suffixStyle: const TextStyle(
        color: ProfilePostColors.textBody,
        fontWeight: FontWeight.w600,
      ),
      filled: true,
      fillColor: ProfilePostColors.inputFill,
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
        borderSide: const BorderSide(color: ProfilePostColors.brandGreen, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: ProfilePostColors.dangerRed, width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: ProfilePostColors.dangerRed, width: 1.5),
      ),
    );
  }
}
