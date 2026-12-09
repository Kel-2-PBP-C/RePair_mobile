/// `Profile.CATEGORY_CHOICES` in Django, in the same order.
const profileCategories = [
  ('elektronik', 'Elektronik'),
  ('buku', 'Buku'),
  ('pakaian', 'Pakaian'),
  ('perabot', 'Perabot'),
  ('hobi', 'Hobi'),
];

/// Profile information used by the accounts module.
class AccountProfile {
  const AccountProfile({
    required this.username,
    required this.email,
    this.fullName = '',
    this.domicile = '',
    this.domicileCode = '',
    this.socialContact = '',
    this.preferredCategories = const [],
    this.isComplete = false,
    this.isNewAccount = false,
  });

  factory AccountProfile.fromJson(Map<String, dynamic> json) {
    if (json case {
      'username': String username,
      'email': String email,
      'full_name': String fullName,
      'domicile': String domicile,
      'social_contact': String socialContact,
      'is_complete': bool isComplete,
    }) {
      return AccountProfile(
        username: username,
        email: email,
        fullName: fullName,
        domicile: domicile,
        // Server lama belum mengirim kode wilayah dan kategori.
        domicileCode: json['domicile_code'] is String
            ? json['domicile_code'] as String
            : '',
        socialContact: socialContact,
        preferredCategories: [
          for (final category
              in json['preferred_categories'] is List
                  ? json['preferred_categories'] as List
                  : const [])
            if (category is String) category,
        ],
        isComplete: isComplete,
      );
    }
    throw const FormatException('Format profil dari server tidak sesuai.');
  }

  final String username;
  final String email;
  final String fullName;
  final String domicile;

  /// BogorTech city code such as `32.76`; empty when the location was typed.
  final String domicileCode;
  final String socialContact;

  /// Category values from Django, e.g. `buku` and `hobi`.
  final List<String> preferredCategories;
  final bool isComplete;

  /// True only right after a Google sign-in that created the account, so the
  /// app opens Lengkapi Profil; returning accounts go straight to main.
  final bool isNewAccount;

  /// This profile, marked as an account Google just created.
  AccountProfile asNewAccount() => AccountProfile(
    username: username,
    email: email,
    fullName: fullName,
    domicile: domicile,
    domicileCode: domicileCode,
    socialContact: socialContact,
    preferredCategories: preferredCategories,
    isComplete: isComplete,
    isNewAccount: true,
  );
}
