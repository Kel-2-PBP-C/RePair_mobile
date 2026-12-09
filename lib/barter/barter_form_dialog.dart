import 'package:flutter/material.dart';

import 'barter_api_service.dart';

const Color _primaryColor = Color(0xFF305D49);

/// Pilihan sesuai model Django `Barter.ConditionChoices`.
const Map<String, String> barterConditionChoices = {
  'NEW': 'Baru',
  'GOOD': 'Bekas - Layak Pakai',
  'REPAIR': 'Butuh Perbaikan',
};

/// Pilihan sesuai model Django `Barter.ShippingChoices`.
const Map<String, String> barterShippingChoices = {
  'COD': 'COD / Temu Langsung',
  'PACKAGED': 'Dipaketkan',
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
  String? _shipping;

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
    _percentageCtrl =
        TextEditingController(text: text('condition_percentage'));
    _locationCtrl = TextEditingController(text: text('item_location'));
    _replacementCtrl = TextEditingController(text: text('item_replacement'));

    // Kalau data lama berisi kategori yang tidak valid, user wajib memilih
    // ulang (tidak diganti diam-diam).
    if (widget.initialData == null) {
      _condition = 'GOOD';
      _shipping = 'COD';
    } else {
      final condition = text('condition');
      final shipping = text('shipping_method');
      _condition =
          barterConditionChoices.containsKey(condition) ? condition : null;
      _shipping =
          barterShippingChoices.containsKey(shipping) ? shipping : null;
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
      'shipping_method': _shipping,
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
      if ((initial[key] ?? '').toString() != value.toString()) {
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
    if ((value ?? '').trim().length < 5) return 'Minimal 5 karakter';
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

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_submitting,
      child: AlertDialog(
        backgroundColor: Colors.white,
        title: Text(
          widget.title,
          style: const TextStyle(
            color: _primaryColor,
            fontWeight: FontWeight.bold,
          ),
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
                    decoration: const InputDecoration(
                      labelText: 'Nama Barang',
                    ),
                    validator: (v) =>
                        _required(v, 'Nama barang', maxLength: 255),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('barter_thumbnail'),
                    controller: _thumbnailCtrl,
                    enabled: !_submitting,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      labelText: 'URL Foto Barang',
                      prefixIcon: Icon(Icons.image_outlined),
                    ),
                    validator: _validateUrl,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('barter_description'),
                    controller: _descriptionCtrl,
                    enabled: !_submitting,
                    decoration: const InputDecoration(
                      labelText: 'Deskripsi Barang',
                    ),
                    maxLines: 3,
                    validator: _validateDescription,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('barter_year'),
                    controller: _yearCtrl,
                    enabled: !_submitting,
                    decoration: const InputDecoration(
                      labelText: 'Tahun Barang',
                    ),
                    keyboardType: TextInputType.number,
                    validator: _validateYear,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    key: const ValueKey('barter_condition'),
                    initialValue: _condition,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Kategori Kondisi',
                    ),
                    items: barterConditionChoices.entries
                        .map((e) => DropdownMenuItem(
                              value: e.key,
                              child: Text(e.value),
                            ))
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
                    decoration: const InputDecoration(
                      labelText: 'Kondisi Barang (%)',
                    ),
                    keyboardType: TextInputType.number,
                    validator: _validatePercentage,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    key: const ValueKey('barter_shipping'),
                    initialValue: _shipping,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Metode Pengiriman',
                    ),
                    items: barterShippingChoices.entries
                        .map((e) => DropdownMenuItem(
                              value: e.key,
                              child: Text(e.value),
                            ))
                        .toList(),
                    validator: (v) =>
                        v == null ? 'Pilih metode pengiriman' : null,
                    onChanged: _submitting
                        ? null
                        : (value) => setState(() => _shipping = value),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('barter_location'),
                    controller: _locationCtrl,
                    enabled: !_submitting,
                    decoration: const InputDecoration(
                      labelText: 'Lokasi Barang',
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                    validator: (v) =>
                        _required(v, 'Lokasi barang', maxLength: 100),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('barter_replacement'),
                    controller: _replacementCtrl,
                    enabled: !_submitting,
                    decoration: const InputDecoration(
                      labelText: 'Barang yang Diinginkan (Opsional)',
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
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _serverError ?? '',
                        style: const TextStyle(color: Colors.red),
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
            onPressed: _submitting ? null : () => Navigator.of(context).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryColor,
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
