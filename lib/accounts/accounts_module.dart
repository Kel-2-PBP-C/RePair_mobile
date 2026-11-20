import 'package:flutter/material.dart';
import 'package:repair_mobile/accounts/screens/landing_page.dart';
import 'package:repair_mobile/accounts/screens/login_page.dart';
import 'package:repair_mobile/accounts/screens/profile_form_page.dart';
import 'package:repair_mobile/accounts/screens/register_page.dart';
import 'package:repair_mobile/accounts/screens/settings_page.dart';
import 'package:repair_mobile/accounts/services/demo_account_store.dart';

enum _AccountScreen {
  landing,
  login,
  register,
  completeProfile,
  settings,
  edit,
}

/// Self-contained account flow. The host owns the store and its lifetime.
class AccountsModule extends StatefulWidget {
  const AccountsModule({super.key, required this.store});

  static const routeName = '/accounts';
  final DemoAccountStore store;

  @override
  State<AccountsModule> createState() => _AccountsModuleState();
}

class _AccountsModuleState extends State<AccountsModule> {
  late _AccountScreen _screen;

  @override
  void initState() {
    super.initState();
    final user = widget.store.currentUser;
    _screen = user == null
        ? _AccountScreen.landing
        : user.isComplete
        ? _AccountScreen.settings
        : _AccountScreen.completeProfile;
  }

  void _show(_AccountScreen screen) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _screen = screen);
  }

  void _back() {
    _show(
      widget.store.currentUser == null
          ? _AccountScreen.landing
          : _AccountScreen.settings,
    );
  }

  String? _login(String username, String password) {
    try {
      widget.store.login(username: username, password: password);
      _show(
        widget.store.currentUser!.isComplete
            ? _AccountScreen.settings
            : _AccountScreen.completeProfile,
      );
      return null;
    } on AccountException catch (error) {
      return error.message;
    }
  }

  String? _register(String username, String email, String password) {
    try {
      widget.store.register(
        username: username,
        email: email,
        password: password,
      );
      _show(_AccountScreen.login);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Akun demo dibuat. Silakan login.')),
      );
      return null;
    } on AccountException catch (error) {
      return error.message;
    }
  }

  String? _saveProfile(String fullName, String domicile, String socialContact) {
    try {
      widget.store.updateProfile(
        fullName: fullName,
        domicile: domicile,
        socialContact: socialContact,
      );
      _show(_AccountScreen.settings);
      return null;
    } on AccountException catch (error) {
      return error.message;
    }
  }

  void _logout() {
    widget.store.logout();
    // Replace the visible flow; Back cannot reveal the previous user's profile.
    _show(_AccountScreen.login);
  }

  @override
  Widget build(BuildContext context) {
    final page = switch (_screen) {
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
        profile: widget.store.currentUser!,
        isCompleting: _screen == _AccountScreen.completeProfile,
        onSubmit: _saveProfile,
        onBack: _back,
      ),
      _AccountScreen.settings => SettingsPage(
        profile: widget.store.currentUser!,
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
            _screen == _AccountScreen.landing ||
            _screen == _AccountScreen.settings,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) _back();
        },
        child: page,
      ),
    );
  }
}
