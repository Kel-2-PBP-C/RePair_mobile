import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/accounts/models/account_profile.dart';
import 'package:repair_mobile/accounts/widgets/account_page_layout.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({
    super.key,
    required this.profile,
    required this.onEdit,
    required this.onLogout,
  });

  final AccountProfile profile;
  final VoidCallback onEdit;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return AccountPageLayout(
      title: 'Profil & Settings',
      subtitle:
          'Kelola identitas dan informasi kontak untuk kegiatan bartermu.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(
            child: CircleAvatar(
              radius: 36,
              child: Icon(Icons.person_outline, size: 40),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            profile.fullName.isEmpty ? profile.username : profile.fullName,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 24),
          _ProfileDetail(label: 'Username', value: profile.username),
          _ProfileDetail(label: 'Email', value: profile.email),
          _ProfileDetail(label: 'Domisili', value: profile.domicile),
          _ProfileDetail(
            label: 'Kontak media sosial',
            value: profile.socialContact,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const ValueKey('profile_edit'),
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined),
            label: Text(profile.isComplete ? 'Edit Profil' : 'Lengkapi Profil'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            key: const ValueKey('account_logout'),
            onPressed: onLogout,
            icon: const Icon(Icons.logout),
            label: const Text('Logout'),
          ),
        ],
      ),
    );
  }
}

class _ProfileDetail extends StatelessWidget {
  const _ProfileDetail({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(value.isEmpty ? 'Belum diisi' : value),
        ],
      ),
    );
  }
}
