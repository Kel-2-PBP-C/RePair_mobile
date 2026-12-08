import '../models/account_settings.dart';

/// Django's message for a saved change, with the page's fresh data.
typedef SettingsUpdate = ({String message, AccountSettings settings});

/// Profil & Pengaturan actions (`/api/accounts/settings/`); tests use a fake.
abstract interface class SettingsService {
  Future<AccountSettings> getSettings();

  /// Edit Profil, with the same fields and rules as the web form.
  Future<SettingsUpdate> saveProfile({
    required String username,
    required String fullName,
    required String email,
    required String domicile,
    required String domicileCode,
    required List<String> categories,
    required String birthDate,
    required String socialContact,
  });

  Future<SettingsUpdate> savePreferences({
    required bool emailNotifications,
    required bool profileVisibility,
    required String language,
  });

  Future<SettingsUpdate> changePassword({
    required String oldPassword,
    required String newPassword,
    required String confirmation,
  });

  /// Deletes the account for good and ends the session. Without [password]
  /// the user verifies with Google; null means the Google picker was closed.
  Future<String?> deleteAccount({String? password});
}
