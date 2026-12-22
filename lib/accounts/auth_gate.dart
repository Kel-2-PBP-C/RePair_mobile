import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/accounts/models/account_profile.dart';
import 'package:repair_mobile/accounts/screens/complete_profile_page.dart';
import 'package:repair_mobile/accounts/screens/legal_page.dart';
import 'package:repair_mobile/accounts/screens/login_page.dart';
import 'package:repair_mobile/accounts/screens/register_page.dart';
import 'package:repair_mobile/accounts/screens/settings_page.dart';
import 'package:repair_mobile/accounts/services/account_api_service.dart';
import 'package:repair_mobile/accounts/services/legal_service.dart';
import 'package:repair_mobile/accounts/services/region_service.dart';
import 'package:repair_mobile/accounts/services/settings_service.dart';
import 'package:repair_mobile/accounts/widgets/account_shell.dart';
import 'package:repair_mobile/shared/repair_theme.dart';

enum _GateScreen {
  loading,
  unavailable,
  login,
  register,
  completeProfile,
  signedIn,
}

/// App entry point: login or register first, then the main page.
///
/// Revisi dosen: the app starts on the username/password form and login goes
/// straight to the main page. New accounts (register, or a first Google
/// sign-in) fill in Lengkapi Profil first, like the web's complete_profile.
class AuthGate extends StatefulWidget {
  const AuthGate({
    super.key,
    required this.service,
    required this.legalService,
    required this.regionService,
    required this.settingsService,
    required this.mainBuilder,
  });

  final AccountService service;

  /// Syarat & Ketentuan dan Kebijakan Privasi from `/api/legal/`.
  final LegalService legalService;

  /// BogorTech cities for the Lengkapi Profil location dropdown.
  final RegionService regionService;

  /// Profil & Pengaturan for the Settings tab.
  final SettingsService settingsService;

  /// Builds the main page; `settings` is Profil & Pengaturan for its tab.
  final Widget Function(BuildContext context, Widget settings) mainBuilder;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  _GateScreen _screen = _GateScreen.loading;
  bool _busy = false;
  String? _loadError;
  AccountProfile? _profile;

  /// Shown on Login after leaving the main page, e.g. after Hapus Akun.
  String? _notice;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    if (_screen != _GateScreen.loading) _show(_GateScreen.loading);
    try {
      final profile = await widget.service.getProfile();
      if (!mounted) return;
      _show(profile == null ? _GateScreen.login : _GateScreen.signedIn);
    } on AccountApiException catch (error) {
      if (!mounted) return;
      _loadError = error.message;
      _show(_GateScreen.unavailable);
    }
  }

  void _show(_GateScreen screen) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      if (screen != _GateScreen.login) _notice = null;
      _screen = screen;
    });
  }

  /// Runs [submit] and opens the next screen; a null profile means the
  /// Google picker was closed. Returns an error message for the form.
  Future<String?> _signIn(
    Future<AccountProfile?> Function() submit, {
    required bool Function(AccountProfile profile) needsProfile,
  }) async {
    if (_busy) return null;
    setState(() => _busy = true);
    try {
      final profile = await submit();
      if (mounted && profile != null) {
        _profile = profile;
        _show(
          needsProfile(profile)
              ? _GateScreen.completeProfile
              : _GateScreen.signedIn,
        );
      }
      return null;
    } on AccountApiException catch (error) {
      return error.message;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String?> _login(String username, String password) => _signIn(
    () => widget.service.login(username: username, password: password),
    needsProfile: (_) => false,
  );

  Future<String?> _register(String username, String password) => _signIn(
    () => widget.service.register(username: username, password: password),
    needsProfile: (_) => true,
  );

  /// Akun Google baru melengkapi profil dulu; akun yang pernah masuk (termasuk
  /// akun Register dengan email Google yang sama) langsung ke halaman utama.
  Future<String?> _google() => _signIn(
    widget.service.loginWithGoogle,
    needsProfile: (profile) => profile.isNewAccount,
  );

  Future<String?> _completeProfile(
    String username,
    String domicile,
    String domicileCode,
    List<String> categories,
  ) => _signIn(
    () => widget.service.completeProfile(
      username: username,
      domicile: domicile,
      domicileCode: domicileCode,
      categories: categories,
    ),
    needsProfile: (_) => false,
  );

  Future<String?> _skipProfile() =>
      _signIn(widget.service.skipProfileCompletion, needsProfile: (_) => false);

  void _resetThemeToLight() {
    final themeController = RepairThemeScope.maybeOf(context);
    if (themeController != null && themeController.isDark) {
      themeController.setDark(false);
    }
  }

  void _openTerms() {
    _resetThemeToLight();
    Navigator.of(context).push(LegalPage.route(widget.legalService, 'terms'));
  }

  /// Called by Profil & Pengaturan after logout, Hapus Akun, or when the
  /// session expired; [message] is shown on Login.
  void _signedOut(String? message) {
    if (!mounted) return;
    _resetThemeToLight();
    Navigator.of(context).popUntil((route) => route.isFirst);
    _show(_GateScreen.login);
    setState(() => _notice = message);
  }

  @override
  Widget build(BuildContext context) {
    final page = switch (_screen) {
      _GateScreen.signedIn => widget.mainBuilder(
        context,
        SettingsPage(
          service: widget.settingsService,
          accounts: widget.service,
          regions: widget.regionService,
          onSignedOut: _signedOut,
        ),
      ),
      _GateScreen.loading => const AccountLoadingPage(),
      _GateScreen.unavailable => AccountUnavailablePage(
        message: _loadError!,
        onRetry: _restoreSession,
      ),
      _GateScreen.login => LoginPage(
        notice: _notice,
        onSubmit: _login,
        onGoogle: _google,
        onRegister: () => _show(_GateScreen.register),
        onOpenTerms: _openTerms,
      ),
      _GateScreen.register => RegisterPage(
        onSubmit: _register,
        onGoogle: _google,
        onLogin: () => _show(_GateScreen.login),
        onOpenTerms: _openTerms,
      ),
      _GateScreen.completeProfile => CompleteProfilePage(
        profile: _profile!,
        regions: widget.regionService,
        onSave: _completeProfile,
        onSkip: _skipProfile,
      ),
    };
    if (_screen == _GateScreen.signedIn) return page;

    if (RepairThemeScope.maybeOf(context)?.isDark == true) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _screen != _GateScreen.signedIn) {
          _resetThemeToLight();
        }
      });
    }

    return AccountShell(
      busy: _busy,
      canPop: _screen != _GateScreen.register,
      onBack: () => _show(_GateScreen.login),
      child: page,
    );
  }
}
