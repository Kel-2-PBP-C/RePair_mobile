import 'dart:math';

import '../models/profile_post_models.dart';
import 'profile_post_repository.dart';

/// In-memory repository mirroring Django `ProfilePostViewSet` behavior.
///
/// Used by unit/widget tests (similar to `DemoAccountStore` in `accounts`)
/// and for local demo verification without requiring an active backend login.
class DemoProfilePostRepository implements ProfilePostRepository {
  DemoProfilePostRepository({
    List<ProfilePost>? initialPosts,
    Map<String, List<BarterOffer>>? initialOffers,
    ProfileUserSummary? userSummary,
    this.pageSize = 5,
  }) : _userSummary =
           userSummary ??
           const ProfileUserSummary(
             displayName: 'Rasya Noe Aisha',
             defaultLocationCode: '3276',
             defaultLocationLabel: 'Kota Depok, Jawa Barat',
             subtitle: '@repair_depok',
           ) {
    if (initialPosts != null) {
      _posts.addAll(initialPosts);
    } else {
      _seedDefaultData();
    }
    if (initialOffers != null) {
      _offersByPost.addAll(initialOffers);
    }
  }

  static const List<RegionOption> _regions = [
    RegionOption(code: '3171', name: 'Jakarta Pusat, DKI Jakarta'),
    RegionOption(code: '3172', name: 'Jakarta Utara, DKI Jakarta'),
    RegionOption(code: '3173', name: 'Jakarta Barat, DKI Jakarta'),
    RegionOption(code: '3174', name: 'Jakarta Selatan, DKI Jakarta'),
    RegionOption(code: '3175', name: 'Jakarta Timur, DKI Jakarta'),
    RegionOption(code: '3276', name: 'Kota Depok, Jawa Barat'),
    RegionOption(code: '3271', name: 'Kota Bogor, Jawa Barat'),
    RegionOption(code: '3275', name: 'Kota Bekasi, Jawa Barat'),
    RegionOption(code: '3273', name: 'Kota Bandung, Jawa Barat'),
    RegionOption(code: '3671', name: 'Kota Tangerang, Banten'),
    RegionOption(code: '3674', name: 'Kota Tangerang Selatan, Banten'),
    RegionOption(code: '3578', name: 'Kota Surabaya, Jawa Timur'),
  ];

  final int pageSize;
  final ProfileUserSummary _userSummary;
  final List<ProfilePost> _posts = [];
  final Map<String, List<BarterOffer>> _offersByPost = {};
  int _nextId = 100;

  void _seedDefaultData() {
    final now = DateTime.now();
    _posts.addAll([
      ProfilePost(
        id: 'demo-post-1',
        title: 'Eiger Backpack 25L',
        description: 'Tas ransel harian warna hijau army, resleting lancar dan jahitan masih sangat rapi.',
        thumbnail: 'https://cdn.dummyjson.com/product-images/mens-bags/blue-backpack/1.webp',
        itemLocation: 'Kota Depok, Jawa Barat',
        locationCode: '3276',
        categoryCode: 'pakaian',
        categoryLabel: 'Pakaian',
        condition: PostCondition.good,
        conditionLabel: PostCondition.good.label,
        status: PostStatus.available,
        statusLabel: PostStatus.available.label,
        itemReplacement: 'Mouse wireless atau tas selempang',
        createdAt: now.subtract(const Duration(days: 2)),
        offersCount: 2,
      ),
      ProfilePost(
        id: 'demo-post-2',
        title: 'Botol Minum Insulated 750ml',
        description:
            'Masih mulus, jarang dipakai. Tahan panas/dingin hingga 12 jam.',
        thumbnail: 'https://cdn.dummyjson.com/product-images/kitchen-accessories/steel-water-bottle/1.webp',
        itemLocation: 'Kota Depok, Jawa Barat',
        locationCode: '3276',
        categoryCode: 'perabot',
        categoryLabel: 'Perabot',
        condition: PostCondition.newCondition,
        conditionLabel: PostCondition.newCondition.label,
        status: PostStatus.negotiating,
        statusLabel: PostStatus.negotiating.label,
        itemReplacement: 'Lampu meja belajar LED',
        selectedOffer: const SelectedOfferSummary(
          id: 201,
          offererName: 'Naila Salsabila',
          offererContact: 'Instagram @nailasls',
          offeredItemTitle: 'Lampu Meja LED Lipat',
          offeredItemDescription: 'Berfungsi normal, kabel USB lengkap.',
        ),
        createdAt: now.subtract(const Duration(days: 5)),
        offersCount: 1,
      ),
      ProfilePost(
        id: 'demo-post-3',
        title: 'Kemeja Flanel Kotak',
        description: 'Ukuran L, bahan katun tebal nyaman dipakai kuliah. Butuh cuci setrika saja.',
        thumbnail: 'https://cdn.dummyjson.com/product-images/mens-shirts/man-plaid-shirt/1.webp',
        itemLocation: 'Kota Bogor, Jawa Barat',
        locationCode: '3271',
        categoryCode: 'pakaian',
        categoryLabel: 'Pakaian',
        condition: PostCondition.good,
        conditionLabel: PostCondition.good.label,
        status: PostStatus.available,
        statusLabel: PostStatus.available.label,
        itemReplacement: 'Buku Pemrograman Python / Dart',
        createdAt: now.subtract(const Duration(days: 9)),
        offersCount: 1,
      ),
      ProfilePost(
        id: 'demo-post-4',
        title: 'Keyboard Mechanical 65%',
        description: 'Switch red, keycaps masih lengkap. Port USB-C agak longgar tapi masih terbaca.',
        thumbnail: 'https://cdn.dummyjson.com/product-images/laptops/apple-macbook-pro-14-inch-space-grey/1.webp',
        itemLocation: 'Jakarta Selatan, DKI Jakarta',
        locationCode: '3174',
        categoryCode: 'elektronik',
        categoryLabel: 'Elektronik',
        condition: PostCondition.repair,
        conditionLabel: PostCondition.repair.label,
        status: PostStatus.bartered,
        statusLabel: PostStatus.bartered.label,
        itemReplacement: 'Headset gaming atau stand laptop',
        selectedOffer: const SelectedOfferSummary(
          id: 401,
          offererName: 'Hafizuddin Dzaki',
          offererContact: 'LINE @dzaki.dev',
          offeredItemTitle: 'Stand Laptop Aluminium',
          offeredItemDescription: 'Kokoh dan masih seperti baru.',
        ),
        reviews: const PostReviews(
          toOwner: BarterReviewEntry(
            rating: 5,
            comment: 'Penjual ramah dan barang sesuai deskripsi!',
          ),
        ),
        completedAt: now.subtract(const Duration(days: 12)),
        createdAt: now.subtract(const Duration(days: 16)),
        offersCount: 1,
      ),
      ProfilePost(
        id: 'demo-post-5',
        title: 'Novel Bumi Tere Liye',
        description: 'Kondisi 95%, halaman bersih tanpa coretan.',
        thumbnail: 'https://cdn.dummyjson.com/product-images/home-decoration/decoration-swing/1.webp',
        itemLocation: 'Kota Depok, Jawa Barat',
        locationCode: '3276',
        categoryCode: 'buku',
        categoryLabel: 'Buku',
        condition: PostCondition.good,
        conditionLabel: PostCondition.good.label,
        status: PostStatus.available,
        statusLabel: PostStatus.available.label,
        itemReplacement: 'Novel fiksi ilmiah atau komik',
        createdAt: now.subtract(const Duration(days: 20)),
        offersCount: 0,
      ),
      ProfilePost(
        id: 'demo-post-6',
        title: 'Raket Badminton Carbon',
        description: 'Senar baru diganti bulan lalu, grip masih empuk.',
        thumbnail: 'https://cdn.dummyjson.com/product-images/sports-accessories/tennis-racket/1.webp',
        itemLocation: 'Kota Bekasi, Jawa Barat',
        locationCode: '3275',
        categoryCode: 'hobi',
        categoryLabel: 'Hobi',
        condition: PostCondition.good,
        conditionLabel: PostCondition.good.label,
        status: PostStatus.bartered,
        statusLabel: PostStatus.bartered.label,
        itemReplacement: 'Shuttlecock atau matras yoga',
        selectedOffer: const SelectedOfferSummary(
          id: 601,
          offererName: 'Aisha Zahira',
          offererContact: 'Instagram @aisha.z',
          offeredItemTitle: 'Matras Yoga 6mm',
          offeredItemDescription: 'Bersih dan lengkap dengan tas.',
        ),
        reviews: const PostReviews(
          toOfferer: BarterReviewEntry(
            rating: 5,
            comment: 'Proses barter cepat dan tepat waktu.',
          ),
          toOwner: BarterReviewEntry(
            rating: 4,
            comment: 'Raket nyaman dipakai!',
          ),
        ),
        completedAt: now.subtract(const Duration(days: 40)),
        createdAt: now.subtract(const Duration(days: 45)),
        offersCount: 1,
      ),
    ]);

    _offersByPost['demo-post-1'] = [
      BarterOffer(
        id: 101,
        offererName: 'Noe Andrew',
        offererDomicile: 'Kota Depok, Jawa Barat',
        offererContact: 'Instagram @noe.andrew',
        offeredItemTitle: 'Mouse Wireless Logitech M331',
        offeredItemDescription: 'Silent click, baterai baru, dongle aman.',
        createdAt: now.subtract(const Duration(days: 1)),
      ),
      BarterOffer(
        id: 102,
        offererName: 'Rasya Kautsar',
        offererDomicile: 'Jakarta Selatan, DKI Jakarta',
        offererContact: 'WhatsApp 0812-0000-1234',
        offeredItemTitle: 'Tas Selempang Kanvas',
        offeredItemDescription: 'Muat tablet 11 inch, warna hitam.',
        createdAt: now.subtract(const Duration(hours: 12)),
      ),
    ];
    _offersByPost['demo-post-2'] = [
      BarterOffer(
        id: 201,
        offererName: 'Naila Salsabila',
        offererDomicile: 'Kota Depok, Jawa Barat',
        offererContact: 'Instagram @nailasls',
        offeredItemTitle: 'Lampu Meja LED Lipat',
        offeredItemDescription: 'Berfungsi normal, kabel USB lengkap.',
        isSelected: true,
        createdAt: now.subtract(const Duration(days: 3)),
      ),
    ];
    _offersByPost['demo-post-3'] = [
      BarterOffer(
        id: 301,
        offererName: 'Dzaki Azzam',
        offererDomicile: 'Kota Bogor, Jawa Barat',
        offererContact: 'Instagram @dzaki.azm',
        offeredItemTitle: 'Buku Clean Code & Flutter',
        offeredItemDescription: 'Cetakan asli, kondisi sangat terawat.',
        createdAt: now.subtract(const Duration(days: 4)),
      ),
    ];
    _offersByPost['demo-post-4'] = [
      BarterOffer(
        id: 401,
        offererName: 'Hafizuddin Dzaki',
        offererDomicile: 'Jakarta Selatan, DKI Jakarta',
        offererContact: 'LINE @dzaki.dev',
        offeredItemTitle: 'Stand Laptop Aluminium',
        offeredItemDescription: 'Kokoh dan masih seperti baru.',
        isSelected: true,
        createdAt: now.subtract(const Duration(days: 13)),
      ),
    ];
    _offersByPost['demo-post-6'] = [
      BarterOffer(
        id: 601,
        offererName: 'Aisha Zahira',
        offererDomicile: 'Kota Bekasi, Jawa Barat',
        offererContact: 'Instagram @aisha.z',
        offeredItemTitle: 'Matras Yoga 6mm',
        offeredItemDescription: 'Bersih dan lengkap dengan tas.',
        isSelected: true,
        createdAt: now.subtract(const Duration(days: 42)),
      ),
    ];
  }

  int _findPostIndex(String postId) {
    final index = _posts.indexWhere((post) => post.id == postId);
    if (index == -1) {
      throw const ProfilePostException(
        'Post tidak ditemukan.',
        statusCode: 404,
      );
    }
    return index;
  }

  @override
  Future<ProfileUserSummary> fetchUserSummary() async => _userSummary;

  @override
  Future<ProfileStats> fetchStats(StatsPeriod period) async {
    final now = DateTime.now();
    final ratings = _posts
        .map((p) => p.reviews.toOwner?.rating)
        .whereType<int>()
        .toList();
    final allAvg = ratings.isEmpty
        ? 0.0
        : ratings.reduce((a, b) => a + b) / ratings.length;

    if (period == StatsPeriod.all) {
      return ProfileStats(
        period: StatsPeriod.all,
        showDelta: false,
        rating: StatMetric(value: double.parse(allAvg.toStringAsFixed(1))),
        posts: StatMetric(value: _posts.length.toDouble()),
      );
    }

    final days = period == StatsPeriod.month ? 30 : 365;
    final currStart = now.subtract(Duration(days: days));
    final prevStart = now.subtract(Duration(days: days * 2));

    final currPosts = _posts
        .where((p) => !p.createdAt.isBefore(currStart))
        .length;
    final prevPosts = _posts
        .where(
          (p) =>
              !p.createdAt.isBefore(prevStart) &&
              p.createdAt.isBefore(currStart),
        )
        .length;

    final currRatings = _posts
        .where(
          (p) => p.reviews.toOwner != null && !p.createdAt.isBefore(currStart),
        )
        .map((p) => p.reviews.toOwner!.rating)
        .toList();
    final prevRatings = _posts
        .where(
          (p) =>
              p.reviews.toOwner != null &&
              !p.createdAt.isBefore(prevStart) &&
              p.createdAt.isBefore(currStart),
        )
        .map((p) => p.reviews.toOwner!.rating)
        .toList();

    final currAvg = currRatings.isEmpty
        ? 0.0
        : currRatings.reduce((a, b) => a + b) / currRatings.length;
    final prevAvg = prevRatings.isEmpty
        ? 0.0
        : prevRatings.reduce((a, b) => a + b) / prevRatings.length;

    return ProfileStats(
      period: period,
      showDelta: true,
      rating: _calcDelta(currAvg, prevAvg, isFloat: true),
      posts: _calcDelta(currPosts.toDouble(), prevPosts.toDouble()),
    );
  }

  StatMetric _calcDelta(
    double current,
    double previous, {
    bool isFloat = false,
  }) {
    final diff = isFloat
        ? double.parse((current - previous).toStringAsFixed(1))
        : (current - previous).roundToDouble();
    final pct = previous > 0
        ? double.parse(
            (((current - previous) / previous) * 100).toStringAsFixed(1),
          )
        : (current > 0 ? 100.0 : 0.0);
    return StatMetric(
      value: isFloat ? double.parse(current.toStringAsFixed(1)) : current,
      diff: diff,
      pct: pct,
      direction: diff > 0 ? 'up' : (diff < 0 ? 'down' : 'neutral'),
    );
  }

  @override
  Future<PostsPageResult> fetchPosts(PostFilterQuery query) async {
    Iterable<ProfilePost> filtered = _posts;

    final q = query.query.trim().toLowerCase();
    if (q.isNotEmpty) {
      filtered = filtered.where(
        (post) =>
            post.title.toLowerCase().contains(q) ||
            post.description.toLowerCase().contains(q) ||
            post.itemReplacement.toLowerCase().contains(q),
      );
    }

    final locCode = query.locationCode.trim();
    final locLabel = query.location.trim().toLowerCase();
    if (locCode.isNotEmpty && locLabel.isNotEmpty) {
      filtered = filtered.where(
        (post) =>
            post.locationCode == locCode ||
            post.itemLocation.toLowerCase().contains(locLabel),
      );
    } else if (locCode.isNotEmpty) {
      filtered = filtered.where((post) => post.locationCode == locCode);
    } else if (locLabel.isNotEmpty) {
      filtered = filtered.where(
        (post) => post.itemLocation.toLowerCase().contains(locLabel),
      );
    }

    if (query.condition != null) {
      filtered = filtered.where((post) => post.condition == query.condition);
    }
    if (query.status != null) {
      filtered = filtered.where((post) => post.status == query.status);
    }

    final sorted = filtered.toList();
    sorted.sort((a, b) {
      switch (query.sort) {
        case PostSortOrder.oldest:
          return a.createdAt.compareTo(b.createdAt);
        case PostSortOrder.offer:
          final countCmp = b.offersCount.compareTo(a.offersCount);
          return countCmp != 0 ? countCmp : b.createdAt.compareTo(a.createdAt);
        case PostSortOrder.newest:
          return b.createdAt.compareTo(a.createdAt);
      }
    });

    final totalCount = sorted.length;
    final page = max(1, query.page);
    final start = (page - 1) * pageSize;
    final end = min(totalCount, start + pageSize);
    final slice = start < totalCount
        ? sorted.sublist(start, end)
        : <ProfilePost>[];

    return PostsPageResult(
      count: totalCount,
      currentPage: page,
      hasNext: end < totalCount,
      results: slice,
    );
  }

  @override
  Future<ProfilePost> fetchPostDetail(String postId) async {
    return _posts[_findPostIndex(postId)];
  }

  @override
  Future<ProfilePost> createPost(PostDraft draft) async {
    if (draft.title.trim().isEmpty) {
      throw const ProfilePostException(
        'Nama barang wajib diisi.',
        statusCode: 400,
      );
    }
    if (draft.description.trim().isEmpty) {
      throw const ProfilePostException(
        'Deskripsi wajib diisi.',
        statusCode: 400,
      );
    }
    final category = PostCategory.fromCode(draft.category.trim());
    if (category == null) {
      throw const ProfilePostException(
        'Kategori barang wajib dipilih.',
        statusCode: 400,
      );
    }

    final resolvedCode =
        draft.locationCode.trim().isEmpty && draft.itemLocation.trim().isEmpty
        ? _userSummary.defaultLocationCode
        : draft.locationCode.trim();
    final resolvedLabel = draft.itemLocation.trim().isEmpty
        ? _resolveLabelForCode(resolvedCode) ??
              _userSummary.defaultLocationLabel
        : draft.itemLocation.trim();
    final thumb = draft.thumbnail.trim().isEmpty
        ? defaultPostThumbnailUrl
        : draft.thumbnail.trim();

    final created = ProfilePost(
      id: 'demo-post-${_nextId++}',
      title: draft.title.trim(),
      description: draft.description.trim(),
      thumbnail: thumb,
      itemLocation: resolvedLabel,
      locationCode: resolvedCode,
      categoryCode: category.code,
      categoryLabel: category.label,
      condition: draft.condition,
      conditionLabel: draft.condition.label,
      status: PostStatus.available,
      statusLabel: PostStatus.available.label,
      itemReplacement: draft.itemReplacement.trim(),
      createdAt: DateTime.now(),
      offersCount: 0,
    );
    _posts.insert(0, created);
    return created;
  }

  @override
  Future<ProfilePost> updatePost(String postId, PostDraft draft) async {
    final index = _findPostIndex(postId);
    final existing = _posts[index];
    if (!existing.canEditOrDelete) {
      throw const ProfilePostException(
        'Post tidak dapat diedit saat negosiasi/sudah dibarter.',
        statusCode: 400,
      );
    }
    final category = PostCategory.fromCode(draft.category.trim());
    if (existing.categoryCode.isNotEmpty && category == null) {
      throw const ProfilePostException(
        'Kategori barang wajib dipilih.',
        statusCode: 400,
      );
    }

    final resolvedCode =
        draft.locationCode.trim().isEmpty && draft.itemLocation.trim().isEmpty
        ? existing.locationCode
        : draft.locationCode.trim();
    final resolvedLabel = draft.itemLocation.trim().isEmpty
        ? (_resolveLabelForCode(resolvedCode) ?? existing.itemLocation)
        : draft.itemLocation.trim();
    final thumb = draft.thumbnail.trim().isEmpty
        ? defaultPostThumbnailUrl
        : draft.thumbnail.trim();

    final updated = existing.copyWith(
      title: draft.title.trim().isEmpty ? existing.title : draft.title.trim(),
      description: draft.description.trim().isEmpty
          ? existing.description
          : draft.description.trim(),
      thumbnail: thumb,
      itemLocation: resolvedLabel,
      locationCode: resolvedCode,
      categoryCode: category?.code ?? existing.categoryCode,
      categoryLabel: category?.label ?? existing.categoryLabel,
      condition: draft.condition,
      conditionLabel: draft.condition.label,
      itemReplacement: draft.itemReplacement.trim(),
      updatedAt: DateTime.now(),
    );
    _posts[index] = updated;
    return updated;
  }

  @override
  Future<void> deletePost(String postId) async {
    final index = _findPostIndex(postId);
    if (!_posts[index].canEditOrDelete) {
      throw const ProfilePostException(
        'Post tidak dapat dihapus saat negosiasi/sudah dibarter.',
        statusCode: 400,
      );
    }
    _posts.removeAt(index);
    _offersByPost.remove(postId);
  }

  @override
  Future<List<BarterOffer>> fetchOffers(String postId) async {
    _findPostIndex(postId);
    return List.unmodifiable(_offersByPost[postId] ?? const []);
  }

  @override
  Future<void> selectOffer(String postId, int offerId) async {
    final index = _findPostIndex(postId);
    final post = _posts[index];
    if (post.status == PostStatus.bartered) {
      throw const ProfilePostException(
        'Barter sudah selesai.',
        statusCode: 400,
      );
    }
    final offers = _offersByPost[postId] ?? const [];
    final chosenIndex = offers.indexWhere((o) => o.id == offerId);
    if (chosenIndex == -1) {
      throw const ProfilePostException(
        'Penawaran tidak ditemukan.',
        statusCode: 404,
      );
    }

    final updatedOffers = [
      for (final offer in offers)
        offer.copyWith(isSelected: offer.id == offerId),
    ];
    _offersByPost[postId] = updatedOffers;
    final chosen = updatedOffers[chosenIndex];
    _posts[index] = post.copyWith(
      status: PostStatus.negotiating,
      statusLabel: PostStatus.negotiating.label,
      selectedOffer: SelectedOfferSummary(
        id: chosen.id,
        offererName: chosen.offererName,
        offererContact: chosen.offererContact,
        offeredItemTitle: chosen.offeredItemTitle,
        offeredItemDescription: chosen.offeredItemDescription,
      ),
      updatedAt: DateTime.now(),
    );
  }

  @override
  Future<void> cancelNegotiation(String postId) async {
    final index = _findPostIndex(postId);
    final post = _posts[index];
    if (post.status != PostStatus.negotiating) {
      throw const ProfilePostException(
        'Post tidak sedang dalam negosiasi.',
        statusCode: 400,
      );
    }
    final offers = _offersByPost[postId];
    if (offers != null) {
      _offersByPost[postId] = [
        for (final offer in offers) offer.copyWith(isSelected: false),
      ];
    }
    _posts[index] = post.copyWith(
      status: PostStatus.available,
      statusLabel: PostStatus.available.label,
      clearSelectedOffer: true,
      updatedAt: DateTime.now(),
    );
  }

  @override
  Future<void> completeBarter(String postId) async {
    final index = _findPostIndex(postId);
    final post = _posts[index];
    if (post.status != PostStatus.negotiating) {
      throw const ProfilePostException(
        'Hanya post dalam negosiasi yang bisa diselesaikan.',
        statusCode: 400,
      );
    }
    if (post.selectedOffer == null) {
      throw const ProfilePostException(
        'Pilih penawar sebelum menyelesaikan barter.',
        statusCode: 400,
      );
    }
    _posts[index] = post.copyWith(
      status: PostStatus.bartered,
      statusLabel: PostStatus.bartered.label,
      completedAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  @override
  Future<BarterReviewEntry> submitReview(
    String postId, {
    required int rating,
    required String comment,
  }) async {
    final index = _findPostIndex(postId);
    final post = _posts[index];
    if (post.status != PostStatus.bartered) {
      throw const ProfilePostException(
        'Barter belum selesai.',
        statusCode: 400,
      );
    }
    if (post.selectedOffer == null) {
      throw const ProfilePostException(
        'Data penawar tidak ditemukan.',
        statusCode: 400,
      );
    }
    final clampedRating = rating.clamp(1, 5);
    final entry = BarterReviewEntry(
      rating: clampedRating,
      comment: comment.trim(),
    );
    _posts[index] = post.copyWith(
      reviews: post.reviews.copyWith(toOfferer: entry),
      updatedAt: DateTime.now(),
    );
    return entry;
  }

  @override
  Future<List<RegionOption>> searchRegions(String query) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return _regions;
    return _regions
        .where(
          (region) =>
              region.name.toLowerCase().contains(q) ||
              region.code.toLowerCase().contains(q),
        )
        .toList();
  }

  String? _resolveLabelForCode(String code) {
    for (final region in _regions) {
      if (region.code == code) return region.name;
    }
    return null;
  }
}
