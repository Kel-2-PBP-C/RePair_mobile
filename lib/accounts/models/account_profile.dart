/// Profile information used by the accounts module.
class AccountProfile {
  const AccountProfile({
    required this.username,
    required this.email,
    this.fullName = '',
    this.domicile = '',
    this.socialContact = '',
  });

  final String username;
  final String email;
  final String fullName;
  final String domicile;
  final String socialContact;

  bool get isComplete =>
      fullName.trim().isNotEmpty &&
      domicile.trim().isNotEmpty &&
      socialContact.trim().isNotEmpty;

  AccountProfile copyWith({
    String? fullName,
    String? domicile,
    String? socialContact,
  }) {
    return AccountProfile(
      username: username,
      email: email,
      fullName: fullName ?? this.fullName,
      domicile: domicile ?? this.domicile,
      socialContact: socialContact ?? this.socialContact,
    );
  }
}
