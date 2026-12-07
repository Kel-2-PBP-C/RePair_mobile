import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/accounts/models/account_profile.dart';
import 'package:repair_mobile/accounts/screens/profile_form_page.dart';
import 'package:repair_mobile/accounts/screens/settings_page.dart';
import 'package:repair_mobile/accounts/services/account_api_service.dart';
import 'package:repair_mobile/accounts/widgets/account_shell.dart';

enum _AccountScreen { loading, unavailable, completeProfile, settings, edit }

/// Lengkapi Profil and Profil & Settings for the signed-in user.
class AccountsModule extends StatefulWidget {
  const AccountsModule({
    super.key,
    required this.service,
    required this.onSignedOut,
  });

  final AccountService service;

  /// Called after logout, or when Django no longer recognises the session.
  final VoidCallback onSignedOut;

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
    _loadProfile();
  }

  _AccountScreen _profileScreen(AccountProfile profile) => profile.isComplete
      ? _AccountScreen.settings
      : _AccountScreen.completeProfile;

  Future<void> _loadProfile() async {
    if (_screen != _AccountScreen.loading) _show(_AccountScreen.loading);
    try {
      final profile = await widget.service.getProfile();
      if (!mounted) return;
      if (profile == null) return widget.onSignedOut();
      _profile = profile;
      _show(_profileScreen(profile));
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
    if (_busy) return;
    if (_screen == _AccountScreen.edit) {
      _show(_AccountScreen.settings);
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  /// Runs [submit]; a null result means the user is leaving these screens.
  Future<String?> _request(Future<_AccountScreen?> Function() submit) async {
    if (_busy) return null;
    setState(() => _busy = true);
    try {
      final next = await submit();
      if (mounted && next != null) _show(next);
      return null;
    } on AccountApiException catch (error) {
      if (mounted && error.sessionExpired) {
        _showMessage(error.message);
        widget.onSignedOut();
        return null;
      }
      return error.message;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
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
      widget.onSignedOut();
      return null;
    });
    if (mounted && error != null) _showMessage(error);
  }

  @override
  Widget build(BuildContext context) {
    final page = switch (_screen) {
      _AccountScreen.loading => const AccountLoadingPage(),
      _AccountScreen.unavailable => AccountUnavailablePage(
        message: _loadError!,
        onRetry: _loadProfile,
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

    return AccountShell(
      busy: _busy,
      canPop: _screen != _AccountScreen.edit,
      onBack: _back,
      child: page,
    );
  }
}
