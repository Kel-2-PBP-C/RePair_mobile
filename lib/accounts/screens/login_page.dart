import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/accounts/widgets/brand.dart';
import 'package:repair_mobile/accounts/widgets/google_sign_in_button.dart';

/// The app's first screen: the web's landing look with the login form.
class LoginPage extends StatefulWidget {
  const LoginPage({
    super.key,
    required this.onSubmit,
    required this.onGoogle,
    required this.onRegister,
    required this.onOpenTerms,
    this.notice,
  });

  /// A message from the previous screen, e.g. after Hapus Akun.
  final String? notice;

  final Future<String?> Function(String username, String password) onSubmit;

  /// Returns an error message, or null when signed in or the picker closed.
  final Future<String?> Function() onGoogle;
  final VoidCallback onRegister;

  /// Opens Syarat & Ketentuan dan Kebijakan Privasi.
  final VoidCallback onOpenTerms;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _obscurePassword = true;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final error = await widget.onSubmit(_username.text.trim(), _password.text);
    if (mounted && error != null) {
      setState(() => _error = error);
    }
  }

  Future<void> _google() async {
    FocusScope.of(context).unfocus();
    final error = await widget.onGoogle();
    if (mounted) setState(() => _error = error);
  }

  @override
  Widget build(BuildContext context) {
    final compact = Brand.isCompact(context);
    final screenHeight = MediaQuery.sizeOf(context).height;

    return BrandBackdrop(
      child: Column(
        children: [
          if (widget.notice != null)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: BrandMessage(widget.notice!),
            ),
          SizedBox(height: screenHeight * (compact ? .07 : .1)),
          const BrandHeader(),
          SizedBox(height: compact ? 28 : 36),
          BrandCard(
            child: Form(
              key: _formKey,
              onChanged: () {
                if (_error != null) setState(() => _error = null);
              },
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    BrandTextField(
                      fieldKey: const ValueKey('login_username'),
                      label: 'Username atau email',
                      controller: _username,
                      autofillHints: const [AutofillHints.username],
                      textInputAction: TextInputAction.next,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Masukkan username.'
                          : null,
                    ),
                    SizedBox(height: compact ? 16 : 18),
                    BrandTextField(
                      fieldKey: const ValueKey('login_password'),
                      label: 'Password',
                      controller: _password,
                      obscureText: _obscurePassword,
                      autofillHints: const [AutofillHints.password],
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submit(),
                      suffixIcon: _VisibilityToggle(
                        obscured: _obscurePassword,
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                      ),
                      validator: (value) => value == null || value.isEmpty
                          ? 'Masukkan password.'
                          : null,
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 14),
                      BrandFormError(_error!),
                    ],
                    SizedBox(height: compact ? 21 : 23),
                    Center(
                      child: FractionallySizedBox(
                        widthFactor: .74,
                        child: BrandButton(
                          key: const ValueKey('login_submit'),
                          onPressed: _submit,
                          fontSize: compact ? 14 : 15,
                          child: const Text('Login'),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: BrandTextLink(
                        label: 'Belum punya akun? Register',
                        onTap: widget.onRegister,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          GoogleSignInButton(onPressed: _google),
          const SizedBox(height: 14),
          BrandConsent(onOpenTerms: widget.onOpenTerms),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

class _VisibilityToggle extends StatelessWidget {
  const _VisibilityToggle({required this.obscured, required this.onPressed});

  final bool obscured;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: obscured ? 'Tampilkan password' : 'Sembunyikan password',
      onPressed: onPressed,
      color: Brand.placeholder,
      icon: Icon(
        obscured ? Icons.visibility_outlined : Icons.visibility_off_outlined,
      ),
    );
  }
}
