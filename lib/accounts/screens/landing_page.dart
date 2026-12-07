import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/accounts/widgets/account_page_layout.dart';

class LandingPage extends StatelessWidget {
  const LandingPage({
    super.key,
    required this.onLogin,
    required this.onRegister,
  });

  final VoidCallback onLogin;
  final VoidCallback onRegister;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AccountPageLayout(
      title: 'Barang lama, cerita baru.',
      subtitle: 'Mulai berbagi dan temukan manfaat baru bersama Re&Pair.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: CircleAvatar(
              radius: 44,
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Icon(
                Icons.swap_horiz_rounded,
                size: 48,
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Selamat datang!',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Masuk ke akunmu atau daftar untuk melengkapi profil barter.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 28),
          FilledButton(onPressed: onLogin, child: const Text('Login')),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: onRegister, child: const Text('Register')),
        ],
      ),
    );
  }
}
