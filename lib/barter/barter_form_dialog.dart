import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/shared/repair_theme.dart';

import 'barter_api_service.dart';

const Color _primaryColor = Color(0xFF305D49);

/// Pilihan sesuai model Django `Barter.ConditionChoices`.
const Map<String, String> barterConditionChoices = {
  'NEW': 'Baru',
  'GOOD': 'Bekas - Layak Pakai',
  'REPAIR': 'Butuh Perbaikan',
};

/// Dialog form barang di Main Page.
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
  });

  /// Data barang lama (nama field sesuai JSON Django) untuk mode Edit.
  /// Kalau diisi, hanya field yang berubah yang dikirim ke [onSubmit].
  final Map<String, dynamic>? initialData;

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
  late final TextEditingController _yearCtrl;
  late final TextEditingController _percentageCtrl;
  late final TextEditingController _locationCtrl;
  late final TextEditingController _replacementCtrl;
  String? _condition;

  bool _submitting = false;
  String? _serverError;

  @override
  void initState() {
    super.initState();
    final data = widget.initialData ?? const <String, dynamic>{};
    String text(String key) => (data[key] ?? '').toString();

    _titleCtrl = TextEditingController(text: text('title'));
    _thumbnailCtrl = TextEditingController(text: text('thumbnail'));
    _descriptionCtrl = TextEditingController(text: text('description'));
    _yearCtrl = TextEditingController(text: text('item_year'));
    _percentageCtrl = TextEditingController(text: text('condition_percentage'));
    _locationCtrl = TextEditingController(text: text('item_location'));
    _replacementCtrl = TextEditingController(text: text('item_replacement'));

    // Kalau data lama berisi kategori yang tidak valid, user wajib memilih
    // ulang (tidak diganti diam-diam).
    if (widget.initialData == null) {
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
    _titleCtrl.dispose();
    _thumbnailCtrl.dispose();
    _descriptionCtrl.dispose();
    _yearCtrl.dispose();
    _percentageCtrl.dispose();
    _locationCtrl.dispose();
    _replacementCtrl.dispose();
    super.dispose();
  }

  Map<String, dynamic> _buildPayload() {
    return {
      'title': _titleCtrl.text.trim(),
      'thumbnail': _thumbnailCtrl.text.trim(),
      'description': _descriptionCtrl.text.trim(),
      'item_year': int.parse(_yearCtrl.text.trim()),
      'condition': _condition,
      'condition_percentage': int.parse(_percentageCtrl.text.trim()),
      'item_location': _locationCtrl.text.trim(),
      'item_replacement': _replacementCtrl.text.trim(),
    };
  }

  /// Mode Edit: ambil hanya field yang nilainya berbeda dari data lama.
  Map<String, dynamic> _changedFields(Map<String, dynamic> payload) {
    final initial = widget.initialData;
    if (initial == null) return payload;
    final changes = <String, dynamic>{};
    payload.forEach((key, value) {
      if ((initial[key] ?? '').toString() != (value ?? '').toString()) {
        changes[key] = value;
      }
    });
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

  String? _validateUrl(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'URL foto wajib diisi';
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

  String? _validateYear(String? value) {
    final number = int.tryParse((value ?? '').trim());
    final maxYear = DateTime.now().year;
    if (number == null || number < 1900 || number > maxYear) {
      return 'Masukkan tahun 1900–$maxYear';
    }
    return null;
  }

  String? _validatePercentage(String? value) {
    final number = int.tryParse((value ?? '').trim());
    if (number == null || number < 0 || number > 100) {
      return 'Masukkan angka 0–100';
    }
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
                      'URL Foto Barang',
                      isDark: isDark,
                      icon: Icons.image_outlined,
                    ),
                    validator: _validateUrl,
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
                  TextFormField(
                    key: const ValueKey('barter_year'),
                    controller: _yearCtrl,
                    enabled: !_submitting,
                    style: inputStyle,
                    decoration: _fieldDecoration(
                      'Tahun Barang',
                      isDark: isDark,
                    ),
                    keyboardType: TextInputType.number,
                    validator: _validateYear,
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
                      'Kategori Kondisi',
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
                    validator: (v) =>
                        v == null ? 'Pilih kategori kondisi' : null,
                    onChanged: _submitting
                        ? null
                        : (value) => setState(() => _condition = value),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('barter_percentage'),
                    controller: _percentageCtrl,
                    enabled: !_submitting,
                    style: inputStyle,
                    decoration: _fieldDecoration(
                      'Kondisi Barang (%)',
                      isDark: isDark,
                    ),
                    keyboardType: TextInputType.number,
                    validator: _validatePercentage,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('barter_location'),
                    controller: _locationCtrl,
                    enabled: !_submitting,
                    style: inputStyle,
                    decoration: _fieldDecoration(
                      'Lokasi Barang',
                      isDark: isDark,
                      icon: Icons.location_on_outlined,
                    ),
                    validator: (v) =>
                        _required(v, 'Lokasi barang', maxLength: 150),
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
