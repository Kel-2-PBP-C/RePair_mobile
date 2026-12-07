import 'dart:async';

import 'package:material_ui/material_ui.dart';
//import 'package:repair_mobile/profile-post/services/demo_profile_post_repository.dart';

import '../models/profile_post_models.dart';
//import '../services/http_profile_post_repository.dart';
import '../services/profile_post_repository.dart';
import '../theme/profile_post_theme.dart';
import '../widgets/repair_header_bar.dart';
import '../widgets/repair_toast.dart';

/// Add / Edit post form page using Photo 3's card-form layout and Django fields.
class PostFormPage extends StatefulWidget {
  const PostFormPage({
    super.key,
    required this.repository,
    required this.userSummary,
    this.initialPost,
  });

  final ProfilePostRepository repository;
  final ProfileUserSummary userSummary;
  final ProfilePost? initialPost;

  bool get isEdit => initialPost != null;

  @override
  State<PostFormPage> createState() => _PostFormPageState();
}

class _PostFormPageState extends State<PostFormPage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleCtrl;
  late final TextEditingController _thumbnailCtrl;
  late final TextEditingController _descriptionCtrl;
  late final TextEditingController _replacementCtrl;
  late final TextEditingController _locationCtrl;

  late String _locationCode;
  late String _locationLabel;
  PostCategory? _selectedCategory;
  late PostCondition _selectedCondition;

  Timer? _regionDebounce;
  List<RegionOption> _regionResults = const [];
  bool _loadingRegions = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final post = widget.initialPost;
    _titleCtrl = TextEditingController(text: post?.title ?? '');
    _thumbnailCtrl = TextEditingController(
      text: post == null || post.thumbnail == defaultPostThumbnailUrl
          ? ''
          : post.thumbnail,
    );
    _descriptionCtrl = TextEditingController(text: post?.description ?? '');
    _replacementCtrl = TextEditingController(text: post?.itemReplacement ?? '');
    _locationCode = (post?.locationCode.isNotEmpty ?? false)
        ? post!.locationCode
        : widget.userSummary.defaultLocationCode;
    _locationLabel = (post?.itemLocation.isNotEmpty ?? false)
        ? post!.itemLocation
        : widget.userSummary.defaultLocationLabel;
    _locationCtrl = TextEditingController(text: _locationLabel);
    _selectedCategory = PostCategory.fromCode(post?.categoryCode);
    _selectedCondition = post?.condition ?? PostCondition.good;
  }

  @override
  void dispose() {
    _regionDebounce?.cancel();
    _titleCtrl.dispose();
    _thumbnailCtrl.dispose();
    _descriptionCtrl.dispose();
    _replacementCtrl.dispose();
    _locationCtrl.dispose();
    super.dispose();
  }

  void _useAccountDomicile() {
    setState(() {
      _locationCode = widget.userSummary.defaultLocationCode;
      _locationLabel = widget.userSummary.defaultLocationLabel;
      _locationCtrl.text = _locationLabel;
      _regionResults = const [];
    });
  }

  void _onLocationChanged(String value) {
    _locationCode = '';
    _locationLabel = value.trim();
    _regionDebounce?.cancel();
    _regionDebounce = Timer(const Duration(milliseconds: 250), () {
      _searchRegions(value.trim());
    });
  }

  Future<void> _searchRegions(String query) async {
    setState(() => _loadingRegions = true);
    try {
      final results = await widget.repository.searchRegions(query);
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

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;

    final requiresCategory =
        !widget.isEdit ||
        (widget.initialPost?.categoryCode.isNotEmpty ?? false);
    if (requiresCategory && _selectedCategory == null) {
      showRepairToast(
        context,
        message: 'Pilih kategori barang terlebih dahulu.',
        isError: true,
      );
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isSubmitting = true);

    final draft = PostDraft(
      title: _titleCtrl.text.trim(),
      description: _descriptionCtrl.text.trim(),
      thumbnail: _thumbnailCtrl.text.trim(),
      itemLocation: _locationCtrl.text.trim(),
      locationCode: _locationCode,
      category: _selectedCategory?.code ?? '',
      condition: _selectedCondition,
      itemReplacement: _replacementCtrl.text.trim(),
    );

    try {
      final savedPost = widget.isEdit
          ? await widget.repository.updatePost(widget.initialPost!.id, draft)
          : await widget.repository.createPost(draft);
      if (!mounted) return;
      showRepairToast(
        context,
        message: widget.isEdit
            ? '"${savedPost.title}" berhasil diperbarui!'
            : '"${savedPost.title}" berhasil ditambahkan!',
      );
      Navigator.of(context).pop(savedPost);
    } on ProfilePostException catch (error) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      showRepairToast(context, message: error.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      showRepairToast(
        context,
        message: 'Gagal menyimpan post. Periksa koneksi Anda.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final requiresCategory =
        !widget.isEdit ||
        (widget.initialPost?.categoryCode.isNotEmpty ?? false);

    return Scaffold(
      backgroundColor: ProfilePostColors.pageBackground,
      body: Column(
        children: [
          const RepairHeaderBar(showBackButton: true, roundedBottom: true),
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.isEdit ? 'Edit Barang' : 'Tambah Barang',
                        style: const TextStyle(
                          color: ProfilePostColors.brandGreen,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
                        decoration: BoxDecoration(
                          color: ProfilePostColors.white,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: ProfilePostColors.black.withValues(
                                alpha: 0.05,
                              ),
                              blurRadius: 14,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: ProfilePostColors.pageBackground,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: ProfilePostColors.borderLight,
                                  ),
                                ),
                                child: const Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      Icons.info_outline_rounded,
                                      size: 16,
                                      color: ProfilePostColors.mutedGrey,
                                    ),
                                    SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Status otomatis Tersedia. Lokasi mengikuti domisili akun dan dapat diubah.',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: ProfilePostColors.textBody,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                              const _FieldLabel('Nama barang'),
                              TextFormField(
                                key: const ValueKey('post_form_title'),
                                controller: _titleCtrl,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                textInputAction: TextInputAction.next,
                                decoration: ProfilePostStyles.filledInput(
                                  hintText: 'Mis. Eiger Backpack 25L',
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Nama barang wajib diisi.';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),
                              const _FieldLabel('URL Foto (opsional)'),
                              TextFormField(
                                key: const ValueKey('post_form_thumbnail'),
                                controller: _thumbnailCtrl,
                                keyboardType: TextInputType.url,
                                textInputAction: TextInputAction.next,
                                decoration: ProfilePostStyles.filledInput(
                                  hintText: 'https://...',
                                ),
                                validator: (value) {
                                  final clean = (value ?? '').trim();
                                  if (clean.isEmpty) return null;
                                  final uri = Uri.tryParse(clean);
                                  if (uri == null ||
                                      !uri.hasScheme ||
                                      (uri.scheme != 'http' &&
                                          uri.scheme != 'https') ||
                                      uri.host.isEmpty) {
                                    return 'Masukkan URL foto http/https yang valid.';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),
                              const _FieldLabel('Deskripsi barang'),
                              TextFormField(
                                key: const ValueKey('post_form_description'),
                                controller: _descriptionCtrl,
                                minLines: 3,
                                maxLines: 5,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                decoration: ProfilePostStyles.filledInput(
                                  hintText: 'Jelaskan kondisi detail dan kelengkapan barang',
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Deskripsi barang wajib diisi.';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),
                              const _FieldLabel('Kategori barang'),
                              DropdownButtonFormField<PostCategory>(
                                key: const ValueKey('post_form_category'),
                                initialValue: _selectedCategory,
                                isExpanded: true,
                                decoration: ProfilePostStyles.filledInput(
                                  hintText: 'Pilih kategori',
                                ),
                                items: PostCategory.values
                                    .map(
                                      (category) => DropdownMenuItem(
                                        value: category,
                                        child: Text(
                                          category.label,
                                          style: const TextStyle(
                                            fontSize: 13.5,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) =>
                                    setState(() => _selectedCategory = value),
                                validator: (value) {
                                  if (requiresCategory && value == null) {
                                    return 'Kategori barang wajib dipilih.';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),
                              const _FieldLabel('Kondisi barang'),
                              DropdownButtonFormField<PostCondition>(
                                key: const ValueKey('post_form_condition'),
                                initialValue: _selectedCondition,
                                isExpanded: true,
                                decoration: ProfilePostStyles.filledInput(),
                                items: PostCondition.values
                                    .map(
                                      (condition) => DropdownMenuItem(
                                        value: condition,
                                        child: Text(
                                          condition.label,
                                          style: const TextStyle(
                                            fontSize: 13.5,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) {
                                  if (value != null) {
                                    setState(() => _selectedCondition = value);
                                  }
                                },
                              ),
                              const SizedBox(height: 14),
                              const _FieldLabel('Barang yang ingin didapatkan'),
                              TextFormField(
                                key: const ValueKey('post_form_replacement'),
                                controller: _replacementCtrl,
                                textInputAction: TextInputAction.next,
                                decoration: ProfilePostStyles.filledInput(
                                  hintText: 'Mis. Mouse wireless',
                                ),
                              ),
                              const SizedBox(height: 14),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Expanded(
                                    child: _FieldLabel(
                                      'Lokasi barang',
                                      bottomPadding: 0,
                                    ),
                                  ),
                                  TextButton(
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    onPressed: _useAccountDomicile,
                                    child: const Text(
                                      'Domisili akun',
                                      style: TextStyle(
                                        color: ProfilePostColors.brandGreen,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              TextFormField(
                                key: const ValueKey('post_form_location'),
                                controller: _locationCtrl,
                                onChanged: _onLocationChanged,
                                onTap: () {
                                  if (_regionResults.isEmpty) {
                                    _searchRegions(_locationCtrl.text.trim());
                                  }
                                },
                                decoration: ProfilePostStyles.filledInput(
                                  hintText: 'Ketik nama kota/kabupaten',
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Lokasi barang wajib diisi.';
                                  }
                                  return null;
                                },
                              ),
                              if (_loadingRegions)
                                const Padding(
                                  padding: EdgeInsets.only(top: 6),
                                  child: LinearProgressIndicator(minHeight: 2),
                                )
                              else if (_regionResults.isNotEmpty)
                                Container(
                                  margin: const EdgeInsets.only(top: 6),
                                  constraints: const BoxConstraints(
                                    maxHeight: 150,
                                  ),
                                  decoration: BoxDecoration(
                                    color: ProfilePostColors.offWhite,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: ProfilePostColors.borderLight,
                                    ),
                                  ),
                                  child: ListView.separated(
                                    shrinkWrap: true,
                                    itemCount: _regionResults.length,
                                    separatorBuilder: (_, _) => const Divider(
                                      height: 1,
                                      color: ProfilePostColors.borderLight,
                                    ),
                                    itemBuilder: (context, index) {
                                      final region = _regionResults[index];
                                      return ListTile(
                                        dense: true,
                                        visualDensity: VisualDensity.compact,
                                        leading: const Icon(
                                          Icons.location_on_outlined,
                                          size: 16,
                                          color: ProfilePostColors.brandGreen,
                                        ),
                                        title: Text(
                                          region.name,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                          ),
                                        ),
                                        onTap: () {
                                          setState(() {
                                            _locationCode = region.code;
                                            _locationLabel = region.name;
                                            _locationCtrl.text = region.name;
                                            _regionResults = const [];
                                          });
                                        },
                                      );
                                    },
                                  ),
                                ),
                              const SizedBox(height: 24),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  FilledButton(
                                    key: const ValueKey('post_form_cancel'),
                                    style: ProfilePostStyles.dangerButton(),
                                    onPressed: _isSubmitting
                                        ? null
                                        : () => Navigator.of(context).pop(),
                                    child: const Text('Batal'),
                                  ),
                                  const SizedBox(width: 10),
                                  FilledButton(
                                    key: const ValueKey('post_form_submit'),
                                    style: ProfilePostStyles.primaryButton(),
                                    onPressed: _isSubmitting ? null : _submit,
                                    child: Text(
                                      _isSubmitting ? 'Menyimpan...' : 'Simpan',
                                    ),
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
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text, {this.bottomPadding = 6});

  final String text;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: Text(
        text,
        style: const TextStyle(
          color: ProfilePostColors.black,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
