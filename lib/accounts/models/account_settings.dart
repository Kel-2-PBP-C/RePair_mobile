/// Everything the web's Profil & Pengaturan page shows
/// (`/api/accounts/settings/`).
class AccountSettings {
  const AccountSettings({
    required this.username,
    required this.email,
    this.fullName = '',
    this.initials = '',
    this.domicile = '',
    this.domicileCode = '',
    this.birthDate = '',
    this.socialContact = '',
    this.preferredCategories = const [],
    this.emailNotifications = true,
    this.profileVisibility = true,
    this.language = 'id',
    this.isGoogleAccount = false,
    this.canChangePassword = true,
    this.deleteRequiresGoogle = false,
    this.itemsExchanged,
    this.reputationPercent,
    this.passwordHelp = const [],
  });

  factory AccountSettings.fromJson(Map<String, dynamic> json) {
    if (json case {'username': String username, 'email': String email}) {
      String text(String key) => json[key] is String ? json[key] as String : '';
      bool flag(String key, bool fallback) =>
          json[key] is bool ? json[key] as bool : fallback;
      List<String> strings(String key) => [
        if (json[key] case final List values)
          for (final value in values)
            if (value is String) value,
      ];

      return AccountSettings(
        username: username,
        email: email,
        fullName: text('full_name'),
        initials: text('initials'),
        domicile: text('domicile'),
        domicileCode: text('domicile_code'),
        // Django mengirim null jika tanggal lahir belum diisi.
        birthDate: text('birth_date'),
        socialContact: text('social_contact'),
        preferredCategories: strings('preferred_categories'),
        emailNotifications: flag('email_notifications', true),
        profileVisibility: flag('profile_visibility', true),
        language: json['language'] is String
            ? json['language'] as String
            : 'id',
        isGoogleAccount: flag('is_google_account', false),
        canChangePassword: flag('can_change_password', true),
        deleteRequiresGoogle: flag('delete_requires_google', false),
        itemsExchanged: json['items_exchanged'] is int
            ? json['items_exchanged'] as int
            : null,
        reputationPercent: json['reputation_percent'] is num
            ? json['reputation_percent'] as num
            : null,
        passwordHelp: strings('password_help'),
      );
    }
    throw const FormatException('Format pengaturan dari server tidak sesuai.');
  }

  final String username;
  final String email;
  final String fullName;

  /// Avatar letters, from Django's `profile_initials`.
  final String initials;
  final String domicile;

  /// BogorTech city code such as `12.71`; empty when the location was typed.
  final String domicileCode;

  /// `YYYY-MM-DD`, or empty when not filled in yet.
  final String birthDate;
  final String socialContact;

  /// Category values from Django, e.g. `buku` and `hobi`.
  final List<String> preferredCategories;
  final bool emailNotifications;
  final bool profileVisibility;

  /// `id` (Bahasa Indonesia) or `en` (English).
  final String language;
  final bool isGoogleAccount;

  /// False for Google accounts without a RePair password.
  final bool canChangePassword;

  /// Google accounts without a password confirm deletion with Google.
  final bool deleteRequiresGoogle;

  /// Statistics are not available yet; the page shows "Belum ada data".
  final int? itemsExchanged;
  final num? reputationPercent;

  /// Django's password rules, shown under "New password".
  final List<String> passwordHelp;
}
