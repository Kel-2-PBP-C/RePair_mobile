/// Profile information used by the accounts module.
class AccountProfile {
  const AccountProfile({
    required this.username,
    required this.email,
    this.fullName = '',
    this.domicile = '',
    this.socialContact = '',
    this.isComplete = false,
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
        socialContact: socialContact,
        isComplete: isComplete,
      );
    }
    throw const FormatException('Format profil dari server tidak sesuai.');
  }

  final String username;
  final String email;
  final String fullName;
  final String domicile;
  final String socialContact;
  final bool isComplete;
}
