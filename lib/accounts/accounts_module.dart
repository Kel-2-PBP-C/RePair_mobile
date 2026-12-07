import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/accounts/models/account_profile.dart';
import 'package:repair_mobile/accounts/screens/landing_page.dart';
import 'package:repair_mobile/accounts/screens/login_page.dart';
import 'package:repair_mobile/accounts/screens/profile_form_page.dart';
import 'package:repair_mobile/accounts/screens/register_page.dart';
import 'package:repair_mobile/accounts/screens/settings_page.dart';
import 'package:repair_mobile/accounts/services/account_api_service.dart';
import 'package:repair_mobile/accounts/widgets/account_page_layout.dart';

enum _AccountScreen {
  loading,
  unavailable,
  landing,
  login,
  register,
  completeProfile,
  settings,
  edit,
}

class AccountsModule extends StatefulWidget {
  const AccountsModule({super.key, required this.service});

  static const routeName = '/accounts';
  final AccountService service;

  @override
  State<AccountsModule> createState() => _AccountsModuleState();
}

class _AccountsModuleState extends State<AccountsModule> {
  _AccountScreen _screen = _AccountScreen.loading;
  AccountProfile? _profile;
  bool _busy = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  _AccountScreen _profileScreen(AccountProfile profile) => profile.isComplete
      ? _AccountScreen.settings
      : _AccountScreen.completeProfile;

  Future<void> _restoreSession() async {
    if (_screen != _AccountScreen.loading) _show(_AccountScreen.loading);
    try {
      final profile = await widget.service.getProfile();
      if (!mounted) return;
      _profile = profile;
      _show(profile == null ? _AccountScreen.landing : _profileScreen(profile));
    } on AccountApiException catch (error) {
      if (!mounted) return;
      _loadError = error.message;
      _show(_AccountScreen.unavailable);
    }
  }

  void _show(_AccountScreen screen) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _screen = screen);
  }

  void _back() {
    if (!_busy) {
      _show(
        _profile == null ? _AccountScreen.landing : _AccountScreen.settings,
      );
    }
  }

  Future<String?> _request(
    Future<_AccountScreen> Function() submit, {
    String? successMessage,
  }) async {
    if (_busy) return null;
    setState(() => _busy = true);
    try {
      final next = await submit();
      if (!mounted) return null;
      _show(next);
      if (successMessage != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(successMessage)));
      }
      return null;
    } on AccountApiException catch (error) {
      if (mounted && error.sessionExpired) {
        _profile = null;
        _show(_AccountScreen.login);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
        return null;
      }
      return error.message;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String?> _login(String username, String password) {
    return _request(() async {
      final profile = await widget.service.login(
        username: username,
        password: password,
      );
      _profile = profile;
      return _profileScreen(profile);
    });
  }

  Future<String?> _register(String username, String email, String password) {
    return _request(() async {
      await widget.service.register(
        username: username,
        email: email,
        password: password,
      );
      return _AccountScreen.login;
    }, successMessage: 'Akun berhasil dibuat. Silakan login.');
  }

  Future<String?> _saveProfile(
    String fullName,
    String domicile,
    String socialContact,
  ) {
    return _request(() async {
      _profile = await widget.service.updateProfile(
        fullName: fullName,
        domicile: domicile,
        socialContact: socialContact,
      );
      return _AccountScreen.settings;
    });
  }

  Future<void> _logout() async {
    final error = await _request(() async {
      await widget.service.logout();
      _profile = null;
      return _AccountScreen.login;
    });
    if (mounted && error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final page = switch (_screen) {
      _AccountScreen.loading => Scaffold(
        appBar: AppBar(title: const Text('Re&Pair')),
        body: const Center(
          child: CircularProgressIndicator(semanticsLabel: 'Memuat akun'),
        ),
      ),
      _AccountScreen.unavailable => AccountPageLayout(
        title: 'Akun belum dapat dimuat',
        subtitle: _loadError!,
        child: FilledButton(
          onPressed: _restoreSession,
          child: const Text('Coba lagi'),
        ),
      ),
      _AccountScreen.landing => LandingPage(
        onLogin: () => _show(_AccountScreen.login),
        onRegister: () => _show(_AccountScreen.register),
      ),
      _AccountScreen.login => LoginPage(
        onSubmit: _login,
        onRegister: () => _show(_AccountScreen.register),
        onBack: _back,
      ),
      _AccountScreen.register => RegisterPage(
        onSubmit: _register,
        onLogin: () => _show(_AccountScreen.login),
        onBack: _back,
      ),
      _AccountScreen.completeProfile || _AccountScreen.edit => ProfileFormPage(
        profile: _profile!,
        isCompleting: _screen == _AccountScreen.completeProfile,
        onSubmit: _saveProfile,
        onBack: _back,
      ),
      _AccountScreen.settings => SettingsPage(
        profile: _profile!,
        onEdit: () => _show(_AccountScreen.edit),
        onLogout: _logout,
      ),
    };

    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF176B57)),
        scaffoldBackgroundColor: const Color(0xFFF6F8F5),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      child: PopScope<Object?>(
        canPop:
            !_busy &&
            const {
              _AccountScreen.loading,
              _AccountScreen.unavailable,
              _AccountScreen.landing,
              _AccountScreen.settings,
            }.contains(_screen),
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) _back();
        },
        child: Stack(
          children: [
            ExcludeFocus(excluding: _busy, child: page),
            if (_busy) ...[
              const ModalBarrier(dismissible: false, color: Colors.black26),
              const Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'Memproses permintaan',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
