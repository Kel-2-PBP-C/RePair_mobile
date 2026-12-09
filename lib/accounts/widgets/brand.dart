import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/shared/repair_theme.dart';

/// Colors, type and sizes from the web's `accounts/static/accounts/css/brand.css`.
abstract final class Brand {
  static const greenLight = Color(0xFF41AB5D);
  static const greenDark = Color(0xFF005A32);
  static const cream = Color(0xFFFCF9EA);
  static const card = Color(0xFFFAFAFA);
  static const field = Color(0xFFE7E7E7);
  static const ink = Color(0xFF101410);
  static const placeholder = Color(0xFF7F7F7F);
  static const errorText = Color(0xFFA52D22);
  static const errorBorder = Color(0xFFB74731);
  static const backgroundFallback = Color(0xFF8BDFA4);
  static const fontFamily = 'PlusJakartaSans';
  static const gradient = LinearGradient(colors: [greenLight, greenDark]);

  /// Phone layout, like the web's `@media (max-width: 767px)`.
  static bool isCompact(BuildContext context) =>
      MediaQuery.sizeOf(context).width < 768;

  /// Ink, borders and selection colors of `.brand-profile-*` (Lengkapi Profil).
  static const profileInk = Color(0xFF4C4541);
  static const profileBorder = Color(0xFFC6C6C6);
  static const profileError = Color(0xFFA52D22);
  static const optionSelected = Color(0xFFE5F4E9);

  /// White input (or dark Emerald Pine fill) with a grey/forest border.
  static InputDecoration profileInput({
    required bool compact,
    Widget? prefixIcon,
    BuildContext? context,
  }) {
    final isDark = context != null && RepairPalette.isDark(context);
    final borderColor = isDark ? RepairPalette.darkBorder : profileBorder;
    final focusColor = isDark ? RepairPalette.darkAccentGreen : greenDark;
    final errColor = isDark ? RepairPalette.darkDangerText : profileError;
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(5),
      borderSide: BorderSide(color: color),
    );
    return InputDecoration(
      isDense: true,
      filled: true,
      fillColor: isDark ? RepairPalette.darkInputFill : Colors.white,
      hoverColor: Colors.transparent,
      contentPadding: EdgeInsets.symmetric(
        horizontal: 12,
        vertical: compact ? 11 : 13,
      ),
      prefixIcon: prefixIcon,
      prefixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 38),
      border: border(borderColor),
      enabledBorder: border(borderColor),
      focusedBorder: border(focusColor),
      errorBorder: border(errColor),
      focusedErrorBorder: border(errColor),
      errorMaxLines: 3,
      errorStyle: text(
        12.5,
        FontWeight.w700,
        color: isDark ? RepairPalette.darkDangerText : errorText,
        letterSpacing: .4,
        height: 1.5,
      ),
    );
  }

  static TextStyle text(
    double size,
    FontWeight weight, {
    Color color = ink,
    double letterSpacing = 0,
    double? height,
    FontStyle? fontStyle,
  }) {
    return TextStyle(
      fontFamily: fontFamily,
      fontSize: size,
      fontWeight: weight,
      // The bundled font is variable; the axis must follow the weight.
      fontVariations: [FontVariation.weight(weight.value.toDouble())],
      fontStyle: fontStyle,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
    );
  }
}

/// The green background page used by the web's login and landing screens.
class BrandBackdrop extends StatelessWidget {
  const BrandBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final compact = Brand.isCompact(context);
    final isDark = RepairPalette.isDark(context);
    final size = MediaQuery.sizeOf(context);
    final aspect = compact ? 1771 / 3211 : 3364 / 2392;
    // Decode only as many pixels as the screen needs (the files are large).
    final decodeWidth =
        (math.max(size.width, size.height * aspect) *
                MediaQuery.devicePixelRatioOf(context))
            .ceil();

    return Scaffold(
      backgroundColor: isDark ? RepairPalette.darkScaffold : Brand.backgroundFallback,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            compact
                ? 'assets/images/background_mobile.png'
                : 'assets/images/background_desktop.png',
            fit: BoxFit.cover,
            cacheWidth: decodeWidth,
            excludeFromSemantics: true,
            gaplessPlayback: true,
          ),
          if (isDark)
            const ColoredBox(color: Color(0x7A08100C)),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.symmetric(horizontal: compact ? 23 : 24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: compact ? 400 : 520,
                      ),
                      child: child,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// RePair logo and the "Barter & Perbaiki..." tagline.
class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final compact = Brand.isCompact(context);
    return Column(
      children: [
        RepairBrandLogo(width: compact ? 136 : 230),
        SizedBox(height: compact ? 9 : 14),
        Image.asset(
          'assets/images/tagline.png',
          width: compact ? 260 : 420,
          semanticLabel: 'Barter & Perbaiki barang tak terpakai dengan mudah.',
        ),
      ],
    );
  }
}

/// `.brand-card`: the light card (or dark Emerald Pine surface) that holds the forms.
class BrandCard extends StatelessWidget {
  const BrandCard({super.key, required this.child, this.padding});

  final Widget child;

  /// Defaults to `.brand-login-card`; the legal pages use their own.
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    final compact = Brand.isCompact(context);
    final isDark = RepairPalette.isDark(context);
    return Container(
      padding:
          padding ??
          (compact
              ? const EdgeInsets.symmetric(vertical: 28, horizontal: 20)
              : const EdgeInsets.symmetric(vertical: 32, horizontal: 28)),
      decoration: BoxDecoration(
        color: isDark ? RepairPalette.darkSurface : Brand.card,
        borderRadius: BorderRadius.circular(10),
        border: isDark ? Border.all(color: RepairPalette.darkBorder) : null,
        boxShadow: [
          BoxShadow(
            color: isDark ? const Color(0x55000000) : const Color(0x29133C22),
            offset: const Offset(1, 3),
            blurRadius: 9,
          ),
        ],
      ),
      child: child,
    );
  }
}

/// `.brand-button`: the green gradient button.
class BrandButton extends StatelessWidget {
  const BrandButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.height = 44,
    this.fontSize = 14,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final double height;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(8);
    return Opacity(
      opacity: onPressed == null ? .65 : 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RepairPalette.primaryGradient(context),
          borderRadius: radius,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onPressed,
            borderRadius: radius,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: height),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Center(
                  child: DefaultTextStyle(
                    style: Brand.text(
                      fontSize,
                      FontWeight.w600,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// `.brand-field`: a label above a grey input, like the web forms.
class BrandTextField extends StatelessWidget {
  const BrandTextField({
    super.key,
    required this.fieldKey,
    required this.label,
    required this.controller,
    this.validator,
    this.obscureText = false,
    this.suffixIcon,
    this.keyboardType,
    this.autofillHints,
    this.textInputAction,
    this.onSubmitted,
  });

  final Key fieldKey;
  final String label;
  final TextEditingController controller;
  final FormFieldValidator<String>? validator;
  final bool obscureText;
  final Widget? suffixIcon;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final compact = Brand.isCompact(context);
    final isDark = RepairPalette.isDark(context);
    final labelColor = isDark ? RepairPalette.darkTextPrimary : Brand.ink;
    final fillColor = isDark ? RepairPalette.darkInputFill : Brand.field;
    final focusColor = isDark ? RepairPalette.darkAccentGreen : Brand.greenDark;
    final errorColor = isDark ? RepairPalette.darkDangerText : Brand.errorText;
    final errorBorderColor = isDark
        ? RepairPalette.darkDangerText
        : Brand.errorBorder;
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(5),
      borderSide: BorderSide(color: color),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: Brand.text(
            compact ? 12 : 14,
            FontWeight.w600,
            color: labelColor,
          ),
        ),
        SizedBox(height: compact ? 8 : 9),
        TextFormField(
          key: fieldKey,
          controller: controller,
          validator: validator,
          obscureText: obscureText,
          enableSuggestions: !obscureText,
          autocorrect: false,
          keyboardType: keyboardType,
          autofillHints: autofillHints,
          textInputAction: textInputAction,
          onFieldSubmitted: onSubmitted,
          style: Brand.text(14, FontWeight.w400, color: labelColor),
          cursorColor: focusColor,
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: fillColor,
            contentPadding: EdgeInsets.symmetric(
              horizontal: 14,
              vertical: compact ? 11 : 15,
            ),
            suffixIcon: suffixIcon,
            border: border(Colors.transparent),
            enabledBorder: border(Colors.transparent),
            focusedBorder: border(focusColor),
            errorBorder: border(errorBorderColor),
            focusedErrorBorder: border(errorBorderColor),
            errorMaxLines: 3,
            errorStyle: Brand.text(
              12.5,
              FontWeight.w700,
              color: errorColor,
              letterSpacing: .4,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}

/// Error message for the whole form (`.brand-field-errors`).
class BrandFormError extends StatelessWidget {
  const BrandFormError(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final color = RepairPalette.isDark(context)
        ? RepairPalette.darkDangerText
        : Brand.errorText;
    return Semantics(
      liveRegion: true,
      child: Text(
        message,
        style: Brand.text(
          12.5,
          FontWeight.w700,
          color: color,
          letterSpacing: .4,
          height: 1.5,
        ),
      ),
    );
  }
}

/// `.brand-message`: a flash message above the login card.
class BrandMessage extends StatelessWidget {
  const BrandMessage(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final isDark = RepairPalette.isDark(context);
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isDark ? RepairPalette.darkSurface : const Color(0xEDFAFAFA),
          borderRadius: BorderRadius.circular(8),
          border: isDark ? Border.all(color: RepairPalette.darkBorder) : null,
          boxShadow: [
            BoxShadow(
              color: isDark
                  ? const Color(0x55000000)
                  : const Color(0x15005A32),
              blurRadius: 12,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Text(
          message,
          style: Brand.text(
            13,
            FontWeight.w400,
            color: isDark ? RepairPalette.darkTextPrimary : Brand.ink,
            height: 1.6,
          ),
        ),
      ),
    );
  }
}

/// `.brand-text-button`: an underlined green text link.
class BrandTextLink extends StatelessWidget {
  const BrandTextLink({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final linkColor = RepairPalette.brandGreen(context);
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: linkColor,
        minimumSize: const Size(0, 36),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(
        label,
        style: Brand.text(
          13,
          FontWeight.w600,
          color: linkColor,
        ).copyWith(decoration: TextDecoration.underline),
      ),
    );
  }
}

/// `.brand-consent`: the cream/white consent text under the Google button.
class BrandConsent extends StatelessWidget {
  const BrandConsent({super.key, required this.onOpenTerms});

  /// Opens the Syarat & Ketentuan page, like the web's link to /terms/.
  final VoidCallback onOpenTerms;

  @override
  Widget build(BuildContext context) {
    final compact = Brand.isCompact(context);
    final spacing = compact ? .36 : .4;
    return Column(
      children: [
        Text(
          'Dengan melanjutkan, kamu menyetujui',
          textAlign: TextAlign.center,
          style: Brand.text(
            compact ? 13.5 : 16,
            FontWeight.w700,
            color: Brand.cream,
            letterSpacing: spacing,
            height: 1.15,
          ),
        ),
        Semantics(
          link: true,
          child: InkWell(
            key: const ValueKey('terms_link'),
            onTap: onOpenTerms,
            borderRadius: BorderRadius.circular(4),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Text(
                'Syarat & Ketentuan dan Kebijakan Privasi.',
                textAlign: TextAlign.center,
                style: Brand.text(
                  compact ? 14.5 : 18,
                  FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: spacing,
                  height: 1.15,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The Google logo with the thin white outline the web draws around it.
class GoogleLogo extends StatelessWidget {
  const GoogleLogo({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    Widget logo({Color? tint}) => Image.asset(
      'assets/images/google_logo.png',
      width: size,
      height: size,
      color: tint,
      colorBlendMode: tint == null ? null : BlendMode.srcIn,
      cacheWidth: (size * 3).ceil(),
      excludeFromSemantics: true,
    );

    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final offset in const [
            Offset(1, 0),
            Offset(-1, 0),
            Offset(0, 1),
            Offset(0, -1),
          ])
            Transform.translate(
              offset: offset,
              child: logo(tint: Colors.white),
            ),
          logo(),
        ],
      ),
    );
  }
}
