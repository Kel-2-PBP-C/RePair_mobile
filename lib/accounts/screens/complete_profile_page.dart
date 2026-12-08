import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/accounts/models/account_profile.dart';
import 'package:repair_mobile/accounts/services/region_service.dart';
import 'package:repair_mobile/accounts/widgets/brand.dart';
import 'package:repair_mobile/accounts/widgets/location_picker.dart';
import 'package:repair_mobile/shared/repair_theme.dart';

/// The web's `complete_profile.html`, shown right after registering.
class CompleteProfilePage extends StatefulWidget {
  const CompleteProfilePage({
    super.key,
    required this.profile,
    required this.regions,
    required this.onSave,
    required this.onSkip,
  });

  final AccountProfile profile;
  final RegionService regions;

  /// Returns an error message, or null once saved.
  final Future<String?> Function(
    String username,
    String domicile,
    String domicileCode,
    List<String> categories,
  )
  onSave;

  /// Lewati Dulu; returns an error message, or null once skipped.
  final Future<String?> Function() onSkip;

  @override
  State<CompleteProfilePage> createState() => _CompleteProfilePageState();
}

class _CompleteProfilePageState extends State<CompleteProfilePage> {
  final _formKey = GlobalKey<FormState>();
  late final _username = TextEditingController(text: widget.profile.username);
  late final _location = TextEditingController(text: widget.profile.domicile);
  late String _domicileCode = widget.profile.domicileCode;
  late final Set<String> _chosen = {...widget.profile.preferredCategories};
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final error = await widget.onSave(
      _username.text.trim(),
      _location.text.trim(),
      _domicileCode,
      [
        for (final (value, _) in profileCategories)
          if (_chosen.contains(value)) value,
      ],
    );
    if (mounted) setState(() => _error = error);
  }

  Future<void> _skip() async {
    FocusScope.of(context).unfocus();
    final error = await widget.onSkip();
    if (mounted) setState(() => _error = error);
  }

  @override
  Widget build(BuildContext context) {
    final compact = Brand.isCompact(context);
    final isDark = RepairPalette.isDark(context);
    final ink = isDark ? RepairPalette.darkTextPrimary : Brand.profileInk;
    final height = MediaQuery.sizeOf(context).height;
    final gap = SizedBox(height: compact ? 14 : 16);

    return BrandBackdrop(
      child: Column(
        children: [
          SizedBox(height: compact ? height * .06 : 32),
          RepairBrandLogo(width: compact ? 180 : 200),
          SizedBox(height: (height * .07).clamp(24, 60)),
          BrandCard(
            padding: compact
                ? const EdgeInsets.symmetric(vertical: 24, horizontal: 20)
                : const EdgeInsets.symmetric(vertical: 28, horizontal: 24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Lengkapi Profil',
                    textAlign: TextAlign.center,
                    style: Brand.text(
                      compact ? 20 : 22,
                      FontWeight.w600,
                      color: ink,
                      height: 1.3,
                    ),
                  ),
                  SizedBox(height: compact ? 22 : 24),
                  _Label('USERNAME', compact: compact),
                  TextFormField(
                    key: const ValueKey('complete_username'),
                    controller: _username,
                    autocorrect: false,
                    autofillHints: const [AutofillHints.username],
                    textInputAction: TextInputAction.next,
                    style: Brand.text(
                      compact ? 13 : 14,
                      FontWeight.w400,
                      color: ink,
                    ),
                    cursorColor: RepairPalette.brandGreen(context),
                    decoration: Brand.profileInput(
                      compact: compact,
                      context: context,
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Masukkan username.'
                        : null,
                  ),
                  gap,
                  _Label('LOCATION', compact: compact),
                  LocationPicker(
                    key: const ValueKey('complete_location'),
                    service: widget.regions,
                    controller: _location,
                    onCodeChanged: (code) => _domicileCode = code,
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Pilih atau ketik lokasi.'
                        : null,
                  ),
                  gap,
                  _Label('KATEGORI BARANG PREFERRED', compact: compact),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (value, label) in profileCategories)
                        _CategoryChip(
                          label: label,
                          selected: _chosen.contains(value),
                          compact: compact,
                          onTap: () => setState(
                            () => _chosen.contains(value)
                                ? _chosen.remove(value)
                                : _chosen.add(value),
                          ),
                        ),
                    ],
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 14),
                    BrandFormError(_error!),
                  ],
                  SizedBox(height: (compact ? 14 : 16) + 6),
                  Center(
                    child: SizedBox(
                      width: 260,
                      child: BrandButton(
                        key: const ValueKey('complete_save'),
                        onPressed: _save,
                        fontSize: compact ? 14 : 15,
                        child: const Text('Simpan & Lanjutkan'),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Center(
                    child: TextButton(
                      key: const ValueKey('complete_skip'),
                      onPressed: _skip,
                      style: TextButton.styleFrom(
                        foregroundColor: ink,
                      ),
                      child: Text(
                        'Lewati Dulu',
                        style: Brand.text(
                          compact ? 13 : 14,
                          FontWeight.w600,
                          color: ink,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

/// `.brand-profile-field > label`: small uppercase label above a field.
class _Label extends StatelessWidget {
  const _Label(this.text, {required this.compact});

  final String text;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isDark = RepairPalette.isDark(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: Brand.text(
          compact ? 11 : 12,
          FontWeight.w600,
          color: isDark ? RepairPalette.darkTextBody : Brand.profileInk,
        ),
      ),
    );
  }
}

/// `.brand-category-chip`: outlined, or green gradient when chosen.
class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.compact,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = RepairPalette.isDark(context);
    final radius = BorderRadius.circular(8);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Ink(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: selected
                  ? null
                  : (isDark ? RepairPalette.darkInputFill : Brand.card),
              gradient: selected ? RepairPalette.primaryGradient(context) : null,
              borderRadius: radius,
              border: Border.all(
                color: selected
                    ? RepairPalette.brandGreen(context)
                    : (isDark
                        ? RepairPalette.darkBorder
                        : const Color(0xFF9B9793)),
              ),
            ),
            child: Text(
              label,
              style: Brand.text(
                compact ? 11 : 12,
                FontWeight.w600,
                color: selected
                    ? Colors.white
                    : (isDark
                        ? RepairPalette.darkTextBody
                        : Brand.profileInk),
                height: 1.3,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
