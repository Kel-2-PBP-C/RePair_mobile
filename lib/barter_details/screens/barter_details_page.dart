import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/accounts/services/account_api_service.dart';
import 'package:repair_mobile/accounts/services/session_client.dart';
import 'package:repair_mobile/barter_details/models/barter_response.dart';
import 'package:repair_mobile/barter_details/screens/barter_details_screen.dart';
import 'package:repair_mobile/barter_details/screens/bid_form_screen.dart';
import 'package:repair_mobile/barter_details/screens/bid_repository.dart';
import 'package:repair_mobile/barter_details/screens/cart_repository.dart';
import 'package:repair_mobile/profile-post/models/profile_post_models.dart';
import 'package:repair_mobile/profile-post/screens/post_form_page.dart';
import 'package:repair_mobile/profile-post/services/http_profile_post_repository.dart';
import 'package:repair_mobile/profile-post/services/profile_post_repository.dart';
import 'package:repair_mobile/profile-post/widgets/confirm_action_dialog.dart';
import 'package:repair_mobile/profile-post/widgets/offers_bottom_sheet.dart';
import 'package:repair_mobile/profile-post/widgets/post_owner_section.dart';
import 'package:repair_mobile/profile-post/widgets/profile_post_card.dart';
import 'package:repair_mobile/profile-post/widgets/repair_toast.dart';
import 'package:repair_mobile/profile-post/widgets/review_dialog.dart';
import 'package:repair_mobile/shared/repair_header_bar.dart';
import 'package:repair_mobile/shared/repair_theme.dart';

const String _envDevToken = String.fromEnvironment('BARTER_DEV_TOKEN');

/// Unified barter detail screen for both creators and visitors.
///
/// Creators (`isOwner == true`) see post management actions (Lock, Edit, Delete,
/// negotiation completion, and reviews). Other users see `Tambah ke Keranjang`
/// and `Ajukan Penawaran`.
class BarterDetailsPage extends StatefulWidget {
  const BarterDetailsPage({
    super.key,
    required this.barterId,
    this.initialPost,
    this.postRepository,
    this.userSummary,
    this.otherPosts,
    this.fallbackBarterItem,
    this.baseUrl,
    this.client,
    this.getToken,
  });

  final String barterId;
  final ProfilePost? initialPost;
  final ProfilePostRepository? postRepository;
  final ProfileUserSummary? userSummary;
  final List<ProfilePost>? otherPosts;
  final Map<String, dynamic>? fallbackBarterItem;
  final String? baseUrl;
  final http.Client? client;
  final Future<String?> Function()? getToken;

  @override
  State<BarterDetailsPage> createState() => _BarterDetailsPageState();
}

class _BarterDetailsPageState extends State<BarterDetailsPage> {
  http.Client? _ownedClient;

  String get _baseUrl =>
      _trimSlash(widget.baseUrl ?? AccountApiService.defaultBaseUrl);

  http.Client get _client =>
      widget.client ?? (_ownedClient ??= createSessionClient());

  HttpProfilePostRepository? _fallbackPostRepo;
  ProfilePostRepository get _postRepository {
    if (widget.postRepository != null) return widget.postRepository!;
    final existing = _fallbackPostRepo;
    if (existing != null &&
        existing.baseUrl == _baseUrl &&
        identical(existing.sessionClient, _client)) {
      return existing;
    }
    final created = HttpProfilePostRepository(
      baseUrl: _baseUrl,
      client: _client,
    );
    _fallbackPostRepo = created;
    return created;
  }

  BidRepository get _bidRepo => BidRepository(
    baseUrl: _baseUrl,
    client: _client,
    getToken: _resolveToken,
  );

  CartRepository get _cartRepo => CartRepository(
    baseUrl: _baseUrl,
    client: _client,
    getToken: _resolveToken,
  );

  ProfilePost? _ownerPost;
  late ProfileUserSummary _ownerSummary;
  List<ProfilePost> _otherOwnerPosts = const [];
  BarterDetailResponse? _detail;
  bool _isLoading = true;
  Object? _error;
  bool _hasChanges = false;
  bool _isBusy = false;

  static const Duration _timeout = Duration(seconds: 15);

  static String _trimSlash(String url) =>
      url.endsWith('/') ? url.substring(0, url.length - 1) : url;

  String _resolveMediaUrl(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    return trimmed.startsWith('/') ? '$_baseUrl$trimmed' : '$_baseUrl/$trimmed';
  }

  Future<String?> _resolveToken() async {
    if (widget.getToken != null) return widget.getToken!();
    if (_envDevToken.isNotEmpty) return _envDevToken;
    return null;
  }

  @override
  void initState() {
    super.initState();
    _syncFromWidget();
  }

  @override
  void didUpdateWidget(covariant BarterDetailsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.barterId != widget.barterId ||
        oldWidget.initialPost != widget.initialPost ||
        oldWidget.client != widget.client ||
        oldWidget.baseUrl != widget.baseUrl) {
      if (widget.client != null) {
        _ownedClient?.close();
        _ownedClient = null;
      }
      _syncFromWidget();
    }
  }

  void _syncFromWidget() {
    _ownerSummary =
        widget.userSummary ??
        const ProfileUserSummary(
          displayName: 'Pengguna RePair',
          defaultLocationCode: '3276',
          defaultLocationLabel: 'Kota Depok, Jawa Barat',
        );
    _otherOwnerPosts = widget.otherPosts ?? const [];
    _error = null;
    if (widget.initialPost != null) {
      _ownerPost = widget.initialPost;
      _detail = _detailFromOwnerState();
      _isLoading = false;
      _refreshOwnerDetailSilently();
    } else {
      _ownerPost = null;
      _detail = null;
      _loadFromNetwork();
    }
  }

  @override
  void dispose() {
    _ownedClient?.close();
    super.dispose();
  }

  Future<void> _refreshOwnerDetailSilently() async {
    try {
      final latest = await _postRepository.fetchPostDetail(widget.barterId);
      List<ProfilePost> otherPosts = _otherOwnerPosts;
      if (widget.otherPosts == null) {
        final page = await _postRepository.fetchPosts(const PostFilterQuery());
        otherPosts = page.results
            .where((item) => item.id != widget.barterId)
            .toList();
      }
      if (!mounted) return;
      setState(() {
        _ownerPost = latest;
        _otherOwnerPosts = otherPosts;
        _detail = _detailFromOwnerState();
      });
    } on ProfilePostException {
      // Initial post is already visible; ignore background refresh failures.
    } catch (_) {
      // Initial post is already visible; ignore background refresh failures.
    }
  }

  Future<void> _loadFromNetwork() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final detail = await _fetchDetail();
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _isLoading = false;
      });
    }
  }

  Future<BarterDetailResponse> _fetchDetail() async {
    final uri = Uri.parse(
      '$_baseUrl/api/v1/barters/${Uri.encodeComponent(widget.barterId)}/',
    );
    final token = await _resolveToken();
    final headers = <String, String>{
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Token $token',
    };

    http.Response? primaryRes;
    try {
      primaryRes = await _client.get(uri, headers: headers).timeout(_timeout);
    } catch (_) {
      primaryRes = null;
    }

    if (primaryRes != null && primaryRes.statusCode == 200) {
      final parsed = BarterDetailResponse.fromJson(
        jsonDecode(utf8.decode(primaryRes.bodyBytes)) as Map<String, dynamic>,
      );
      if (parsed.isOwner) {
        await _hydrateOwnerPost(parsed.barter);
      }
      return parsed;
    }

    // Fallback 1: load owner's post directly via /api/profile-post/posts/<id>/
    // when /api/v1/barters/ is unavailable (404) or returns an error.
    if (primaryRes == null || primaryRes.statusCode == 404) {
      try {
        final post = await _postRepository.fetchPostDetail(widget.barterId);
        final summary = widget.userSummary ?? await _safeFetchUserSummary();
        final posts =
            widget.otherPosts ??
            (await _safeFetchPosts())
                .where((item) => item.id != post.id)
                .toList();
        _ownerPost = post;
        _ownerSummary = summary;
        _otherOwnerPosts = posts;
        return _detailFromOwnerState();
      } catch (_) {
        // Not accessible as creator's post; try add_items fallback next.
      }

      // Fallback 2: load from /add_items/api/barter/<id>/ or provided card data.
      final rawMap = await _fetchAddItemsDetail(headers);
      if (rawMap != null) {
        final parsed = _detailFromBarterMap(rawMap);
        if (parsed.isOwner) {
          _ownerPost = _profilePostFromBarterMap(rawMap);
        }
        return parsed;
      }
    }

    final code = primaryRes?.statusCode;
    throw Exception(
      code != null
          ? 'Gagal memuat barang (kode $code)'
          : 'Tidak dapat terhubung ke server.',
    );
  }

  Future<Map<String, dynamic>?> _fetchAddItemsDetail(
    Map<String, String> headers,
  ) async {
    final fallback = widget.fallbackBarterItem;
    final raw = fallback?['raw'];
    final resolvedFallback = raw is Map<String, dynamic>
        ? raw
        : (raw is Map ? Map<String, dynamic>.from(raw) : fallback);
    if (resolvedFallback?['source'] == 'forum') {
      return resolvedFallback;
    }

    try {
      final uri = Uri.parse(
        '$_baseUrl/add_items/api/barter/${Uri.encodeComponent(widget.barterId)}/',
      );
      final res = await _client.get(uri, headers: headers).timeout(_timeout);
      if (res.statusCode == 200) {
        final decoded = jsonDecode(utf8.decode(res.bodyBytes));
        if (decoded is Map<String, dynamic>) return decoded;
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {
      // Ignore network failure and check local fallback item below.
    }

    if (resolvedFallback != null) {
      return resolvedFallback;
    }

    // Fallback 3: search /api/profile-post/posts/forum/ when opened by ID alone.
    try {
      final forumUri = Uri.parse('$_baseUrl/api/profile-post/posts/forum/');
      final forumRes = await _client
          .get(forumUri, headers: headers)
          .timeout(_timeout);
      if (forumRes.statusCode == 200) {
        final decoded = jsonDecode(utf8.decode(forumRes.bodyBytes));
        final posts = decoded is Map ? decoded['forum_posts'] : null;
        if (posts is List) {
          for (final entry in posts.whereType<Map>()) {
            if (entry['id']?.toString() == widget.barterId) {
              return {
                'id': widget.barterId,
                'source': 'forum',
                'owner_username': (entry['owner'] ?? '').toString(),
                'owner_contact': (entry['owner_contact'] ?? '').toString(),
                'is_owner': false,
                'title': (entry['title'] ?? '').toString(),
                'description': (entry['description'] ?? '').toString(),
                'thumbnail': (entry['thumbnail'] ?? '').toString(),
                'condition':
                    (entry['condition'] ?? entry['condition_label'] ?? '')
                        .toString(),
                'condition_label': (entry['condition_label'] ?? '').toString(),
                'item_location': (entry['location'] ?? '').toString(),
                'location_code': (entry['location_code'] ?? '').toString(),
                'category': (entry['category_code'] ?? '').toString(),
                'category_label': (entry['category_label'] ?? '').toString(),
                'item_replacement': (entry['preferred_barter'] ?? '')
                    .toString(),
                'status': 'AVAILABLE',
                'status_label': (entry['status'] ?? 'Tersedia').toString(),
              };
            }
          }
        }
      }
    } catch (_) {
      // Ignore forum lookup errors and fall back to null.
    }

    return null;
  }

  Future<void> _hydrateOwnerPost(BarterItem fallbackItem) async {
    try {
      _ownerPost = await _postRepository.fetchPostDetail(widget.barterId);
    } catch (_) {
      _ownerPost = _profilePostFromBarterItem(fallbackItem);
    }
  }

  Future<ProfileUserSummary> _safeFetchUserSummary() async {
    try {
      return await _postRepository.fetchUserSummary();
    } catch (_) {
      return _ownerSummary;
    }
  }

  Future<List<ProfilePost>> _safeFetchPosts() async {
    try {
      final result = await _postRepository.fetchPosts(const PostFilterQuery());
      return result.results;
    } catch (_) {
      return const [];
    }
  }

  BarterDetailResponse _detailFromOwnerState() {
    final post = _ownerPost!;
    return BarterDetailResponse(
      barter: _barterItemFromProfilePost(post),
      owner: BarterOwner(
        id: (post.ownerId ?? 0).toString(),
        username: _ownerSummary.subtitle.replaceFirst('@', ''),
        name: _ownerSummary.displayName,
        initials: _ownerSummary.initials,
        contact: '',
        rating: 0,
        reviewCount: 0,
      ),
      isOwner: true,
      otherItems: _otherOwnerPosts.map(_barterItemFromProfilePost).toList(),
    );
  }

  BarterItem _barterItemFromProfilePost(ProfilePost post) {
    return BarterItem(
      id: post.id,
      title: post.title,
      description: post.description,
      thumbnail: post.thumbnail,
      condition: post.conditionLabel.isNotEmpty
          ? post.conditionLabel
          : post.condition.label,
      itemReplacement: post.itemReplacement,
      itemLocation: post.itemLocation,
      locationCode: post.locationCode,
      category: post.categoryCode,
      categoryLabel: post.categoryLabel,
      status: post.status.code,
      statusLabel: post.statusLabel,
      createdAt: post.createdAt,
      updatedAt: post.updatedAt,
      completedAt: post.completedAt,
    );
  }

  BarterDetailResponse _detailFromBarterMap(Map<String, dynamic> map) {
    final isOwner = map['is_owner'] == true;
    final ownerUsername = (map['owner_username'] ?? map['owner_name'] ?? '')
        .toString();
    final displayOwner = ownerUsername.isNotEmpty
        ? ownerUsername
        : (isOwner ? _ownerSummary.displayName : 'Pengguna RePair');

    final item = BarterItem(
      id: (map['id'] ?? widget.barterId).toString(),
      title: (map['title'] ?? map['name'] ?? '').toString(),
      description: (map['description'] ?? '').toString(),
      thumbnail: (map['thumbnail'] ?? '').toString(),
      condition: (map['condition'] ?? map['condition_label'] ?? '').toString(),
      conditionPercentage: map['condition_percentage'] is int
          ? map['condition_percentage'] as int
          : int.tryParse((map['condition_percentage'] ?? '').toString()),
      itemYear: map['item_year'] is int
          ? map['item_year'] as int
          : int.tryParse((map['item_year'] ?? map['year'] ?? '').toString()),
      itemReplacement: (map['item_replacement'] ?? map['replacement'] ?? '')
          .toString(),
      itemLocation: (map['item_location'] ?? map['location'] ?? '').toString(),
      locationCode: (map['location_code'] ?? '').toString(),
      category: (map['category'] ?? '').toString(),
      categoryLabel: (map['category_label'] ?? '').toString(),
      status: (map['status'] ?? 'AVAILABLE').toString(),
      statusLabel: (map['status_label'] ?? '').toString(),
      createdAt: DateTime.tryParse((map['created_at'] ?? '').toString()),
      updatedAt: DateTime.tryParse((map['updated_at'] ?? '').toString()),
      completedAt: DateTime.tryParse((map['completed_at'] ?? '').toString()),
    );

    return BarterDetailResponse(
      barter: item,
      owner: BarterOwner(
        id: (map['owner'] ?? '0').toString(),
        username: ownerUsername,
        name: displayOwner,
        initials: _initialsFor(displayOwner),
        contact: (map['owner_contact'] ?? '').toString(),
        rating: 0,
        reviewCount: 0,
      ),
      isOwner: isOwner,
    );
  }

  ProfilePost _profilePostFromBarterMap(Map<String, dynamic> map) {
    return ProfilePost.fromJson({
      'id': (map['id'] ?? widget.barterId).toString(),
      'owner': map['owner'] is num ? map['owner'] : null,
      'title': (map['title'] ?? map['name'] ?? '').toString(),
      'description': (map['description'] ?? '').toString(),
      'thumbnail': (map['thumbnail'] ?? '').toString(),
      'item_location': (map['item_location'] ?? map['location'] ?? '')
          .toString(),
      'location_code': (map['location_code'] ?? '').toString(),
      'category': (map['category'] ?? '').toString(),
      'category_label': (map['category_label'] ?? '').toString(),
      'condition': (map['condition'] ?? map['condition_label'] ?? 'GOOD')
          .toString(),
      'status': (map['status'] ?? 'AVAILABLE').toString(),
      'item_replacement': (map['item_replacement'] ?? map['replacement'] ?? '')
          .toString(),
      'created_at': (map['created_at'] ?? '').toString(),
      'updated_at': (map['updated_at'] ?? '').toString(),
      'offers_count': map['offers_count'] is num ? map['offers_count'] : 0,
    });
  }

  ProfilePost _profilePostFromBarterItem(BarterItem item) {
    final condition = PostCondition.fromCode(item.condition);
    final status = PostStatus.fromCode(item.status);
    return ProfilePost(
      id: item.id,
      title: item.title,
      description: item.description,
      thumbnail: item.thumbnail.trim().isEmpty
          ? defaultPostThumbnailUrl
          : item.thumbnail,
      itemLocation: item.itemLocation,
      locationCode: item.locationCode,
      categoryCode: item.category,
      categoryLabel: item.categoryLabel,
      condition: condition,
      conditionLabel: condition.label,
      status: status,
      statusLabel: item.statusLabel.isNotEmpty
          ? item.statusLabel
          : status.label,
      itemReplacement: item.itemReplacement,
      createdAt: item.createdAt ?? DateTime.now(),
      updatedAt: item.updatedAt,
      completedAt: item.completedAt,
    );
  }

  static String _initialsFor(String name) {
    final parts = name.trim().split(RegExp(r'\s+'))
      ..removeWhere((part) => part.isEmpty);
    if (parts.isEmpty) return 'RP';
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  Future<void> _refreshAfterMutation() async {
    try {
      final latest = await _postRepository.fetchPostDetail(widget.barterId);
      if (!mounted) return;
      setState(() {
        _ownerPost = latest;
        _detail = _detailFromOwnerState();
      });
    } on ProfilePostException catch (error) {
      if (!mounted) return;
      showRepairToast(context, message: error.message, isError: true);
    }
  }

  Future<void> _openEdit() async {
    final post = _ownerPost;
    if (post == null || !post.canEditOrDelete || _isBusy) return;
    final updated = await Navigator.of(context).push<ProfilePost>(
      MaterialPageRoute(
        builder: (_) => PostFormPage(
          repository: _postRepository,
          userSummary: _ownerSummary,
          initialPost: post,
        ),
      ),
    );
    if (updated != null && mounted) {
      setState(() {
        _ownerPost = updated;
        _hasChanges = true;
        _detail = _detailFromOwnerState();
      });
    }
  }

  Future<void> _deletePost() async {
    final post = _ownerPost;
    if (post == null || !post.canEditOrDelete || _isBusy) return;
    final confirmed = await showConfirmActionDialog(
      context,
      title: 'Apakah anda yakin ingin menghapus barang ini?',
      message: 'Barang yang sudah dihapus tidak dapat dikembalikan.',
      cancelLabel: 'Batal',
      confirmLabel: 'Hapus',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _isBusy = true);
    try {
      await _postRepository.deletePost(post.id);
      if (!mounted) return;
      showRepairToast(context, message: '"${post.title}" berhasil dihapus!');
      Navigator.of(context).pop(true);
    } on ProfilePostException catch (error) {
      if (!mounted) return;
      setState(() => _isBusy = false);
      showRepairToast(context, message: error.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isBusy = false);
      showRepairToast(
        context,
        message: 'Post tidak dapat dihapus saat ini.',
        isError: true,
      );
    }
  }

  Future<void> _openOffers() async {
    final post = _ownerPost;
    if (post == null || _isBusy) return;
    final changed = await showOffersBottomSheet(
      context,
      post: post,
      repository: _postRepository,
    );
    if (changed && mounted) {
      _hasChanges = true;
      await _refreshAfterMutation();
    }
  }

  Future<void> _cancelNegotiation() async {
    final post = _ownerPost;
    if (post == null || _isBusy) return;
    final confirmed = await showConfirmActionDialog(
      context,
      title: 'Batalkan negosiasi?',
      message: 'Status barang akan kembali menjadi Tersedia dan penawar terpilih tidak lagi dikunci.',
      cancelLabel: 'Kembali',
      confirmLabel: 'Batalkan',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _isBusy = true);
    try {
      await _postRepository.cancelNegotiation(post.id);
      _hasChanges = true;
      await _refreshAfterMutation();
      if (!mounted) return;
      setState(() => _isBusy = false);
      showRepairToast(context, message: 'Negosiasi berhasil dibatalkan.');
    } on ProfilePostException catch (error) {
      if (!mounted) return;
      setState(() => _isBusy = false);
      showRepairToast(context, message: error.message, isError: true);
    }
  }

  Future<void> _completeBarter() async {
    final post = _ownerPost;
    if (post == null || _isBusy) return;
    final confirmed = await showConfirmActionDialog(
      context,
      title: 'Selesaikan barter?',
      message: 'Status barang akan menjadi Sudah Dibarter dan tidak dapat dikembalikan ke status sebelumnya.',
      cancelLabel: 'Batal',
      confirmLabel: 'Selesaikan',
      isDestructive: false,
    );
    if (!confirmed || !mounted) return;

    setState(() => _isBusy = true);
    try {
      await _postRepository.completeBarter(post.id);
      _hasChanges = true;
      await _refreshAfterMutation();
      if (!mounted) return;
      setState(() => _isBusy = false);
      showRepairToast(context, message: 'Barter berhasil diselesaikan!');
    } on ProfilePostException catch (error) {
      if (!mounted) return;
      setState(() => _isBusy = false);
      showRepairToast(context, message: error.message, isError: true);
    }
  }

  Future<void> _openReview() async {
    final post = _ownerPost;
    if (post == null || _isBusy) return;
    final partnerName = post.selectedOffer?.offererName ?? 'Penawar';
    final entry = await showReviewDialog(
      context,
      postId: post.id,
      partnerName: partnerName,
      repository: _postRepository,
    );
    if (entry != null && mounted) {
      _hasChanges = true;
      await _refreshAfterMutation();
    }
  }

  void _popWithResult() {
    Navigator.of(context).pop(_hasChanges);
  }

  @override
  Widget build(BuildContext context) {
    final header = Navigator.canPop(context)
        ? RepairHeaderBar(
            showBackButton: true,
            roundedBottom: true,
            onBack: _popWithResult,
          )
        : null;

    Widget content;
    if (_isLoading) {
      content = Scaffold(
        backgroundColor: RepairPalette.scaffoldBg(context),
        appBar: header,
        body: Center(
          child: CircularProgressIndicator(
            color: RepairPalette.brandGreen(context),
          ),
        ),
      );
    } else if (_error != null || _detail == null) {
      content = Scaffold(
        backgroundColor: RepairPalette.scaffoldBg(context),
        appBar: header,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${_error ?? 'Data tidak tersedia.'}',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: RepairPalette.textPrimary(context)),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _loadFromNetwork,
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          ),
        ),
      );
    } else {
      content = _buildContent(context, _detail!);
    }

    return PopScope<bool>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _popWithResult();
        }
      },
      child: content,
    );
  }

  Widget _buildContent(BuildContext context, BarterDetailResponse detail) {
    final item = detail.barter;
    final owner = detail.owner;
    final isOwner = detail.isOwner || _ownerPost != null;

    final otherIdByCard = <OtherItemData, String>{};
    final otherPostByCard = <OtherItemData, ProfilePost>{};
    final otherItems = detail.otherItems.map((other) {
      final data = OtherItemData(
        title: other.title,
        thumbnailUrl: _resolveMediaUrl(other.thumbnail),
        brand: other.itemReplacement.isNotEmpty ? other.itemReplacement : '-',
        condition: other.conditionText.isNotEmpty ? other.conditionText : '-',
        location: other.itemLocation.isNotEmpty ? other.itemLocation : '-',
      );
      otherIdByCard[data] = other.id;
      for (final candidate in _otherOwnerPosts) {
        if (candidate.id == other.id) {
          otherPostByCard[data] = candidate;
          break;
        }
      }
      return data;
    }).toList();

    final ownerPost = _ownerPost;
    final ownerActions = isOwner && ownerPost != null
        ? PostOwnerActionBar(
            post: ownerPost,
            isBusy: _isBusy,
            onLockBarter: _openOffers,
            onEdit: _openEdit,
            onDelete: _deletePost,
            onCompleteBarter: _completeBarter,
            onChangeOffer: _openOffers,
            onCancelNegotiation: _cancelNegotiation,
          )
        : null;

    final statusSection = isOwner && ownerPost != null
        ? PostOwnerStatusSection(
            post: ownerPost,
            isBusy: _isBusy,
            onOpenReview: _openReview,
          )
        : null;

    final statusBadge = ownerPost != null
        ? PostStatusBadge(status: ownerPost.status)
        : null;

    return BarterDetailsScreen(
      data: BarterDetailData(
        title: item.title,
        thumbnailUrl: _resolveMediaUrl(item.thumbnail),
        brand: item.itemReplacement.isNotEmpty ? item.itemReplacement : '-',
        condition: item.conditionText.isNotEmpty ? item.conditionText : '-',
        location: item.itemLocation.isNotEmpty ? item.itemLocation : '-',
        description: item.description,
        ownerInitials: owner.initials,
        ownerName: owner.name,
        ownerAvatarUrl: '',
        ownerContact: owner.contact,
        ownerRating: owner.stars,
      ),
      otherItems: otherItems,
      isOwner: isOwner,
      statusBadge: statusBadge,
      statusSection: statusSection,
      ownerActions: ownerActions,
      onBack: _popWithResult,
      onDelete: null,
      onReadMore: () => _showDescription(context, item.description),
      onAddToCart: isOwner ? null : () => _addToCart(context, widget.barterId),
      onMakeOffer: isOwner ? null : () => _makeOffer(context),
      onOtherItemTap: (other) async {
        final id = otherIdByCard[other];
        if (id == null) return;
        final otherPost = otherPostByCard[other];
        final nestedChanged = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (_) => BarterDetailsPage(
              barterId: id,
              initialPost: otherPost,
              postRepository: widget.postRepository,
              userSummary: _ownerSummary,
              otherPosts: otherPost == null
                  ? null
                  : [
                      ?_ownerPost,
                      ..._otherOwnerPosts.where((p) => p.id != otherPost.id),
                    ],
              baseUrl: widget.baseUrl,
              client: widget.client,
              getToken: widget.getToken,
            ),
          ),
        );
        if (nestedChanged == true && mounted) {
          _hasChanges = true;
          if (_ownerPost != null) {
            await _refreshOwnerDetailSilently();
          } else {
            await _loadFromNetwork();
          }
        }
      },
      onOtherItemAddToCart: isOwner
          ? null
          : (other) {
              final id = otherIdByCard[other];
              if (id == null) return;
              _addToCart(context, id);
            },
    );
  }

  Future<void> _makeOffer(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);

    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => BidFormScreen(
          targetId: widget.barterId,
          repository: _bidRepo,
          postRepository: _postRepository,
        ),
      ),
    );

    if (ok == true && mounted) {
      _hasChanges = true;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Penawaran berhasil diajukan.')),
        );
    }
  }

  Future<void> _addToCart(BuildContext context, String barterId) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _cartRepo.add(barterId);
      if (!mounted) return;
      _hasChanges = true;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Ditambahkan ke keranjang.')),
        );
    } on CartException catch (e) {
      if (!mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  void _showDescription(BuildContext context, String description) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: RepairPalette.surface(context),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            child: Text(
              description.isNotEmpty ? description : 'Tidak ada deskripsi.',
              style: TextStyle(color: RepairPalette.textBody(context)),
            ),
          ),
        ),
      ),
    );
  }
}
