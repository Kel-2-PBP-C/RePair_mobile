import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/barter_details/models/bid_response.dart';
import 'package:repair_mobile/barter_details/screens/bid_repository.dart';
import 'package:repair_mobile/profile-post/models/profile_post_models.dart';
import 'package:repair_mobile/profile-post/services/profile_post_repository.dart';
import 'package:repair_mobile/profile-post/widgets/repair_toast.dart';
import 'package:repair_mobile/shared/repair_header_bar.dart';
import 'package:repair_mobile/shared/repair_theme.dart';

/// Halaman "Ajukan Penawaran" / "Ubah Penawaran". Pop dengan [Bid] bila
/// tersimpan atau `null` bila dibatalkan.
class BidFormScreen extends StatefulWidget {
  const BidFormScreen({
    super.key,
    required this.targetId,
    required this.repository,
    this.postRepository,
    this.initialBid,
  });

  final String targetId; // id barter yang ditawar
  final BidRepository repository;
  final ProfilePostRepository? postRepository;
  final Bid? initialBid;

  @override
  State<BidFormScreen> createState() => _BidFormScreenState();
}

class _BidFormScreenState extends State<BidFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _photoCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _locationCtrl = TextEditingController(text: 'Kota Depok, Jawa Barat');

  PostCategory _category = PostCategory.hobi;
  PostCondition _condition = PostCondition.good;
  String _locationCode = '3276';
  List<RegionOption> _regionSuggestions = const [];
  Timer? _regionDebounce;
  bool _locationEdited = false;
  bool _submitting = false;

  bool get _isEditing => widget.initialBid != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.initialBid;
    if (existing != null) {
      _nameCtrl.text = existing.replacementItem;
      _photoCtrl.text = existing.replacementThumbnail;
      _descCtrl.text = existing.replacementDescription;
      if (existing.replacementLocation.trim().isNotEmpty) {
        _locationCtrl.text = existing.replacementLocation.trim();
        _locationEdited = true;
      }
      if (existing.replacementLocationCode.trim().isNotEmpty) {
        _locationCode = existing.replacementLocationCode.trim();
      }
      _category =
          PostCategory.fromCode(existing.replacementCategory.trim()) ??
          PostCategory.hobi;
      _condition = _conditionFromCode(existing.condition);
    }
    _loadDefaultLocation();
  }

  Future<void> _loadDefaultLocation() async {
    final repo = widget.postRepository;
    if (repo == null) return;
    try {
      final summary = await repo.fetchUserSummary();
      if (!mounted || _locationEdited) return;
      if (summary.defaultLocationLabel.trim().isNotEmpty) {
        setState(() {
          _locationCtrl.text = summary.defaultLocationLabel.trim();
          _locationCode = summary.defaultLocationCode.trim().isNotEmpty
              ? summary.defaultLocationCode.trim()
              : _locationCode;
        });
      }
    } catch (_) {
      // Gunakan fallback lokasi bawaan bila profil belum dimuat.
    }
  }

  @override
  void dispose() {
    _regionDebounce?.cancel();
    _nameCtrl.dispose();
    _photoCtrl.dispose();
    _descCtrl.dispose();
    _locationCtrl.dispose();
    super.dispose();
  }

  PostCondition _conditionFromCode(String? code) {
    final normalized = (code ?? '').trim().toUpperCase();
    if (normalized == 'PARTS') return PostCondition.repair;
    return PostCondition.fromCode(normalized);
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

  void _onLocationChanged(String value) {
    _locationEdited = true;
    _regionDebounce?.cancel();
    final repo = widget.postRepository;
    final trimmed = value.trim();
    if (repo == null || trimmed.length < 2) {
      if (_regionSuggestions.isNotEmpty) {
        setState(() => _regionSuggestions = const []);
      }
      return;
    }

    _regionDebounce = Timer(const Duration(milliseconds: 250), () async {
      try {
        final options = await repo.searchRegions(trimmed);
        if (!mounted) return;
        setState(() => _regionSuggestions = options);
      } catch (_) {
        if (!mounted) return;
        setState(() => _regionSuggestions = const []);
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);

    final photo = _photoCtrl.text.trim();
    final location = _locationCtrl.text.trim();
    final request = BidRequest(
      target: widget.targetId,
      replacementItem: _nameCtrl.text.trim(),
      replacementDescription: _descCtrl.text.trim(),
      replacementThumbnail: photo.isEmpty ? null : photo,
      replacementCategory: _category.code,
      replacementLocation: location.isEmpty
          ? 'Kota Depok, Jawa Barat'
          : location,
      replacementLocationCode: _locationCode,
      condition: _condition.code,
    );

    try {
      final existing = widget.initialBid;
      final savedBid = existing != null && existing.id.isNotEmpty
          ? await widget.repository.updateBid(existing.id, request)
          : await widget.repository.submit(request);
      if (!mounted) return;
      Navigator.pop<Bid>(context, savedBid);
    } on BidException catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      showRepairToast(context, message: e.message, isError: true);
    }
  }

  InputDecoration _decoration(BuildContext context, {String? hintText}) {
    final isDark = RepairPalette.isDark(context);
    final borderSide = BorderSide(color: RepairPalette.border(context));
    final focusSide = BorderSide(
      color: RepairPalette.brandGreen(context),
      width: 1.5,
    );

    return InputDecoration(
      hintText: hintText,
      hintStyle: TextStyle(
        color: RepairPalette.textMuted(context),
        fontSize: 13,
      ),
      filled: true,
      fillColor: RepairPalette.inputFill(context),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: isDark ? borderSide : BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: isDark ? borderSide : BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: focusSide,
      ),
    );
  }

  Widget _label(BuildContext context, String label) {
    return Text(
      label,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: RepairPalette.textPrimary(context),
      ),
    );
  }

  Widget _field(
    BuildContext context,
    String label,
    TextEditingController ctrl, {
    Key? fieldKey,
    String? hintText,
    String? Function(String?)? validator,
    ValueChanged<String>? onChanged,
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(context, label),
          const SizedBox(height: 6),
          TextFormField(
            key: fieldKey,
            controller: ctrl,
            enabled: !_submitting,
            maxLines: maxLines,
            minLines: maxLines,
            keyboardType: keyboardType,
            validator: validator,
            onChanged: onChanged,
            style: TextStyle(
              color: RepairPalette.textPrimary(context),
              fontSize: 14,
            ),
            decoration: _decoration(context, hintText: hintText),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
    );
    final isDark = RepairPalette.isDark(context);
    final scaffoldBg = RepairPalette.scaffoldBg(context);
    final surface = RepairPalette.surface(context);
    final border = RepairPalette.border(context);
    final headingColor = RepairPalette.brandGreen(context);

    return Scaffold(
      backgroundColor: scaffoldBg,
      appBar: const RepairHeaderBar(showBackButton: true, roundedBottom: true),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _isEditing ? 'Ubah Penawaran' : 'Ajukan Penawaran',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: headingColor,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: isDark ? 0.28 : 0.05,
                      ),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _field(
                        context,
                        'Nama barang',
                        _nameCtrl,
                        fieldKey: const ValueKey('bid_form_name'),
                        hintText: 'Contoh: Kamera Mirrorless',
                        validator: (v) => _required(v, 'Nama barang'),
                      ),
                      _field(
                        context,
                        'URL Foto (opsional)',
                        _photoCtrl,
                        fieldKey: const ValueKey('bid_form_photo'),
                        hintText: 'https://...',
                        validator: _validateUrl,
                        keyboardType: TextInputType.url,
                      ),
                      _field(
                        context,
                        'Deskripsi barang',
                        _descCtrl,
                        fieldKey: const ValueKey('bid_form_description'),
                        hintText: 'Jelaskan kondisi dan kelengkapan barang',
                        maxLines: 4,
                        validator: (v) => _required(v, 'Deskripsi'),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label(context, 'Kategori barang'),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<PostCategory>(
                              key: const ValueKey('bid_form_category'),
                              initialValue: _category,
                              isExpanded: true,
                              iconEnabledColor: RepairPalette.brandGreen(
                                context,
                              ),
                              dropdownColor: surface,
                              style: TextStyle(
                                color: RepairPalette.textPrimary(context),
                                fontSize: 14,
                              ),
                              decoration: _decoration(context),
                              items: PostCategory.values
                                  .map(
                                    (category) => DropdownMenuItem(
                                      value: category,
                                      child: Text(category.label),
                                    ),
                                  )
                                  .toList(),
                              onChanged: _submitting
                                  ? null
                                  : (value) {
                                      if (value != null) {
                                        setState(() => _category = value);
                                      }
                                    },
                            ),
                          ],
                        ),
                      ),
                      _field(
                        context,
                        'Lokasi barang',
                        _locationCtrl,
                        fieldKey: const ValueKey('bid_form_location'),
                        hintText: 'Kota Depok, Jawa Barat',
                        validator: (v) => _required(v, 'Lokasi barang'),
                        onChanged: _onLocationChanged,
                      ),
                      if (_regionSuggestions.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Material(
                            color: RepairPalette.surfaceElevated(context),
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              decoration: BoxDecoration(
                                border: Border.all(color: border),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: _regionSuggestions
                                    .take(4)
                                    .map(
                                      (option) => ListTile(
                                        dense: true,
                                        title: Text(
                                          option.name,
                                          style: TextStyle(
                                            color: RepairPalette.textPrimary(
                                              context,
                                            ),
                                            fontSize: 13,
                                          ),
                                        ),
                                        onTap: () {
                                          setState(() {
                                            _locationCtrl.text = option.name;
                                            _locationCode = option.code;
                                            _locationEdited = true;
                                            _regionSuggestions = const [];
                                          });
                                        },
                                      ),
                                    )
                                    .toList(),
                              ),
                            ),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label(context, 'Kondisi barang'),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<PostCondition>(
                              key: const ValueKey('bid_form_condition'),
                              initialValue: _condition,
                              isExpanded: true,
                              iconEnabledColor: RepairPalette.brandGreen(
                                context,
                              ),
                              dropdownColor: surface,
                              style: TextStyle(
                                color: RepairPalette.textPrimary(context),
                                fontSize: 14,
                              ),
                              decoration: _decoration(context),
                              items: PostCondition.values
                                  .map(
                                    (condition) => DropdownMenuItem(
                                      value: condition,
                                      child: Text(condition.label),
                                    ),
                                  )
                                  .toList(),
                              onChanged: _submitting
                                  ? null
                                  : (value) {
                                      if (value != null) {
                                        setState(() => _condition = value);
                                      }
                                    },
                            ),
                          ],
                        ),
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
                              backgroundColor: RepairPalette.dangerFill(
                                context,
                              ),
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
                              backgroundColor: RepairPalette.brandFill(context),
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
