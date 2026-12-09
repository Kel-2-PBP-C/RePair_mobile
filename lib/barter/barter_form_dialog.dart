import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/profile-post/models/profile_post_models.dart';
import 'package:repair_mobile/shared/repair_theme.dart';

import 'barter_api_service.dart';

const Color _primaryColor = Color(0xFF305D49);

/// Pilihan kondisi barang mengikuti model Django (`NEW`, `GOOD`, `REPAIR`).
const Map<String, String> barterConditionChoices = {
  'NEW': 'Baru',
  'GOOD': 'Bekas - Layak Pakai',
  'REPAIR': 'Butuh Perbaikan',
};

/// Pilihan kategori barang mengikuti `PostCategory` pada modul `profile-post`.
final Map<String, String> barterCategoryChoices = {
  for (final category in PostCategory.values) category.code: category.label,
};

/// Dialog form barang di Main Page dengan field yang selaras dengan
/// `PostFormPage` di modul `profile-post`.
///
/// [onSubmit] menerima payload JSON (nama field sesuai serializer Django)
/// dan harus melempar [BarterApiException] kalau request gagal. Dialog baru
/// ditutup setelah request berhasil, dan input tidak hilang kalau gagal.
class BarterFormDialog extends StatefulWidget {
  const BarterFormDialog({
    super.key,
    required this.title,
    required this.submitLabel,
    required this.onSubmit,
    this.initialData,
    this.userSummary,
    this.onSearchRegions,
  });

  /// Data barang lama (nama field sesuai JSON Django) untuk mode Edit.
  /// Kalau diisi, hanya field yang berubah yang dikirim ke [onSubmit].
  final Map<String, dynamic>? initialData;

  /// Ringkasan akun untuk tombol "Domisili akun" dan lokasi awal.
  final ProfileUserSummary? userSummary;

  /// Pencarian wilayah BogorTech dari repository `profile-post`.
  final Future<List<RegionOption>> Function(String query)? onSearchRegions;

  final String title;
  final String submitLabel;
  final Future<Map<String, dynamic>> Function(Map<String, dynamic> payload)
  onSubmit;

  @override
  State<BarterFormDialog> createState() => _BarterFormDialogState();
}

class _BarterFormDialogState extends State<BarterFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleCtrl;
  late final TextEditingController _thumbnailCtrl;
  late final TextEditingController _descriptionCtrl;
  late final TextEditingController _locationCtrl;
  late final TextEditingController _replacementCtrl;
  String? _category;
  String? _condition;
  late String _locationCode;
  late final String _initialThumbValue;

  Timer? _regionDebounce;
  List<RegionOption> _regionResults = const [];
  bool _loadingRegions = false;

  bool _submitting = false;
  String? _serverError;

  bool get _isEdit => widget.initialData != null;

  bool get _requiresCategory {
    if (!_isEdit) return true;
    final initialCat = (widget.initialData?['category'] ?? '').toString();
    return PostCategory.fromCode(initialCat) != null;
  }

  @override
  void initState() {
    super.initState();
    final data = widget.initialData ?? const <String, dynamic>{};
    String text(String key) => (data[key] ?? '').toString();

    final rawThumb = text('thumbnail');
    _initialThumbValue = rawThumb == defaultPostThumbnailUrl ? '' : rawThumb;

    _titleCtrl = TextEditingController(text: text('title'));
    _thumbnailCtrl = TextEditingController(text: _initialThumbValue);
    _descriptionCtrl = TextEditingController(text: text('description'));
    _replacementCtrl = TextEditingController(text: text('item_replacement'));

    final initialLocation = text('item_location');
    final initialLocationCode = text('location_code');
    if (initialLocation.isEmpty && !_isEdit && widget.userSummary != null) {
      _locationCode = widget.userSummary!.defaultLocationCode;
      _locationCtrl = TextEditingController(
        text: widget.userSummary!.defaultLocationLabel,
      );
    } else {
      _locationCode = initialLocationCode;
      _locationCtrl = TextEditingController(text: initialLocation);
    }

    final initialCategory = text('category');
    _category = PostCategory.fromCode(initialCategory)?.code;

    // Kalau data lama berisi kondisi yang tidak valid, user wajib memilih
    // ulang (tidak diganti diam-diam).
    if (!_isEdit) {
      _condition = 'GOOD';
    } else {
      final condition = text('condition');
      _condition = barterConditionChoices.containsKey(condition)
          ? condition
          : null;
    }
  }

  @override
  void dispose() {
    _regionDebounce?.cancel();
    _titleCtrl.dispose();
    _thumbnailCtrl.dispose();
    _descriptionCtrl.dispose();
    _locationCtrl.dispose();
    _replacementCtrl.dispose();
    super.dispose();
  }

  void _useAccountDomicile() {
    final summary = widget.userSummary;
    if (summary == null) return;
    setState(() {
      _locationCode = summary.defaultLocationCode;
      _locationCtrl.text = summary.defaultLocationLabel;
      _regionResults = const [];
    });
  }

  void _onLocationChanged(String value) {
    _locationCode = '';
    if (widget.onSearchRegions == null) return;
    _regionDebounce?.cancel();
    _regionDebounce = Timer(const Duration(milliseconds: 250), () {
      _searchRegions(value.trim());
    });
  }

  Future<void> _searchRegions(String query) async {
    final searcher = widget.onSearchRegions;
    if (searcher == null) return;
    setState(() => _loadingRegions = true);
    try {
      final results = await searcher(query);
      if (!mounted) return;
      setState(() {
        _regionResults = results;
        _loadingRegions = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _regionResults = const [];
        _loadingRegions = false;
      });
    }
  }

  Map<String, dynamic> _buildPayload() {
    return {
      'title': _titleCtrl.text.trim(),
      'thumbnail': _thumbnailCtrl.text.trim(),
      'description': _descriptionCtrl.text.trim(),
      'category': _category ?? '',
      'condition': _condition,
      'item_location': _locationCtrl.text.trim(),
      'location_code': _locationCode,
      'item_replacement': _replacementCtrl.text.trim(),
    };
  }

  /// Mode Edit: ambil hanya field yang nilainya berbeda dari data lama.
  Map<String, dynamic> _changedFields(Map<String, dynamic> payload) {
    final initial = widget.initialData;
    if (initial == null) return payload;
    final changes = <String, dynamic>{};
    payload.forEach((key, value) {
      final oldValue = key == 'thumbnail'
          ? _initialThumbValue
          : (initial[key] ?? '').toString();
      if (oldValue != (value ?? '').toString()) {
        changes[key] = value;
      }
    });
    if (changes.containsKey('item_location') &&
        !changes.containsKey('location_code')) {
      changes['location_code'] = payload['location_code'];
    }
    return changes;
  }

  Future<void> _submit() async {
    if (_submitting) return; // cegah submit ganda
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final payload = _changedFields(_buildPayload());
    if (payload.isEmpty) {
      // Tidak ada yang diubah -> tidak perlu request ke server.
      Navigator.of(context).pop();
      return;
    }

    setState(() {
      _submitting = true;
      _serverError = null;
    });

    try {
      final result = await widget.onSubmit(payload);
      if (!mounted) return;
      Navigator.of(context).pop(result);
    } on BarterApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _serverError = e.message;
      });
    }
  }

  // ---------------- Validator (mengikuti model Django) ----------------

  String? _required(String? value, String label, {int? maxLength}) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return '$label wajib diisi';
    if (maxLength != null && text.length > maxLength) {
      return 'Maksimal $maxLength karakter';
    }
    return null;
  }

  String? _validateOptionalUrl(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return null;
    if (text.length > 500) return 'Maksimal 500 karakter';
    final uri = Uri.tryParse(text);
    if (uri == null ||
        !(uri.scheme == 'http' || uri.scheme == 'https') ||
        uri.host.isEmpty) {
      return 'Masukkan URL yang valid (http/https)';
    }
    return null;
  }

  String? _validateDescription(String? value) {
    if ((value ?? '').trim().isEmpty) return 'Deskripsi wajib diisi';
    return null;
  }

  String? _validateReplacement(String? value) {
    if ((value ?? '').trim().length > 255) return 'Maksimal 255 karakter';
    return null;
  }

  InputDecoration _fieldDecoration(
    String label, {
    required bool isDark,
    IconData? icon,
  }) {
    if (!isDark) {
      return InputDecoration(
        labelText: label,
        prefixIcon: icon != null ? Icon(icon) : null,
      );
    }
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: RepairPalette.darkTextMuted),
      floatingLabelStyle: const TextStyle(color: RepairPalette.darkAccentGreen),
      errorStyle: const TextStyle(color: RepairPalette.darkDangerText),
      prefixIcon: icon != null
          ? Icon(icon, color: RepairPalette.darkTextMuted)
          : null,
      enabledBorder: const UnderlineInputBorder(
        borderSide: BorderSide(color: RepairPalette.darkBorder),
      ),
      focusedBorder: const UnderlineInputBorder(
        borderSide: BorderSide(color: RepairPalette.darkAccentGreen, width: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = RepairPalette.isDark(context);
    final accentColor = isDark ? RepairPalette.darkAccentGreen : _primaryColor;
    final brandFill = isDark ? RepairPalette.darkBrandFill : _primaryColor;
    final dangerColor = isDark ? RepairPalette.darkDangerText : Colors.red;
    final inputStyle = isDark
        ? const TextStyle(color: RepairPalette.darkTextPrimary)
        : null;

    return PopScope(
      canPop: !_submitting,
      child: AlertDialog(
        backgroundColor: isDark ? RepairPalette.darkSurface : Colors.white,
        title: Text(
          widget.title,
          style: TextStyle(color: accentColor, fontWeight: FontWeight.bold),
        ),
        content: SizedBox(
          width: 400,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    key: const ValueKey('barter_title'),
                    controller: _titleCtrl,
                    enabled: !_submitting,
                    style: inputStyle,
                    decoration: _fieldDecoration('Nama Barang', isDark: isDark),
                    validator: (v) =>
                        _required(v, 'Nama barang', maxLength: 255),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('barter_thumbnail'),
                    controller: _thumbnailCtrl,
                    enabled: !_submitting,
                    style: inputStyle,
                    keyboardType: TextInputType.url,
                    decoration: _fieldDecoration(
                      'URL Foto (Opsional)',
                      isDark: isDark,
                      icon: Icons.image_outlined,
                    ),
                    validator: _validateOptionalUrl,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('barter_description'),
                    controller: _descriptionCtrl,
                    enabled: !_submitting,
                    style: inputStyle,
                    decoration: _fieldDecoration(
                      'Deskripsi Barang',
                      isDark: isDark,
                    ),
                    maxLines: 3,
                    validator: _validateDescription,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    key: const ValueKey('barter_category'),
                    initialValue: _category,
                    isExpanded: true,
                    dropdownColor: isDark
                        ? RepairPalette.darkSurfaceElevated
                        : null,
                    iconEnabledColor: isDark
                        ? RepairPalette.darkTextMuted
                        : null,
                    style: inputStyle,
                    decoration: _fieldDecoration(
                      'Kategori Barang',
                      isDark: isDark,
                    ),
                    items: barterCategoryChoices.entries
                        .map(
                          (e) => DropdownMenuItem(
                            value: e.key,
                            child: Text(e.value),
                          ),
                        )
                        .toList(),
                    validator: (v) {
                      if (_requiresCategory && v == null) {
                        return 'Pilih kategori barang';
                      }
                      return null;
                    },
                    onChanged: _submitting
                        ? null
                        : (value) => setState(() => _category = value),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    key: const ValueKey('barter_condition'),
                    initialValue: _condition,
                    isExpanded: true,
                    dropdownColor: isDark
                        ? RepairPalette.darkSurfaceElevated
                        : null,
                    iconEnabledColor: isDark
                        ? RepairPalette.darkTextMuted
                        : null,
                    style: inputStyle,
                    decoration: _fieldDecoration(
                      'Kondisi Barang',
                      isDark: isDark,
                    ),
                    items: barterConditionChoices.entries
                        .map(
                          (e) => DropdownMenuItem(
                            value: e.key,
                            child: Text(e.value),
                          ),
                        )
                        .toList(),
                    validator: (v) => v == null ? 'Pilih kondisi barang' : null,
                    onChanged: _submitting
                        ? null
                        : (value) => setState(() => _condition = value),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('barter_replacement'),
                    controller: _replacementCtrl,
                    enabled: !_submitting,
                    style: inputStyle,
                    decoration: _fieldDecoration(
                      'Barang yang Diinginkan (Opsional)',
                      isDark: isDark,
                    ),
                    validator: _validateReplacement,
                  ),
                  const SizedBox(height: 12),
                  if (widget.userSummary != null)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        key: const ValueKey('barter_use_domicile'),
                        style: TextButton.styleFrom(
                          foregroundColor: accentColor,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: _submitting ? null : _useAccountDomicile,
                        child: const Text('Domisili akun'),
                      ),
                    ),
                  TextFormField(
                    key: const ValueKey('barter_location'),
                    controller: _locationCtrl,
                    enabled: !_submitting,
                    style: inputStyle,
                    onChanged: _onLocationChanged,
                    onTap: () {
                      if (widget.onSearchRegions != null &&
                          _regionResults.isEmpty) {
                        _searchRegions(_locationCtrl.text.trim());
                      }
                    },
                    decoration: _fieldDecoration(
                      'Lokasi Barang',
                      isDark: isDark,
                      icon: Icons.location_on_outlined,
                    ),
                    validator: (v) =>
                        _required(v, 'Lokasi barang', maxLength: 150),
                  ),
                  if (_loadingRegions)
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: LinearProgressIndicator(minHeight: 2),
                    )
                  else if (_regionResults.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(top: 6),
                      constraints: const BoxConstraints(maxHeight: 140),
                      child: Material(
                        color: isDark
                            ? RepairPalette.darkInputFill
                            : Colors.grey.shade100,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: BorderSide(
                            color: isDark
                                ? RepairPalette.darkBorder
                                : Colors.grey.shade300,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (
                                var i = 0;
                                i < _regionResults.length;
                                i++
                              ) ...[
                                if (i > 0)
                                  Divider(
                                    height: 1,
                                    color: isDark
                                        ? RepairPalette.darkBorder
                                        : Colors.grey.shade300,
                                  ),
                                ListTile(
                                  dense: true,
                                  visualDensity: VisualDensity.compact,
                                  leading: Icon(
                                    Icons.location_on_outlined,
                                    size: 16,
                                    color: accentColor,
                                  ),
                                  title: Text(
                                    _regionResults[i].name,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: isDark
                                          ? RepairPalette.darkTextPrimary
                                          : Colors.black87,
                                    ),
                                  ),
                                  onTap: () {
                                    final region = _regionResults[i];
                                    setState(() {
                                      _locationCode = region.code;
                                      _locationCtrl.text = region.name;
                                      _regionResults = const [];
                                    });
                                  },
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  if (_serverError != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      key: const ValueKey('barter_form_error'),
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isDark
                            ? RepairPalette.darkDangerSoft
                            : Colors.red.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: isDark
                            ? Border.all(color: RepairPalette.darkDangerLine)
                            : null,
                      ),
                      child: Text(
                        _serverError ?? '',
                        style: TextStyle(color: dangerColor),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            style: isDark
                ? TextButton.styleFrom(
                    foregroundColor: RepairPalette.darkTextBody,
                  )
                : null,
            onPressed: _submitting ? null : () => Navigator.of(context).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: brandFill,
              foregroundColor: Colors.white,
            ),
            onPressed: _submitting ? null : _submit,
            child: _submitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(widget.submitLabel),
          ),
        ],
      ),
    );
  }
}
