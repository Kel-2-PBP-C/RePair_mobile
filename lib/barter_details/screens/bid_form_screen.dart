import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/barter_details/screens/bid_repository.dart';
import 'package:repair_mobile/barter_details/models/bid_response.dart';

const Color _green = Color(0xFF3A7D3C);
const Color _darkGreen = Color(0xFF1F5C34);
const Color _pageGrey = Color(0xFFEFEFEF);
const Color _fieldGrey = Color(0xFFE2E2E2);
const Color _textDark = Color(0xFF111111);
const Color _cancelRed = Color(0xFFC62828);

/// Halaman "Ajukan Penawaran". Pop dengan `true` kalau berhasil disimpan.
class BidFormScreen extends StatefulWidget {
  const BidFormScreen({
    super.key,
    required this.targetId,
    required this.repository,
  });

  final String targetId; // id barter yang ditawar
  final BidRepository repository;

  @override
  State<BidFormScreen> createState() => _BidFormScreenState();
}

class _BidFormScreenState extends State<BidFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _photoCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _yearCtrl = TextEditingController();
  final _percentCtrl = TextEditingController();

  bool _submitting = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _photoCtrl.dispose();
    _descCtrl.dispose();
    _yearCtrl.dispose();
    _percentCtrl.dispose();
    super.dispose();
  }

  String _conditionFrom(int? percent) {
    if (percent == null) return BidCondition.good;
    if (percent >= 95) return BidCondition.newItem;
    if (percent >= 50) return BidCondition.good;
    return BidCondition.repair;
  }

  String? _required(String? v, String label) =>
      (v == null || v.trim().isEmpty) ? '$label wajib diisi' : null;

  String? _validateUrl(String? v) {
    final text = v?.trim() ?? '';
    if (text.isEmpty) return null;
    final uri = Uri.tryParse(text);
    final ok =
        uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
    return ok ? null : 'URL tidak valid (harus diawali http/https)';
  }

  String? _validateYear(String? v) {
    final text = v?.trim() ?? '';
    if (text.isEmpty) return null;
    final year = int.tryParse(text);
    if (year == null) return 'Tahun harus berupa angka';
    if (year < 1900 || year > DateTime.now().year) {
      return 'Tahun harus antara 1900 dan ${DateTime.now().year}';
    }
    return null;
  }

  String? _validatePercent(String? v) {
    final text = v?.trim() ?? '';
    if (text.isEmpty) return null;
    final p = int.tryParse(text);
    if (p == null || p < 0 || p > 100) return 'Isi angka 0 sampai 100';
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);

    final percent = int.tryParse(_percentCtrl.text.trim());
    final photo = _photoCtrl.text.trim();

    try {
      await widget.repository.submit(
        BidRequest(
          target: widget.targetId,
          replacementItem: _nameCtrl.text.trim(),
          replacementDescription: _descCtrl.text.trim(),
          replacementThumbnail: photo.isEmpty ? null : photo,
          itemYear: int.tryParse(_yearCtrl.text.trim()),
          conditionPercentage: percent,
          condition: _conditionFrom(percent),
        ),
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } on BidException catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  InputDecoration get _decoration => InputDecoration(
    filled: true,
    fillColor: _fieldGrey,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(6),
      borderSide: BorderSide.none,
    ),
  );

  Widget _field(
    String label,
    TextEditingController ctrl, {
    String? Function(String?)? validator,
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: _textDark,
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: ctrl,
            enabled: !_submitting,
            maxLines: maxLines,
            minLines: maxLines,
            keyboardType: keyboardType,
            validator: validator,
            decoration: _decoration,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(4),
    );

    return Scaffold(
      backgroundColor: _pageGrey,
      // TODO: pasang header logo RePair
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Ajukan Penawaran',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: _darkGreen,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _field(
                        'Nama barang',
                        _nameCtrl,
                        validator: (v) => _required(v, 'Nama barang'),
                      ),
                      _field(
                        'URL Foto',
                        _photoCtrl,
                        validator: _validateUrl,
                        keyboardType: TextInputType.url,
                      ),
                      _field(
                        'Deskripsi barang',
                        _descCtrl,
                        maxLines: 4,
                        validator: (v) => _required(v, 'Deskripsi'),
                      ),
                      _field(
                        'Tahun barang',
                        _yearCtrl,
                        validator: _validateYear,
                        keyboardType: TextInputType.number,
                      ),
                      _field(
                        'Kondisi barang (dalam persentase)',
                        _percentCtrl,
                        validator: _validatePercent,
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          ElevatedButton(
                            onPressed: _submitting
                                ? null
                                : () => Navigator.pop(context),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _cancelRed,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: shape,
                            ),
                            child: const Text('Batal'),
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton(
                            onPressed: _submitting ? null : _submit,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _green,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: shape,
                            ),
                            child: _submitting
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text('Simpan'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
