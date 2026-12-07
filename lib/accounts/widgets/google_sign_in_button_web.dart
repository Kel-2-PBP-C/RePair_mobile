import 'dart:async';
import 'dart:math' as math;

import 'package:google_sign_in/google_sign_in.dart';
import 'package:google_sign_in_web/web_only.dart' as web;
import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/accounts/services/google_sign_in_client.dart';
import 'package:repair_mobile/accounts/widgets/brand.dart';

/// Google's own sign-in button, which the web SDK requires.
///
/// After the user picks an account, [onPressed] runs and the app sends the
/// ID token to Django, exactly like the app button on Android/iOS.
class GoogleSignInButton extends StatefulWidget {
  const GoogleSignInButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  State<GoogleSignInButton> createState() => _GoogleSignInButtonState();
}

class _GoogleSignInButtonState extends State<GoogleSignInButton> {
  late final Future<void> _ready = deviceGoogleSignIn.ensureReady();
  StreamSubscription<GoogleSignInAuthenticationEvent>? _events;

  @override
  void initState() {
    super.initState();
    _ready.then((_) {
      if (!mounted) return;
      _events = GoogleSignIn.instance.authenticationEvents.listen((event) {
        if (event is GoogleSignInAuthenticationEventSignIn && mounted) {
          widget.onPressed();
        }
      }, onError: (Object _) {});
    }, onError: (Object _) {});
  }

  @override
  void dispose() {
    _events?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _ready,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text(
            'Login Google belum tersedia. Hubungi pengelola RePair.',
            textAlign: TextAlign.center,
            style: Brand.text(12, FontWeight.w400, color: Brand.cream),
          );
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return SizedBox(height: Brand.isCompact(context) ? 48 : 54);
        }
        return LayoutBuilder(
          builder: (context, constraints) => Center(
            key: const ValueKey('google_sign_in'),
            child: web.renderButton(
              configuration: web.GSIButtonConfiguration(
                theme: web.GSIButtonTheme.filledBlack,
                size: web.GSIButtonSize.large,
                text: web.GSIButtonText.continueWith,
                shape: web.GSIButtonShape.rectangular,
                logoAlignment: web.GSIButtonLogoAlignment.center,
                // Google caps the button width at 400px.
                minimumWidth: math.min(constraints.maxWidth, 400),
                locale: 'id',
              ),
            ),
          ),
        );
      },
    );
  }
}
