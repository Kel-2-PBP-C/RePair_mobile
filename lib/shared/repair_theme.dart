import 'package:material_ui/material_ui.dart';

/// Controls the active app [ThemeMode] (defaults to [ThemeMode.light]).
class RepairThemeController extends ValueNotifier<ThemeMode> {
  RepairThemeController([super.value = ThemeMode.light]);

  bool get isDark => value == ThemeMode.dark;

  void toggle() => value = isDark ? ThemeMode.light : ThemeMode.dark;

  void setDark(bool dark) => value = dark ? ThemeMode.dark : ThemeMode.light;
}

/// Exposes [RepairThemeController] down the widget tree so headers and
/// settings screens can read or toggle the active theme mode.
class RepairThemeScope extends InheritedNotifier<RepairThemeController> {
  const RepairThemeScope({
    super.key,
    required RepairThemeController controller,
    required super.child,
  }) : super(notifier: controller);

  RepairThemeController get controller => notifier!;

  static RepairThemeController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<RepairThemeScope>()
        ?.controller;
  }
}

/// Shared Light + Emerald Pine Dark color palette across all RePair modules.
abstract final class RepairPalette {
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  // Emerald Pine dark tokens.
  static const Color darkScaffold = Color(0xFF0E1411);
  static const Color darkSurface = Color(0xFF16201B);
  static const Color darkSurfaceElevated = Color(0xFF1A251F);
  static const Color darkInputFill = Color(0xFF1F2D25);
  static const Color darkBorder = Color(0xFF2A3B31);
  static const Color darkTextPrimary = Color(0xFFF2F7F4);
  static const Color darkTextBody = Color(0xFFCBD8CF);
  static const Color darkTextMuted = Color(0xFF9EB0A4);
  static const Color darkAccentGreen = Color(0xFF6AD488);
  static const Color darkBrandFill = Color(0xFF1B7A43);
  static const Color darkAccentSoft = Color(0xFF1B3828);
  static const Color darkDangerFill = Color(0xFFE04F4F);
  static const Color darkDangerText = Color(0xFFF87171);
  static const Color darkDangerSoft = Color(0xFF3F1618);
  static const Color darkDangerLine = Color(0xFF6B2629);
  static const Color darkNegotiatingBg = Color(0xFF3B280E);
  static const Color darkNegotiatingText = Color(0xFFFBBF24);
  static const Color darkBarteredBg = Color(0xFF1E2622);

  // Light brand tokens.
  static const Color lightScaffold = Color(0xFFF5F6F5);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceElevated = Color(0xFFFCFFFE);
  static const Color lightInputFill = Color(0xFFEDEDED);
  static const Color lightBorder = Color(0xFFE5E7EB);
  static const Color lightBrandGreen = Color(0xFF005A32);
  static const Color lightBrandGreenMid = Color(0xFF41AB5D);
  static const Color lightBrandGreenSoft = Color(0xFFE6F3EB);
  static const Color lightDangerRed = Color(0xFFCF0000);
  static const Color lightDangerSoft = Color(0xFFF7D6D6);
  static const Color lightTextBody = Color(0xFF334155);
  static const Color lightTextMuted = Color(0xFF6B7280);

  static Color scaffoldBg(BuildContext context) =>
      isDark(context) ? darkScaffold : lightScaffold;

  static Color surface(BuildContext context) =>
      isDark(context) ? darkSurface : lightSurface;

  static Color surfaceElevated(BuildContext context) =>
      isDark(context) ? darkSurfaceElevated : lightSurfaceElevated;

  static Color inputFill(BuildContext context) =>
      isDark(context) ? darkInputFill : lightInputFill;

  static Color border(BuildContext context) =>
      isDark(context) ? darkBorder : lightBorder;

  static Color textPrimary(BuildContext context) =>
      isDark(context) ? darkTextPrimary : Colors.black;

  static Color textBody(BuildContext context) =>
      isDark(context) ? darkTextBody : lightTextBody;

  static Color textMuted(BuildContext context) =>
      isDark(context) ? darkTextMuted : lightTextMuted;

  /// Foreground green (links, icons, outlined buttons, active nav labels).
  static Color brandGreen(BuildContext context) =>
      isDark(context) ? darkAccentGreen : lightBrandGreen;

  /// Solid emerald fill for primary buttons that carry white labels.
  static Color brandFill(BuildContext context) =>
      isDark(context) ? darkBrandFill : lightBrandGreen;

  static Color brandGreenSoft(BuildContext context) =>
      isDark(context) ? darkAccentSoft : lightBrandGreenSoft;

  static Color dangerFill(BuildContext context) =>
      isDark(context) ? darkDangerFill : lightDangerRed;

  static Color dangerText(BuildContext context) =>
      isDark(context) ? darkDangerText : lightDangerRed;

  static Color dangerSoft(BuildContext context) =>
      isDark(context) ? darkDangerSoft : lightDangerSoft;

  static LinearGradient bannerGradient(BuildContext context) => isDark(context)
      ? const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF145333), Color(0xFF0D3B24), Color(0xFF082718)],
        )
      : const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [lightBrandGreenMid, Color(0xFF1A7F4B), lightBrandGreen],
        );

  static LinearGradient primaryGradient(BuildContext context) => isDark(context)
      ? const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFF23864B), Color(0xFF135E35)],
        )
      : const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [lightBrandGreenMid, lightBrandGreen],
        );
}

/// Light and Emerald Pine dark [ThemeData] factories for `MaterialApp`.
abstract final class RepairAppTheme {
  static const String fontFamily = 'PlusJakartaSans';

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: RepairPalette.lightBrandGreen,
      brightness: Brightness.light,
      primary: RepairPalette.lightBrandGreen,
      onPrimary: Colors.white,
      surface: Colors.white,
      onSurface: const Color(0xFF101410),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: fontFamily,
      colorScheme: scheme,
      scaffoldBackgroundColor: RepairPalette.lightScaffold,
      dividerColor: RepairPalette.lightBorder,
      dialogTheme: const DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: RepairPalette.darkAccentGreen,
      brightness: Brightness.dark,
      primary: RepairPalette.darkAccentGreen,
      onPrimary: const Color(0xFF081B10),
      secondary: const Color(0xFFF2CC26),
      onSecondary: const Color(0xFF14140F),
      surface: RepairPalette.darkSurface,
      onSurface: RepairPalette.darkTextPrimary,
      surfaceContainerHighest: RepairPalette.darkInputFill,
      outline: RepairPalette.darkBorder,
      outlineVariant: RepairPalette.darkBorder,
      error: RepairPalette.darkDangerText,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: fontFamily,
      colorScheme: scheme,
      scaffoldBackgroundColor: RepairPalette.darkScaffold,
      canvasColor: RepairPalette.darkSurface,
      dividerColor: RepairPalette.darkBorder,
      appBarTheme: const AppBarTheme(
        backgroundColor: RepairPalette.darkSurface,
        foregroundColor: RepairPalette.darkTextPrimary,
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: RepairPalette.darkSurface,
        surfaceTintColor: Colors.transparent,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: RepairPalette.darkSurface,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: RepairPalette.darkSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: RepairPalette.darkInputFill,
        selectedColor: RepairPalette.darkBrandFill,
        labelStyle: const TextStyle(color: RepairPalette.darkTextPrimary),
        secondaryLabelStyle: const TextStyle(color: Colors.white),
        side: const BorderSide(color: RepairPalette.darkBorder),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: RepairPalette.darkSurfaceElevated,
        contentTextStyle: TextStyle(color: RepairPalette.darkTextPrimary),
        behavior: SnackBarBehavior.floating,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: RepairPalette.darkBrandFill,
        foregroundColor: Colors.white,
      ),
    );
  }
}

/// Renders the RePair logo PNG with a subtle light pill backing in dark mode so
/// the dark-green "RePair." wordmark stays legible on dark surfaces.
class RepairBrandLogo extends StatelessWidget {
  const RepairBrandLogo({
    super.key,
    this.height,
    this.width,
    this.pillOnDark = true,
  });

  final double? height;
  final double? width;
  final bool pillOnDark;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      'assets/images/repair_logo.png',
      height: height,
      width: width,
      fit: BoxFit.contain,
      semanticLabel: 'RePair',
    );
    if (!pillOnDark || !RepairPalette.isDark(context)) {
      return image;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F7F4),
        borderRadius: BorderRadius.circular(10),
      ),
      child: image,
    );
  }
}
