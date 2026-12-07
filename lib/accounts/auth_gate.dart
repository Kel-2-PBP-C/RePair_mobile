import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/accounts/accounts_module.dart';
import 'package:repair_mobile/accounts/models/account_profile.dart';
import 'package:repair_mobile/accounts/screens/legal_page.dart';
import 'package:repair_mobile/accounts/screens/login_page.dart';
import 'package:repair_mobile/accounts/screens/register_page.dart';
import 'package:repair_mobile/accounts/services/account_api_service.dart';
import 'package:repair_mobile/accounts/services/legal_service.dart';
import 'package:repair_mobile/accounts/widgets/account_shell.dart';

enum _GateScreen { loading, unavailable, login, register, signedIn }

/// App entry point: login or register first, then the main page.
///
/// Revisi dosen: the app starts on the username/password form and both login
/// and register go straight to the main page, even before Lengkapi Profil.
class AuthGate extends StatefulWidget {
  const AuthGate({
    super.key,
    required this.service,
    required this.legalService,
    required this.mainBuilder,
  });

  final AccountService service;

  /// Syarat & Ketentuan dan Kebijakan Privasi from `/api/legal/`.
  final LegalService legalService;

  /// Builds the main page; `openAccount` opens Profil & Settings.
  final Widget Function(BuildContext context, VoidCallback openAccount)
  mainBuilder;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  _GateScreen _screen = _GateScreen.loading;
  bool _busy = false;
  String? _loadError;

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
    setState(() => _screen = screen);
  }

  /// Runs [submit]; a null profile means the Google picker was closed.
  Future<String?> _signIn(Future<AccountProfile?> Function() submit) async {
    if (_busy) return null;
    setState(() => _busy = true);
    try {
      final profile = await submit();
      if (mounted && profile != null) _show(_GateScreen.signedIn);
      return null;
    } on AccountApiException catch (error) {
      return error.message;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String?> _login(String username, String password) => _signIn(
    () => widget.service.login(username: username, password: password),
  );

  Future<String?> _register(String username, String email, String password) =>
      _signIn(
        () => widget.service.register(
          username: username,
          email: email,
          password: password,
        ),
      );

  /// Revisi dosen: Google tetap tersedia sebagai pilihan dan langsung ke main.
  Future<String?> _google() => _signIn(widget.service.loginWithGoogle);

  void _openTerms() =>
      Navigator.of(context).push(LegalPage.route(widget.legalService, 'terms'));

  void _openAccount() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            AccountsModule(service: widget.service, onSignedOut: _signedOut),
      ),
    );
  }

  /// Called by the account screens after logout or when the session expired.
  void _signedOut() {
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
    _show(_GateScreen.login);
  }

  @override
  Widget build(BuildContext context) {
    final page = switch (_screen) {
      _GateScreen.signedIn => widget.mainBuilder(context, _openAccount),
      _GateScreen.loading => const AccountLoadingPage(),
      _GateScreen.unavailable => AccountUnavailablePage(
        message: _loadError!,
        onRetry: _restoreSession,
      ),
      _GateScreen.login => LoginPage(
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
    };
    if (_screen == _GateScreen.signedIn) return page;

    return AccountShell(
      busy: _busy,
      canPop: _screen != _GateScreen.register,
      onBack: () => _show(_GateScreen.login),
      child: page,
    );
  }
}
