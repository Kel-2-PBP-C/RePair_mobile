import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/accounts/models/account_profile.dart';
import 'package:repair_mobile/accounts/widgets/account_page_layout.dart';

class ProfileFormPage extends StatefulWidget {
  const ProfileFormPage({
    super.key,
    required this.profile,
    required this.isCompleting,
    required this.onSubmit,
    required this.onBack,
  });

  final AccountProfile profile;
  final bool isCompleting;
  final Future<String?> Function(
    String fullName,
    String domicile,
    String socialContact,
  )
  onSubmit;
  final VoidCallback onBack;

  @override
  State<ProfileFormPage> createState() => _ProfileFormPageState();
}

class _ProfileFormPageState extends State<ProfileFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.profile.fullName);
  late final _domicile = TextEditingController(text: widget.profile.domicile);
  late final _contact = TextEditingController(
    text: widget.profile.socialContact,
  );
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _domicile.dispose();
    _contact.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final error = await widget.onSubmit(
      _name.text.trim(),
      _domicile.text.trim(),
      _contact.text.trim(),
    );
    if (mounted && error != null) setState(() => _error = error);
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Bagian ini wajib diisi.' : null;

  @override
  Widget build(BuildContext context) {
    return AccountPageLayout(
      title: widget.isCompleting ? 'Lengkapi Profil' : 'Edit Profil',
      subtitle: 'Bantu pengguna lain mengenal dan menghubungimu untuk barter.',
      onBack: widget.onBack,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              key: const ValueKey('profile_full_name'),
              controller: _name,
              decoration: const InputDecoration(labelText: 'Nama lengkap'),
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.name],
              maxLength: 80,
              validator: _required,
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const ValueKey('profile_domicile'),
              controller: _domicile,
              decoration: const InputDecoration(
                labelText: 'Domisili',
                hintText: 'Contoh: Depok, Jawa Barat',
              ),
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              maxLength: 100,
              validator: _required,
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const ValueKey('profile_social_contact'),
              controller: _contact,
              decoration: const InputDecoration(
                labelText: 'Kontak media sosial',
                hintText: 'Contoh: Instagram @namamu',
              ),
              textInputAction: TextInputAction.done,
              maxLength: 200,
              validator: _required,
              onFieldSubmitted: (_) => _submit(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              key: const ValueKey('profile_save'),
              onPressed: _submit,
              child: const Text('Simpan Profil'),
            ),
            TextButton(onPressed: widget.onBack, child: const Text('Batal')),
          ],
        ),
      ),
    );
  }
}
