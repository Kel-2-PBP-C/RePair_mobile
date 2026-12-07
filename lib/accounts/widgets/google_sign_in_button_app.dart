import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/accounts/widgets/brand.dart';

/// `.brand-google-button` from the web: "Lanjutkan dengan Google".
class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({super.key, required this.onPressed});

  /// Starts Google sign-in; the account picker opens from here.
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final compact = Brand.isCompact(context);
    return BrandButton(
      key: const ValueKey('google_sign_in'),
      onPressed: onPressed,
      height: compact ? 48 : 54,
      fontSize: compact ? 16 : 19,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GoogleLogo(size: compact ? 22 : 24),
          const SizedBox(width: 10),
          const Flexible(child: Text('Lanjutkan dengan Google')),
        ],
      ),
    );
  }
}
