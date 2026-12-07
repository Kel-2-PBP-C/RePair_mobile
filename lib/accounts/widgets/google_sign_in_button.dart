import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/accounts/widgets/brand.dart';

/// "Lanjutkan dengan Google", styled exactly like the Login button.
///
/// The same button is used on Android and the web; on the web it opens
/// Google's popup instead of the device account picker.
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
      fontSize: compact ? 14 : 15,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GoogleLogo(size: compact ? 20 : 22),
          const SizedBox(width: 10),
          const Flexible(child: Text('Lanjutkan dengan Google')),
        ],
      ),
    );
  }
}
