import '../models/account_profile.dart';

class AccountException implements Exception {
  const AccountException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Temporary local state for previewing the account screens.
///
/// This store does not contact a backend or persist data. Credentials are held
/// only in memory for the lifetime of this object; this is not production
/// authentication. Replace it with the backend integration before release.
class DemoAccountStore {
  final Map<String, _DemoAccount> _accounts = {};
  String? _currentUsername;

  AccountProfile? get currentUser => _accounts[_currentUsername]?.profile;

  void register({
    required String username,
    required String email,
    required String password,
  }) {
    final cleanUsername = username.trim();
    final cleanEmail = email.trim();
    if (cleanUsername.isEmpty) {
      throw const AccountException('Username wajib diisi.');
    }
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(cleanEmail)) {
      throw const AccountException('Masukkan alamat email yang valid.');
    }
    if (password.trim().isEmpty || password.length < 8) {
      throw const AccountException('Password minimal 8 karakter.');
    }

    final accountKey = cleanUsername.toLowerCase();
    if (_accounts.containsKey(accountKey)) {
      throw const AccountException('Username sudah digunakan.');
    }

    _accounts[accountKey] = _DemoAccount(
      profile: AccountProfile(username: cleanUsername, email: cleanEmail),
      password: password,
    );
  }

  void login({required String username, required String password}) {
    final accountKey = username.trim().toLowerCase();
    final account = _accounts[accountKey];
    if (account == null || account.password != password) {
      throw const AccountException('Username atau password salah.');
    }
    _currentUsername = accountKey;
  }

  void updateProfile({
    required String fullName,
    required String domicile,
    required String socialContact,
  }) {
    final accountKey = _currentUsername;
    final account = _accounts[accountKey];
    if (accountKey == null || account == null) {
      throw const AccountException('Silakan login terlebih dahulu.');
    }

    final cleanFullName = fullName.trim();
    final cleanDomicile = domicile.trim();
    final cleanSocialContact = socialContact.trim();
    if (cleanFullName.isEmpty ||
        cleanDomicile.isEmpty ||
        cleanSocialContact.isEmpty) {
      throw const AccountException(
        'Nama lengkap, domisili, dan kontak media sosial wajib diisi.',
      );
    }

    _accounts[accountKey] = _DemoAccount(
      profile: account.profile.copyWith(
        fullName: cleanFullName,
        domicile: cleanDomicile,
        socialContact: cleanSocialContact,
      ),
      password: account.password,
    );
  }

  void logout() {
    _currentUsername = null;
  }
}

class _DemoAccount {
  const _DemoAccount({required this.profile, required this.password});

  final AccountProfile profile;
  final String password;
}
