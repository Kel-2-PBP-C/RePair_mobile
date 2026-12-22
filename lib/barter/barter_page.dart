import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:repair_mobile/barter_details/screens/barter_details_page.dart';
import 'package:repair_mobile/barter_details/screens/cart_repository.dart';
import 'package:repair_mobile/cart/models/cart_item.dart';
import 'package:repair_mobile/cart/screens/cart_page.dart';
import 'package:repair_mobile/cart/services/cart_store.dart' as cart_services;
import 'package:repair_mobile/profile-post/models/profile_post_models.dart';
import 'package:repair_mobile/profile-post/screens/post_form_page.dart';
import 'package:repair_mobile/profile-post/services/http_profile_post_repository.dart';
import 'package:repair_mobile/profile-post/services/profile_post_repository.dart';
import 'package:repair_mobile/shared/repair_theme.dart';

import 'barter_api_service.dart';
import 'barter_config.dart';
import 'barter_form_dialog.dart';

class BarterPage extends StatefulWidget {
  const BarterPage({
    super.key,
    this.service,
    this.baseUrl,
    this.authProvider,
    this.client,
    this.postRepository,
    this.cartRepository,
    this.cartStore,
    this.showAppBar = true,
  });

  /// Bisa diisi service lain (misalnya untuk testing). Kalau diisi,
  /// [baseUrl], [authProvider], dan [client] diabaikan.
  final BarterApiService? service;

  /// Alamat backend Django. Kalau null memakai [barterDefaultBaseUrl].
  /// Saat diintegrasikan, isi dengan `AccountApiService.baseUrl`.
  final String? baseUrl;

  /// Sesi login dari modul accounts (cookie `sessionid` + `csrftoken`).
  /// Kalau null, Main Page hanya bisa Read (Post/Edit/Hapus butuh login).
  final BarterAuthProvider? authProvider;

  /// Client HTTP opsional (misalnya `AccountApiService.moduleClient()`).
  final http.Client? client;

  /// Repository profil/post agar detail item milik pembuat bisa menampilkan
  /// aksi Lock/Edit/Hapus dengan sesi login yang sama.
  final ProfilePostRepository? postRepository;

  /// Repository backend `/api/v1/cart/` untuk tombol tambah keranjang.
  final CartRepository? cartRepository;

  /// Store keranjang lokal agar kartu pada Main Page sinkron ke tab Keranjang.
  final cart_services.CartStore? cartStore;

  /// False saat dipasang di MainShell, yang sudah punya header bersama.
  final bool showAppBar;

  @override
  State<BarterPage> createState() => _BarterPageState();
}

class _BarterPageState extends State<BarterPage> {
  static const Color primaryColor = Color(0xFF305D49);
  static const Color backgroundColor = Color(0xFFF5F7F3);

  String searchQuery = '';
  String selectedFilter = 'Semua';

  static const ProfileUserSummary _fallbackUserSummary = ProfileUserSummary(
    displayName: 'Pengguna RePair',
    defaultLocationCode: '3276',
    defaultLocationLabel: 'Kota Depok, Jawa Barat',
  );

  // CREATE: buka PostFormPage bila PostRepository tersedia, atau BarterFormDialog.
  Future<void> showAddDialog() async {
    final auth = await _service.currentAuth();
    if (!mounted) return;
    final repo = widget.postRepository;
    if (auth == null && (widget.authProvider != null || repo == null)) {
      _showSnackBar('Silakan login terlebih dahulu untuk memposting barang.');
      return;
    }

    if (repo != null) {
      final summary = await _ensureUserSummary() ?? _fallbackUserSummary;
      if (!mounted) return;
      final created = await Navigator.of(context).push<ProfilePost>(
        MaterialPageRoute(
          builder: (_) => PostFormPage(repository: repo, userSummary: summary),
        ),
      );
      if (created != null && mounted) {
        setState(() => selectedFilter = 'Semua');
        await fetchBarters();
      }
      return;
    }

    final created = await showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => BarterFormDialog(
        title: 'Post Barang',
        submitLabel: 'Post Barang',
        onSubmit: _submitCreate,
      ),
    );
    if (created == null || !mounted) return;

    setState(() => selectedFilter = 'Semua');
    _showSnackBar('Barang berhasil diposting');
    // Ambil ulang dari Django supaya daftar sama persis dengan database.
    await fetchBarters();
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  // UPDATE: buka PostFormPage atau BarterFormDialog (hanya untuk pemilik barang).
  Future<void> showEditDialog(Map<String, dynamic> item) async {
    final id = item['id']?.toString() ?? '';
    final repo = widget.postRepository;
    if (repo != null) {
      var post = item['post'] is ProfilePost
          ? item['post'] as ProfilePost
          : null;
      if (post == null && id.isNotEmpty) {
        try {
          post = await repo.fetchPostDetail(id);
        } catch (_) {
          post = null;
        }
      }
      if (!mounted) return;
      if (post != null) {
        final summary = await _ensureUserSummary() ?? _fallbackUserSummary;
        if (!mounted) return;
        final updated = await Navigator.of(context).push<ProfilePost>(
          MaterialPageRoute(
            builder: (_) => PostFormPage(
              repository: repo,
              userSummary: summary,
              initialPost: post,
            ),
          ),
        );
        if (updated != null && mounted) {
          await fetchBarters();
        }
        return;
      }
    }

    final raw = item['raw'];
    if (id.isEmpty || raw is! Map<String, dynamic>) {
      _showSnackBar('Data barang tidak lengkap, tidak bisa diedit.');
      return;
    }

    final summary = await _ensureUserSummary();
    if (!mounted) return;

    final updated = await showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => BarterFormDialog(
        title: 'Edit Barang',
        submitLabel: 'Simpan Perubahan',
        initialData: raw,
        userSummary: summary,
        onSearchRegions: widget.postRepository?.searchRegions,
        onSubmit: (changes) => _submitUpdate(item, raw, changes),
      ),
    );
    // null = dibatalkan atau tidak ada perubahan -> data tidak berubah.
    if (updated == null || !mounted) return;

    _showSnackBar('Barang berhasil diperbarui');
    await fetchBarters();
  }

  /// Tombol Edit/Delete hanya untuk pemilik. Main Page juga menyembunyikan
  /// barang milik pembuat saat user sudah login.
  bool _canModify(Map<String, dynamic> item) => _isOwnItem(item);

  bool _isOwnItem(Map<String, dynamic> item, {String? username}) {
    if (item['is_owner'] == true) return true;
    final effectiveUsername = username ?? _currentUsername;
    return effectiveUsername != null &&
        effectiveUsername.isNotEmpty &&
        item['owner_username'] == effectiveUsername;
  }

  // DELETE: dialog konfirmasi -> DELETE ke Django (hanya untuk pemilik).
  Future<void> showDeleteDialog(Map<String, dynamic> item) async {
    final id = item['id']?.toString() ?? '';
    if (id.isEmpty) {
      _showSnackBar('Data barang tidak lengkap, tidak bisa dihapus.');
      return;
    }

    var deleting = false;
    String? deleteError;

    final deleted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            Future<void> confirmDelete() async {
              if (deleting) return; // cegah request ganda
              setDialogState(() {
                deleting = true;
                deleteError = null;
              });
              try {
                await _submitDelete(id);
                if (!dialogContext.mounted) return;
                Navigator.pop(dialogContext, true);
              } on BarterApiException catch (e) {
                if (!dialogContext.mounted) return;
                setDialogState(() {
                  deleting = false;
                  deleteError = e.message;
                });
              }
            }

            final isDark = RepairPalette.isDark(dialogContext);
            final dangerColor = isDark
                ? RepairPalette.darkDangerText
                : Colors.red;
            final dangerFill = isDark
                ? RepairPalette.darkDangerFill
                : Colors.red;

            return PopScope(
              canPop: !deleting,
              child: AlertDialog(
                backgroundColor: isDark
                    ? RepairPalette.darkSurface
                    : Colors.white,
                title: Text(
                  'Hapus Barang',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: dangerColor,
                  ),
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Apakah kamu yakin ingin menghapus ${item['name']}?',
                      style: isDark
                          ? const TextStyle(color: RepairPalette.darkTextBody)
                          : null,
                    ),
                    if (deleteError != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        deleteError ?? '',
                        style: TextStyle(color: dangerColor),
                      ),
                    ],
                  ],
                ),
                actions: [
                  TextButton(
                    style: isDark
                        ? TextButton.styleFrom(
                            foregroundColor: RepairPalette.darkTextBody,
                          )
                        : null,
                    onPressed: deleting
                        ? null
                        : () => Navigator.pop(dialogContext, false),
                    child: const Text('Batal'),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: dangerFill,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: deleting ? null : confirmDelete,
                    child: deleting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Hapus'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    // Batal / gagal -> daftar tidak diubah sama sekali.
    if (deleted != true || !mounted) return;

    _showSnackBar('Barang berhasil dihapus');
    await fetchBarters();
  }

  // Data sekarang diambil dari Django (bukan data statis lagi).
  final List<Map<String, dynamic>> items = [];
  bool isLoading = true;
  String? errorMessage;
  String? _currentUsername;
  ProfileUserSummary? _userSummary;
  bool _usingPostFallback = false;
  final Set<String> _addingToCartIds = {};

  late final BarterApiService _service;
  late final CartRepository _cartRepository;
  http.Client? _ownedCartClient;

  cart_services.CartStore get _cartStore =>
      widget.cartStore ?? cart_services.cartStore;

  @override
  void initState() {
    super.initState();
    final httpRepo = widget.postRepository is HttpProfilePostRepository
        ? widget.postRepository as HttpProfilePostRepository
        : null;
    final sharedClient = widget.client ?? httpRepo?.sessionClient;
    final resolvedBaseUrl =
        widget.baseUrl ?? httpRepo?.baseUrl ?? barterDefaultBaseUrl;
    _service =
        widget.service ??
        BarterApiService(
          client: sharedClient ?? _createHttpClient(),
          baseUrl: resolvedBaseUrl,
          authProvider: widget.authProvider,
        );
    if (widget.cartRepository != null) {
      _cartRepository = widget.cartRepository!;
    } else {
      final cartClient = sharedClient ?? _createHttpClient();
      if (sharedClient == null) {
        _ownedCartClient = cartClient;
      }
      _cartRepository = CartRepository(
        baseUrl: widget.service?.baseUrl ?? resolvedBaseUrl,
        client: cartClient,
      );
    }
    fetchBarters();
  }

  @override
  void dispose() {
    // Hanya tutup client jika dibuat sendiri oleh halaman ini.
    if (widget.service == null &&
        widget.client == null &&
        widget.postRepository is! HttpProfilePostRepository) {
      _service.close();
    }
    _ownedCartClient?.close();
    super.dispose();
  }

  static http.Client _createHttpClient() {
    final client = http.Client();
    if (kIsWeb) {
      // Di web, cookie sesi Django hanya ikut terkirim kalau
      // withCredentials aktif (sama seperti session_client_web milik accounts).
      (client as dynamic).withCredentials = true;
    }
    return client;
  }

  int? _toIntOrNull(dynamic value) {
    if (value is int) return value;
    return int.tryParse((value ?? '').toString());
  }

  String _resolveThumbnailUrl(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final base = _service.baseUrl;
    return trimmed.startsWith('/') ? '$base$trimmed' : '$base/$trimmed';
  }

  // Ubah JSON dari Django ke bentuk Map yang dipakai UI halaman ini.
  Map<String, dynamic> _fromJson(Map<String, dynamic> json) {
    final thumbnail = _resolveThumbnailUrl(
      (json['thumbnail'] ?? '').toString(),
    );
    return {
      'id': (json['id'] ?? '').toString(),
      'owner_username': (json['owner_username'] ?? '').toString(),
      'is_owner': json['is_owner'] == true,
      'name': (json['title'] ?? '').toString(),
      'description': (json['description'] ?? '').toString(),
      // null = persentase belum diisi (boleh kosong di model Django terbaru).
      'condition': _toIntOrNull(json['condition_percentage']),
      'condition_label': json['condition'],
      'year': _toIntOrNull(json['item_year']),
      'thumbnail': thumbnail,
      'replacement': (json['item_replacement'] ?? '').toString(),
      'location': (json['item_location'] ?? '').toString(),
      'status': json['status'],
      'raw': {...json, if (thumbnail.isNotEmpty) 'thumbnail': thumbnail},
    };
  }

  Future<ProfileUserSummary?> _ensureUserSummary() async {
    if (_userSummary != null) return _userSummary;
    final repo = widget.postRepository;
    if (repo == null) return null;
    try {
      final summary = await repo.fetchUserSummary();
      if (mounted) _userSummary = summary;
      return summary;
    } catch (_) {
      return null;
    }
  }

  bool _shouldFallback(BarterApiException e) =>
      widget.postRepository != null &&
      (e.statusCode == 404 || e.statusCode == null);

  Map<String, dynamic> _profilePostToRawJson(
    ProfilePost post, {
    String? ownerUsername,
  }) {
    return {
      'id': post.id,
      'owner': post.ownerId,
      'owner_username': ownerUsername ?? _currentUsername ?? '',
      'is_owner': true,
      'title': post.title,
      'description': post.description,
      'thumbnail': post.thumbnail,
      'item_location': post.itemLocation,
      'location_code': post.locationCode,
      'category': post.categoryCode,
      'condition': post.condition.code,
      'item_replacement': post.itemReplacement,
      'status': post.status.code,
    };
  }

  Map<String, dynamic> _fromForumJson(
    Map<String, dynamic> json, {
    String? ownerUsername,
  }) {
    final id = (json['id'] ?? '').toString();
    final owner = (json['owner'] ?? json['owner_username'] ?? '').toString();
    final isOwner =
        json['is_owner'] == true ||
        (ownerUsername != null &&
            ownerUsername.isNotEmpty &&
            owner == ownerUsername);
    final title = (json['title'] ?? '').toString();
    final ownerContact = (json['owner_contact'] ?? '').toString().trim();
    final thumbnail = _resolveThumbnailUrl(
      (json['thumbnail'] ?? '').toString(),
    );
    final conditionCode = (json['condition'] ?? '').toString().trim();
    final conditionLabel = (json['condition_label'] ?? '').toString().trim();
    final location = (json['location'] ?? json['item_location'] ?? '')
        .toString();
    final locationCode = (json['location_code'] ?? '').toString();
    final categoryCode = (json['category_code'] ?? json['category'] ?? '')
        .toString();
    final categoryLabel = (json['category_label'] ?? '').toString();
    final preferredBarter =
        (json['preferred_barter'] ?? json['item_replacement'] ?? '').toString();
    final statusLabel = (json['status'] ?? 'Tersedia').toString();
    final rawDescription = (json['description'] ?? '').toString().trim();
    final fallbackDescParts = [
      if (categoryLabel.isNotEmpty) 'Kategori: $categoryLabel',
      if (preferredBarter.isNotEmpty) 'Ingin tukar: $preferredBarter',
      if (location.isNotEmpty) 'Lokasi: $location',
    ];
    final description = rawDescription.isNotEmpty
        ? rawDescription
        : fallbackDescParts.join(' • ');
    final effectiveConditionLabel = conditionCode.isNotEmpty
        ? conditionCode
        : conditionLabel;
    final raw = {
      'id': id,
      'source': 'forum',
      'owner_username': owner,
      if (ownerContact.isNotEmpty) 'owner_contact': ownerContact,
      'is_owner': isOwner,
      'title': title,
      'description': description,
      'thumbnail': thumbnail,
      'condition': effectiveConditionLabel,
      'condition_label': conditionLabel,
      'item_location': location,
      'location_code': locationCode,
      'category': categoryCode,
      'category_label': categoryLabel,
      'item_replacement': preferredBarter,
      'status': 'AVAILABLE',
      'status_label': statusLabel,
    };
    return {
      'id': id,
      'owner_username': owner,
      'is_owner': isOwner,
      'name': title,
      'description': description,
      'condition': null,
      'condition_label': effectiveConditionLabel,
      'year': null,
      'thumbnail': thumbnail,
      'replacement': preferredBarter,
      'location': location,
      'status': statusLabel,
      'raw': raw,
    };
  }

  Future<List<Map<String, dynamic>>> _fetchMarketplaceFromPosts(
    ProfilePostRepository repo,
    BarterAuth? auth,
  ) async {
    final List<Map<String, dynamic>> forumRaw;
    try {
      forumRaw = await _service.fetchForumPosts();
    } on BarterApiException catch (e) {
      if (repo is HttpProfilePostRepository) {
        throw ProfilePostException(
          e.message,
          statusCode: e.statusCode,
          isAuthError: e.statusCode == 401 || e.statusCode == 403,
        );
      }
      // Pengujian lokal dengan DemoProfilePostRepository hanya berisi post milik pembuat.
      return const [];
    }

    final marketplace = <Map<String, dynamic>>[];
    final seenIds = <String>{};
    for (final raw in forumRaw) {
      final forumItem = _fromForumJson(raw, ownerUsername: auth?.username);
      final id = forumItem['id']?.toString() ?? '';
      if (id.isEmpty || !seenIds.add(id)) continue;
      if (_isOwnItem(forumItem, username: auth?.username)) continue;
      marketplace.add(forumItem);
    }
    return marketplace;
  }

  PostDraft _draftFromBarterPayload(
    Map<String, dynamic> payload, {
    ProfilePost? basePost,
    Map<String, dynamic>? rawFallback,
  }) {
    String pickText(String key, String? baseValue) {
      if (payload.containsKey(key) && payload[key] != null) {
        return payload[key].toString();
      }
      if (baseValue != null && baseValue.isNotEmpty) return baseValue;
      return (rawFallback?[key] ?? '').toString();
    }

    final rawCategory = pickText('category', basePost?.categoryCode).trim();
    final resolvedCategory =
        PostCategory.fromCode(rawCategory)?.code ?? PostCategory.hobi.code;

    return PostDraft(
      title: pickText('title', basePost?.title),
      description: pickText('description', basePost?.description),
      thumbnail: pickText('thumbnail', basePost?.thumbnail),
      itemLocation: pickText('item_location', basePost?.itemLocation),
      locationCode: pickText('location_code', basePost?.locationCode),
      category: resolvedCategory,
      condition: PostCondition.fromCode(
        pickText('condition', basePost?.condition.code),
      ),
      itemReplacement: pickText('item_replacement', basePost?.itemReplacement),
    );
  }

  Future<Map<String, dynamic>> _submitCreate(
    Map<String, dynamic> payload,
  ) async {
    final repo = widget.postRepository;
    if (!_usingPostFallback) {
      try {
        return await _service.createItem(payload);
      } on BarterApiException catch (e) {
        if (!_shouldFallback(e)) rethrow;
        _usingPostFallback = true;
      }
    }
    if (repo == null) {
      throw const BarterApiException(
        'Endpoint penambahan barang tidak ditemukan (404).',
        statusCode: 404,
      );
    }
    try {
      final created = await repo.createPost(_draftFromBarterPayload(payload));
      return _profilePostToRawJson(created);
    } on ProfilePostException catch (e) {
      throw BarterApiException(e.message, statusCode: e.statusCode);
    }
  }

  Future<Map<String, dynamic>> _submitUpdate(
    Map<String, dynamic> item,
    Map<String, dynamic> raw,
    Map<String, dynamic> changes,
  ) async {
    final id = item['id']?.toString() ?? '';
    final repo = widget.postRepository;
    final basePost = item['post'] is ProfilePost
        ? item['post'] as ProfilePost
        : null;
    if (!_usingPostFallback) {
      try {
        return await _service.updateItem(id, changes);
      } on BarterApiException catch (e) {
        if (!_shouldFallback(e)) rethrow;
        _usingPostFallback = true;
      }
    }
    if (repo == null) {
      throw const BarterApiException(
        'Barang tidak ditemukan. Mungkin sudah dihapus.',
        statusCode: 404,
      );
    }
    try {
      final updated = await repo.updatePost(
        id,
        _draftFromBarterPayload(changes, basePost: basePost, rawFallback: raw),
      );
      return _profilePostToRawJson(updated);
    } on ProfilePostException catch (e) {
      throw BarterApiException(e.message, statusCode: e.statusCode);
    }
  }

  Future<void> _submitDelete(String id) async {
    final repo = widget.postRepository;
    if (!_usingPostFallback) {
      try {
        await _service.deleteItem(id);
        return;
      } on BarterApiException catch (e) {
        if (!_shouldFallback(e)) rethrow;
        _usingPostFallback = true;
      }
    }
    if (repo == null) {
      throw const BarterApiException(
        'Barang tidak ditemukan. Mungkin sudah dihapus.',
        statusCode: 404,
      );
    }
    try {
      await repo.deletePost(id);
    } on ProfilePostException catch (e) {
      throw BarterApiException(e.message, statusCode: e.statusCode);
    }
  }

  Future<void> _openItemDetails(Map<String, dynamic> item) async {
    final id = (item['id'] ?? '').toString();
    if (id.isEmpty) return;
    final repo = widget.postRepository;
    final httpRepo = repo is HttpProfilePostRepository ? repo : null;
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => BarterDetailsPage(
          barterId: id,
          initialPost: item['post'] is ProfilePost
              ? item['post'] as ProfilePost
              : null,
          fallbackBarterItem: item,
          postRepository: repo,
          userSummary: _userSummary,
          baseUrl: httpRepo?.baseUrl ?? _service.baseUrl,
          client: httpRepo?.sessionClient ?? widget.client,
        ),
      ),
    );
    if (mounted) {
      await fetchBarters();
    }
  }

  void _openCartPage() {
    final repo = widget.postRepository;
    final httpRepo = repo is HttpProfilePostRepository ? repo : null;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CartPage(
          store: _cartStore,
          baseUrl: httpRepo?.baseUrl ?? _service.baseUrl,
          client: httpRepo?.sessionClient ?? widget.client,
        ),
      ),
    );
  }

  Future<void> _addToCart(Map<String, dynamic> item) async {
    final id = (item['id'] ?? '').toString();
    if (id.isEmpty) {
      _showSnackBar('Data barang tidak lengkap.');
      return;
    }
    if (_canModify(item)) {
      _showSnackBar('Tidak dapat menyimpan barang sendiri.');
      return;
    }

    final store = _cartStore;
    if (store.contains(id)) {
      _showSnackBar('Barang sudah ada di keranjang.');
      return;
    }
    if (_addingToCartIds.contains(id)) return;
    _addingToCartIds.add(id);

    final raw = item['raw'] is Map<String, dynamic>
        ? item['raw'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final ownerUsername = (item['owner_username'] ?? '').toString().trim();
    var ownerId = ownerUsername.isNotEmpty
        ? ownerUsername
        : (raw['owner'] ?? '').toString().trim();
    if (ownerId.isEmpty || ownerId == store.currentUserId) {
      ownerId = 'barter_owner_$id';
    }

    final categoryLabel = (raw['category_label'] ?? '').toString().trim();
    final category = categoryLabel.isNotEmpty
        ? categoryLabel
        : (raw['category'] ?? '').toString().trim();
    final conditionText = _conditionLabelText(item);

    final cartItem = CartItem(
      id: id,
      ownerId: ownerId,
      name: (item['name'] ?? '').toString(),
      description: (item['description'] ?? '').toString(),
      category: category.isNotEmpty ? category : conditionText,
      location: (item['location'] ?? '').toString(),
      condition: conditionText,
      status: (item['status'] ?? 'Tersedia').toString(),
      imageUrl: (item['thumbnail'] ?? '').toString(),
    );

    String? backendNote;
    try {
      await _cartRepository.add(id);
    } on CartException catch (e) {
      backendNote = e.message;
    } finally {
      _addingToCartIds.remove(id);
    }

    if (!mounted) return;
    final allowLocalFallback =
        backendNote == null ||
        backendNote.contains('kode 404') ||
        backendNote.contains('Tidak bisa terhubung') ||
        backendNote.contains('habis waktu');
    if (!allowLocalFallback) {
      _showSnackBar(backendNote);
      return;
    }

    final duplicateOrSelfError = store.addItem(cartItem);
    if (duplicateOrSelfError != null) {
      _showSnackBar(duplicateOrSelfError);
      return;
    }

    final itemName = cartItem.name.isNotEmpty ? cartItem.name : 'Barang';
    _showSnackBar('$itemName ditambahkan ke keranjang.');
  }

  // READ: ambil daftar barang dari Django REST Framework (GET).
  Future<void> fetchBarters() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    String? error;
    var usingFallback = false;
    List<Map<String, dynamic>> fetched = [];
    final auth = await _service.currentAuth();
    final repo = widget.postRepository;

    if (widget.service == null && repo != null) {
      usingFallback = true;
      try {
        fetched = await _fetchMarketplaceFromPosts(repo, auth);
      } on ProfilePostException catch (postError) {
        error = postError.message;
      }
    } else {
      try {
        final rawItems = await _service.fetchItems();
        fetched = rawItems
            .map(_fromJson)
            .where((item) => !_isOwnItem(item, username: auth?.username))
            .toList();
      } on BarterApiException catch (e) {
        if (_shouldFallback(e) && repo != null) {
          usingFallback = true;
          try {
            fetched = await _fetchMarketplaceFromPosts(repo, auth);
          } on ProfilePostException catch (postError) {
            error = postError.message;
          }
        } else {
          error = e.message;
        }
      }
    }

    if (!mounted) return;
    setState(() {
      _usingPostFallback = usingFallback;
      // Kalau gagal, data lama tetap dipertahankan (tidak dikosongkan).
      if (error == null) {
        items
          ..clear()
          ..addAll(fetched);
      }
      _currentUsername = auth?.username;
      errorMessage = error;
      isLoading = false;
    });
  }

  String _conditionLabelText(Map<String, dynamic> item) {
    final condition = item['condition'];
    if (condition is int) return '$condition%';
    final rawLabel = (item['condition_label'] ?? '').toString().trim();
    if (rawLabel.isEmpty) return '-';
    final upper = rawLabel.toUpperCase();
    for (final value in PostCondition.values) {
      if (value.code == upper) return value.label;
    }
    return rawLabel;
  }

  bool _matchesConditionFilter(Map<String, dynamic> item) {
    if (selectedFilter == 'Semua') return true;
    final condition = item['condition'];
    if (condition is int) {
      return switch (selectedFilter) {
        'Baik' => condition >= 80,
        'Cukup' => condition >= 50 && condition < 80,
        'Kurang' => condition < 50,
        _ => true,
      };
    }
    final code = (item['condition_label'] ?? '')
        .toString()
        .trim()
        .toUpperCase();
    return switch (selectedFilter) {
      'Baik' =>
        code == PostCondition.newCondition.code ||
            code == PostCondition.good.code,
      'Cukup' => code == PostCondition.good.code,
      'Kurang' => code == PostCondition.repair.code,
      _ => true,
    };
  }

  List<Map<String, dynamic>> get filteredItems {
    return items.where((item) {
      final name = item['name'].toString().toLowerCase();
      final matchesSearch = name.contains(searchQuery.toLowerCase());
      return matchesSearch && _matchesConditionFilter(item);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final displayedItems = filteredItems;
    final isDark = RepairPalette.isDark(context);
    final brandForeground = isDark
        ? RepairPalette.darkAccentGreen
        : primaryColor;
    final brandFill = isDark ? RepairPalette.darkBrandFill : primaryColor;
    final dangerColor = isDark ? RepairPalette.darkDangerText : Colors.red;

    return Scaffold(
      backgroundColor: isDark ? RepairPalette.darkScaffold : backgroundColor,

      appBar: widget.showAppBar
          ? AppBar(
              backgroundColor: isDark
                  ? RepairPalette.darkSurface
                  : primaryColor,
              foregroundColor: isDark
                  ? RepairPalette.darkTextPrimary
                  : Colors.white,
              title: const Text(
                'RePair',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 24),
              ),
              actions: [
                IconButton(
                  tooltip: 'Buka Keranjang',
                  icon: const Icon(Icons.shopping_cart_outlined),
                  onPressed: _openCartPage,
                ),
              ],
            )
          : null,

      body: SafeArea(
        top: !widget.showAppBar,
        bottom: false,
        child: RefreshIndicator(
          onRefresh: fetchBarters,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Search Bar
                TextField(
                  style: isDark
                      ? const TextStyle(color: RepairPalette.darkTextPrimary)
                      : null,
                  onChanged: (value) {
                    setState(() {
                      searchQuery = value;
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Cari barang...',
                    hintStyle: isDark
                        ? const TextStyle(color: RepairPalette.darkTextMuted)
                        : null,
                    prefixIcon: Icon(
                      Icons.search,
                      color: isDark ? RepairPalette.darkTextMuted : null,
                    ),
                    filled: true,
                    fillColor: isDark
                        ? RepairPalette.darkInputFill
                        : Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: isDark
                          ? const BorderSide(color: RepairPalette.darkBorder)
                          : BorderSide.none,
                    ),
                    enabledBorder: isDark
                        ? OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: RepairPalette.darkBorder,
                            ),
                          )
                        : null,
                    focusedBorder: isDark
                        ? OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: RepairPalette.darkAccentGreen,
                              width: 1.5,
                            ),
                          )
                        : null,
                  ),
                ),

                const SizedBox(height: 16),

                // Filter kondisi
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: ['Semua', 'Baik', 'Cukup', 'Kurang'].map((
                      filter,
                    ) {
                      final isSelected = selectedFilter == filter;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(filter),
                          selected: isSelected,
                          selectedColor: brandFill,
                          backgroundColor: isDark
                              ? RepairPalette.darkSurface
                              : Colors.white,
                          checkmarkColor: Colors.white,
                          side: isDark
                              ? BorderSide(
                                  color: isSelected
                                      ? RepairPalette.darkAccentGreen
                                      : RepairPalette.darkBorder,
                                )
                              : null,
                          labelStyle: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : (isDark
                                      ? RepairPalette.darkTextBody
                                      : Colors.black87),
                          ),
                          onSelected: (selected) {
                            setState(() {
                              selectedFilter = filter;
                            });
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),

                const SizedBox(height: 20),

                // Banner
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isDark
                        ? RepairPalette.darkAccentSoft
                        : const Color(0xFFDCEBDD),
                    borderRadius: BorderRadius.circular(16),
                    border: isDark
                        ? Border.all(color: RepairPalette.darkBorder)
                        : null,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Tukar Barang,\nKurangi Limbah!',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: brandForeground,
                          ),
                        ),
                      ),
                      Icon(Icons.recycling, size: 60, color: brandForeground),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                Text(
                  'Rekomendasi Barang',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: isDark ? RepairPalette.darkTextPrimary : null,
                  ),
                ),

                const SizedBox(height: 16),

                // Daftar barang
                if (isLoading)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: CircularProgressIndicator(color: brandForeground),
                    ),
                  )
                else if (errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: Column(
                        children: [
                          Text(
                            errorMessage!,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: dangerColor),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: brandFill,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: fetchBarters,
                            child: const Text('Coba Lagi'),
                          ),
                        ],
                      ),
                    ),
                  )
                else if (displayedItems.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: Text(
                        items.isEmpty
                            ? 'Belum ada barang yang tersedia untuk dibarter'
                            : 'Barang tidak ditemukan',
                        textAlign: TextAlign.center,
                        style: isDark
                            ? const TextStyle(
                                color: RepairPalette.darkTextMuted,
                              )
                            : null,
                      ),
                    ),
                  )
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: displayedItems.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          mainAxisExtent: 240,
                        ),
                    itemBuilder: (context, index) {
                      final item = displayedItems[index];

                      return Card(
                        color: isDark
                            ? RepairPalette.darkSurface
                            : Colors.white,
                        clipBehavior: Clip.antiAlias,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: isDark
                              ? const BorderSide(
                                  color: RepairPalette.darkBorder,
                                )
                              : BorderSide.none,
                        ),
                        child: InkWell(
                          onTap: () => _openItemDetails(item),
                          child: Column(
                            children: [
                              Expanded(
                                child: Container(
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? RepairPalette.darkInputFill
                                        : Colors.grey.shade200,
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(12),
                                    ),
                                  ),
                                  child:
                                      (item['thumbnail'] ?? '')
                                          .toString()
                                          .isNotEmpty
                                      ? ClipRRect(
                                          borderRadius:
                                              const BorderRadius.vertical(
                                                top: Radius.circular(12),
                                              ),
                                          child: Image.network(
                                            item['thumbnail'].toString(),
                                            fit: BoxFit.cover,
                                            errorBuilder:
                                                (context, error, stackTrace) {
                                                  return Icon(
                                                    Icons.broken_image_outlined,
                                                    size: 60,
                                                    color: isDark
                                                        ? RepairPalette
                                                              .darkTextMuted
                                                        : Colors.grey,
                                                  );
                                                },
                                          ),
                                        )
                                      : Icon(
                                          Icons.image_outlined,
                                          size: 60,
                                          color: isDark
                                              ? RepairPalette.darkTextMuted
                                              : Colors.grey,
                                        ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item['name'].toString(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                        color: isDark
                                            ? RepairPalette.darkTextPrimary
                                            : null,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Kondisi: ${_conditionLabelText(item)}',
                                      style: TextStyle(color: brandForeground),
                                    ),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        if (_canModify(item))
                                          IconButton(
                                            constraints: const BoxConstraints(),
                                            padding: const EdgeInsets.all(4),
                                            tooltip: 'Edit Barang',
                                            // Target sentuh 32px agar 3 ikon muat di card HP kecil.
                                            style: const ButtonStyle(
                                              tapTargetSize:
                                                  MaterialTapTargetSize
                                                      .shrinkWrap,
                                            ),
                                            icon: Icon(
                                              Icons.edit_outlined,
                                              color: brandForeground,
                                            ),
                                            onPressed: () =>
                                                showEditDialog(item),
                                          ),
                                        if (_canModify(item))
                                          IconButton(
                                            constraints: const BoxConstraints(),
                                            padding: const EdgeInsets.all(4),
                                            tooltip: 'Hapus Barang',
                                            // Target sentuh 32px agar 3 ikon muat di card HP kecil.
                                            style: const ButtonStyle(
                                              tapTargetSize:
                                                  MaterialTapTargetSize
                                                      .shrinkWrap,
                                            ),
                                            icon: Icon(
                                              Icons.delete_outline,
                                              color: dangerColor,
                                            ),
                                            onPressed: () =>
                                                showDeleteDialog(item),
                                          ),
                                        IconButton(
                                          constraints: const BoxConstraints(),
                                          padding: const EdgeInsets.all(4),
                                          tooltip: 'Keranjang',
                                          // Target sentuh 32px agar 3 ikon muat di card HP kecil.
                                          style: const ButtonStyle(
                                            tapTargetSize: MaterialTapTargetSize
                                                .shrinkWrap,
                                          ),
                                          icon: Icon(
                                            Icons.add_shopping_cart,
                                            color: brandForeground,
                                          ),
                                          onPressed: () => _addToCart(item),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),

                const SizedBox(height: 80),
              ],
            ),
          ),
        ),
      ),

      floatingActionButton: _CreateBarterFab(onPressed: showAddDialog),
    );
  }
}

class _CreateBarterFab extends StatelessWidget {
  const _CreateBarterFab({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Tambah Barang',
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          gradient: RepairPalette.bannerGradient(context),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: RepairPalette.brandFill(context).withValues(alpha: 0.4),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            key: const ValueKey('barter_create_fab'),
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: const Icon(Icons.add_rounded, color: Colors.white, size: 30),
          ),
        ),
      ),
    );
  }
}
