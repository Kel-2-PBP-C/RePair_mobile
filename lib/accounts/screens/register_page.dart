import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/accounts/widgets/brand.dart';
import 'package:repair_mobile/accounts/widgets/google_sign_in_button.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({
    super.key,
    required this.onSubmit,
    required this.onGoogle,
    required this.onLogin,
    required this.onOpenTerms,
  });

  final Future<String?> Function(String username, String email, String password)
  onSubmit;

  /// Returns an error message, or null when signed in or the picker closed.
  final Future<String?> Function() onGoogle;
  final VoidCallback onLogin;

  /// Opens Syarat & Ketentuan dan Kebijakan Privasi.
  final VoidCallback onOpenTerms;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmation = true;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final error = await widget.onSubmit(
      _username.text.trim(),
      _email.text.trim(),
      _password.text,
    );
    if (mounted && error != null) {
      setState(() => _error = error);
    }
  }

  Future<void> _google() async {
    FocusScope.of(context).unfocus();
    final error = await widget.onGoogle();
    if (mounted) setState(() => _error = error);
  }

  Widget _visibilityToggle(
    String label,
    bool obscured,
    VoidCallback onPressed,
  ) {
    return IconButton(
      tooltip: obscured ? 'Tampilkan $label' : 'Sembunyikan $label',
      onPressed: onPressed,
      color: Brand.placeholder,
      icon: Icon(
        obscured ? Icons.visibility_outlined : Icons.visibility_off_outlined,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final compact = Brand.isCompact(context);
    final gap = SizedBox(height: compact ? 16 : 18);

    return BrandBackdrop(
      child: Column(
        children: [
          SizedBox(height: compact ? 32 : 48),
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
                      fieldKey: const ValueKey('register_username'),
                      label: 'Username',
                      controller: _username,
                      autofillHints: const [AutofillHints.newUsername],
                      textInputAction: TextInputAction.next,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Masukkan username.'
                          : null,
                    ),
                    gap,
                    BrandTextField(
                      fieldKey: const ValueKey('register_email'),
                      label: 'Email',
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      textInputAction: TextInputAction.next,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Masukkan email.';
                        }
                        if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                            .hasMatch(value.trim())) {
                          return 'Masukkan alamat email yang valid.';
                        }
                        return null;
                      },
                    ),
                    gap,
                    BrandTextField(
                      fieldKey: const ValueKey('register_password'),
                      label: 'Password',
                      controller: _password,
                      obscureText: _obscurePassword,
                      autofillHints: const [AutofillHints.newPassword],
                      textInputAction: TextInputAction.next,
                      suffixIcon: _visibilityToggle(
                        'password',
                        _obscurePassword,
                        () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                      ),
                      validator: (value) => value == null || value.length < 8
                          ? 'Password minimal 8 karakter.'
                          : null,
                    ),
                    gap,
                    BrandTextField(
                      fieldKey: const ValueKey('register_confirm_password'),
                      label: 'Konfirmasi password',
                      controller: _confirmPassword,
                      obscureText: _obscureConfirmation,
                      autofillHints: const [AutofillHints.newPassword],
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submit(),
                      suffixIcon: _visibilityToggle(
                        'konfirmasi password',
                        _obscureConfirmation,
                        () => setState(
                          () => _obscureConfirmation = !_obscureConfirmation,
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Ulangi password.';
                        }
                        return value != _password.text
                            ? 'Konfirmasi password belum sama.'
                            : null;
                      },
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
                          key: const ValueKey('register_submit'),
                          onPressed: _submit,
                          fontSize: compact ? 14 : 15,
                          child: const Text('Register'),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: BrandTextLink(
                        label: 'Sudah punya akun? Login',
                        onTap: widget.onLogin,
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
