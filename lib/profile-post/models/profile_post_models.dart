import 'dart:collection';

/// Fallback thumbnail used when a post has no image URL, matching Django backend.
const String defaultPostThumbnailUrl =
    'https://placehold.co/300x300/e3f4ea/0d5c31?text=RePair+Item';

enum PostCondition {
  newCondition('NEW', 'Baru'),
  good('GOOD', 'Bekas - Layak Pakai'),
  repair('REPAIR', 'Butuh Perbaikan');

  const PostCondition(this.code, this.label);

  final String code;
  final String label;

  static PostCondition fromCode(String? value) {
    return PostCondition.values.firstWhere(
      (item) => item.code == value,
      orElse: () => PostCondition.good,
    );
  }
}

enum PostStatus {
  available('AVAILABLE', 'Tersedia'),
  negotiating('NEGOTIATING', 'Dalam Negosiasi'),
  bartered('BARTERED', 'Sudah Dibarter');

  const PostStatus(this.code, this.label);

  final String code;
  final String label;

  static PostStatus fromCode(String? value) {
    return PostStatus.values.firstWhere(
      (item) => item.code == value,
      orElse: () => PostStatus.available,
    );
  }
}

enum PostCategory {
  elektronik('elektronik', 'Elektronik'),
  buku('buku', 'Buku'),
  pakaian('pakaian', 'Pakaian'),
  perabot('perabot', 'Perabot'),
  hobi('hobi', 'Hobi');

  const PostCategory(this.code, this.label);

  final String code;
  final String label;

  static PostCategory? fromCode(String? value) {
    if (value == null || value.isEmpty) return null;
    for (final category in PostCategory.values) {
      if (category.code == value) return category;
    }
    return null;
  }
}

enum PostSortOrder {
  newest('newest', 'Terbaru'),
  offer('offer', 'Tawaran terbanyak'),
  oldest('oldest', 'Terlama');

  const PostSortOrder(this.code, this.label);

  final String code;
  final String label;
}

enum StatsPeriod {
  month('M', 'Bulan ini'),
  year('Y', 'Tahun ini'),
  all('A', 'Semua');

  const StatsPeriod(this.code, this.label);

  final String code;
  final String label;
}

class RegionOption {
  const RegionOption({required this.code, required this.name});

  factory RegionOption.fromJson(Map<String, dynamic> json) {
    return RegionOption(
      code: (json['code'] ?? '').toString(),
      name: (json['name'] ?? json['label'] ?? '').toString(),
    );
  }

  final String code;
  final String name;
}

class SelectedOfferSummary {
  const SelectedOfferSummary({
    required this.id,
    required this.offererName,
    required this.offererContact,
    required this.offeredItemTitle,
    required this.offeredItemDescription,
  });

  factory SelectedOfferSummary.fromJson(Map<String, dynamic> json) {
    return SelectedOfferSummary(
      id: (json['id'] as num).toInt(),
      offererName: (json['offerer_name'] ?? '').toString(),
      offererContact: (json['offerer_contact'] ?? '').toString(),
      offeredItemTitle: (json['offered_item_title'] ?? '').toString(),
      offeredItemDescription: (json['offered_item_description'] ?? '')
          .toString(),
    );
  }

  final int id;
  final String offererName;
  final String offererContact;
  final String offeredItemTitle;
  final String offeredItemDescription;
}

class BarterOffer {
  const BarterOffer({
    required this.id,
    this.bidId,
    required this.offererName,
    required this.offererDomicile,
    required this.offererContact,
    required this.offeredItemTitle,
    required this.offeredItemDescription,
    this.offeredItemThumbnail = '',
    this.offeredItemLocation = '',
    this.offeredItemLocationCode = '',
    this.offeredItemCategory = '',
    this.offeredItemCondition = '',
    this.isSelected = false,
    this.createdAt,
  });

  factory BarterOffer.fromJson(Map<String, dynamic> json) {
    final bidId = (json['bid_id'] ?? '').toString().trim();
    return BarterOffer(
      id: (json['id'] as num).toInt(),
      bidId: bidId.isEmpty ? null : bidId,
      offererName: (json['offerer_name'] ?? '').toString(),
      offererDomicile: (json['offerer_domicile'] ?? '').toString(),
      offererContact: (json['offerer_contact'] ?? '').toString(),
      offeredItemTitle: (json['offered_item_title'] ?? '').toString(),
      offeredItemDescription: (json['offered_item_description'] ?? '')
          .toString(),
      offeredItemThumbnail: (json['offered_item_thumbnail'] ?? '').toString(),
      offeredItemLocation: (json['offered_item_location'] ?? '').toString(),
      offeredItemLocationCode: (json['offered_item_location_code'] ?? '')
          .toString(),
      offeredItemCategory: (json['offered_item_category'] ?? '').toString(),
      offeredItemCondition: (json['offered_item_condition'] ?? '').toString(),
      isSelected: json['is_selected'] == true,
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()),
    );
  }

  final int id;
  final String? bidId;
  final String offererName;
  final String offererDomicile;
  final String offererContact;
  final String offeredItemTitle;
  final String offeredItemDescription;
  final String offeredItemThumbnail;
  final String offeredItemLocation;
  final String offeredItemLocationCode;
  final String offeredItemCategory;
  final String offeredItemCondition;
  final bool isSelected;
  final DateTime? createdAt;

  bool get isBid => bidId != null && bidId!.isNotEmpty;

  BarterOffer copyWith({bool? isSelected}) {
    return BarterOffer(
      id: id,
      bidId: bidId,
      offererName: offererName,
      offererDomicile: offererDomicile,
      offererContact: offererContact,
      offeredItemTitle: offeredItemTitle,
      offeredItemDescription: offeredItemDescription,
      offeredItemThumbnail: offeredItemThumbnail,
      offeredItemLocation: offeredItemLocation,
      offeredItemLocationCode: offeredItemLocationCode,
      offeredItemCategory: offeredItemCategory,
      offeredItemCondition: offeredItemCondition,
      isSelected: isSelected ?? this.isSelected,
      createdAt: createdAt,
    );
  }
}

class BarterReviewEntry {
  const BarterReviewEntry({required this.rating, required this.comment});

  factory BarterReviewEntry.fromJson(Map<String, dynamic> json) {
    return BarterReviewEntry(
      rating: (json['rating'] as num).toInt(),
      comment: (json['comment'] ?? '').toString(),
    );
  }

  final int rating;
  final String comment;
}

class PostReviews {
  const PostReviews({this.toOfferer, this.toOwner});

  factory PostReviews.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const PostReviews();
    final offererJson = json['to_offerer'];
    final ownerJson = json['to_owner'];
    return PostReviews(
      toOfferer: offererJson is Map<String, dynamic>
          ? BarterReviewEntry.fromJson(offererJson)
          : null,
      toOwner: ownerJson is Map<String, dynamic>
          ? BarterReviewEntry.fromJson(ownerJson)
          : null,
    );
  }

  final BarterReviewEntry? toOfferer;
  final BarterReviewEntry? toOwner;

  PostReviews copyWith({
    BarterReviewEntry? toOfferer,
    BarterReviewEntry? toOwner,
  }) {
    return PostReviews(
      toOfferer: toOfferer ?? this.toOfferer,
      toOwner: toOwner ?? this.toOwner,
    );
  }
}

class ProfilePost {
  const ProfilePost({
    required this.id,
    this.ownerId,
    required this.title,
    required this.description,
    required this.thumbnail,
    required this.itemLocation,
    required this.locationCode,
    required this.categoryCode,
    required this.categoryLabel,
    required this.condition,
    required this.conditionLabel,
    required this.status,
    required this.statusLabel,
    required this.itemReplacement,
    this.selectedOffer,
    this.reviews = const PostReviews(),
    this.completedAt,
    required this.createdAt,
    this.updatedAt,
    this.offersCount = 0,
  });

  factory ProfilePost.fromJson(Map<String, dynamic> json) {
    final condition = PostCondition.fromCode(json['condition']?.toString());
    final status = PostStatus.fromCode(json['status']?.toString());
    final categoryCode = (json['category'] ?? '').toString();
    final categoryEnum = PostCategory.fromCode(categoryCode);
    final selectedJson = json['selected_offer'];
    final reviewsJson = json['reviews'];

    return ProfilePost(
      id: (json['id'] ?? '').toString(),
      ownerId: json['owner'] is num ? (json['owner'] as num).toInt() : null,
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      thumbnail: ((json['thumbnail'] ?? '').toString().trim().isEmpty)
          ? defaultPostThumbnailUrl
          : json['thumbnail'].toString(),
      itemLocation: (json['item_location'] ?? '').toString(),
      locationCode: (json['location_code'] ?? '').toString(),
      categoryCode: categoryCode,
      categoryLabel: (json['category_label'] ?? categoryEnum?.label ?? '')
          .toString(),
      condition: condition,
      conditionLabel: (json['condition_label'] ?? condition.label).toString(),
      status: status,
      statusLabel: (json['status_label'] ?? status.label).toString(),
      itemReplacement: (json['item_replacement'] ?? '').toString(),
      selectedOffer: selectedJson is Map<String, dynamic>
          ? SelectedOfferSummary.fromJson(selectedJson)
          : null,
      reviews: reviewsJson is Map<String, dynamic>
          ? PostReviews.fromJson(reviewsJson)
          : const PostReviews(),
      completedAt: DateTime.tryParse((json['completed_at'] ?? '').toString()),
      createdAt:
          DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
      updatedAt: DateTime.tryParse((json['updated_at'] ?? '').toString()),
      offersCount: (json['offers_count'] as num?)?.toInt() ?? 0,
    );
  }

  final String id;
  final int? ownerId;
  final String title;
  final String description;
  final String thumbnail;
  final String itemLocation;
  final String locationCode;
  final String categoryCode;
  final String categoryLabel;
  final PostCondition condition;
  final String conditionLabel;
  final PostStatus status;
  final String statusLabel;
  final String itemReplacement;
  final SelectedOfferSummary? selectedOffer;
  final PostReviews reviews;
  final DateTime? completedAt;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final int offersCount;

  bool get canEditOrDelete => status == PostStatus.available;

  ProfilePost copyWith({
    String? title,
    String? description,
    String? thumbnail,
    String? itemLocation,
    String? locationCode,
    String? categoryCode,
    String? categoryLabel,
    PostCondition? condition,
    String? conditionLabel,
    PostStatus? status,
    String? statusLabel,
    String? itemReplacement,
    SelectedOfferSummary? selectedOffer,
    bool clearSelectedOffer = false,
    PostReviews? reviews,
    DateTime? completedAt,
    DateTime? updatedAt,
    int? offersCount,
  }) {
    return ProfilePost(
      id: id,
      ownerId: ownerId,
      title: title ?? this.title,
      description: description ?? this.description,
      thumbnail: thumbnail ?? this.thumbnail,
      itemLocation: itemLocation ?? this.itemLocation,
      locationCode: locationCode ?? this.locationCode,
      categoryCode: categoryCode ?? this.categoryCode,
      categoryLabel: categoryLabel ?? this.categoryLabel,
      condition: condition ?? this.condition,
      conditionLabel: conditionLabel ?? this.conditionLabel,
      status: status ?? this.status,
      statusLabel: statusLabel ?? this.statusLabel,
      itemReplacement: itemReplacement ?? this.itemReplacement,
      selectedOffer: clearSelectedOffer
          ? null
          : (selectedOffer ?? this.selectedOffer),
      reviews: reviews ?? this.reviews,
      completedAt: completedAt ?? this.completedAt,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      offersCount: offersCount ?? this.offersCount,
    );
  }
}

/// Request payload for creating or updating a post via `/api/profile-post/posts/`.
class PostDraft {
  const PostDraft({
    required this.title,
    required this.description,
    this.thumbnail = '',
    this.itemLocation = '',
    this.locationCode = '',
    this.category = '',
    required this.condition,
    this.itemReplacement = '',
  });

  final String title;
  final String description;
  final String thumbnail;
  final String itemLocation;
  final String locationCode;
  final String category;
  final PostCondition condition;
  final String itemReplacement;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'title': title.trim(),
      'description': description.trim(),
      'thumbnail': thumbnail.trim(),
      'item_location': itemLocation.trim(),
      'location_code': locationCode.trim(),
      'category': category.trim(),
      'condition': condition.code,
      'item_replacement': itemReplacement.trim(),
    };
  }
}

class PostsPageResult {
  PostsPageResult({
    required this.count,
    required this.currentPage,
    required this.hasNext,
    required List<ProfilePost> results,
  }) : results = UnmodifiableListView(results);

  final int count;
  final int currentPage;
  final bool hasNext;
  final UnmodifiableListView<ProfilePost> results;
}

class StatMetric {
  const StatMetric({
    required this.value,
    this.diff = 0,
    this.pct = 0,
    this.direction = 'neutral',
  });

  factory StatMetric.fromJson(Map<String, dynamic> json) {
    return StatMetric(
      value: (json['value'] as num?)?.toDouble() ?? 0,
      diff: (json['diff'] as num?)?.toDouble() ?? 0,
      pct: (json['pct'] as num?)?.toDouble() ?? 0,
      direction: (json['direction'] ?? 'neutral').toString(),
    );
  }

  final double value;
  final double diff;
  final double pct;
  final String direction;
}

class ProfileStats {
  const ProfileStats({
    required this.period,
    required this.showDelta,
    required this.rating,
    required this.posts,
  });

  factory ProfileStats.fromJson(Map<String, dynamic> json) {
    final periodCode = (json['period'] ?? 'A').toString();
    final period = StatsPeriod.values.firstWhere(
      (item) => item.code == periodCode,
      orElse: () => StatsPeriod.all,
    );
    return ProfileStats(
      period: period,
      showDelta: json['show_delta'] == true,
      rating: StatMetric.fromJson(
        (json['rating'] as Map<String, dynamic>?) ?? const {},
      ),
      posts: StatMetric.fromJson(
        (json['posts'] as Map<String, dynamic>?) ?? const {},
      ),
    );
  }

  final StatsPeriod period;
  final bool showDelta;
  final StatMetric rating;
  final StatMetric posts;
}

class PostFilterQuery {
  const PostFilterQuery({
    this.query = '',
    this.locationCode = '',
    this.location = '',
    this.condition,
    this.status,
    this.sort = PostSortOrder.newest,
    this.page = 1,
  });

  final String query;
  final String locationCode;
  final String location;
  final PostCondition? condition;
  final PostStatus? status;
  final PostSortOrder sort;
  final int page;

  bool get hasActiveFilters =>
      query.trim().isNotEmpty ||
      locationCode.trim().isNotEmpty ||
      location.trim().isNotEmpty ||
      condition != null ||
      status != null ||
      sort != PostSortOrder.newest;

  PostFilterQuery copyWith({
    String? query,
    String? locationCode,
    String? location,
    PostCondition? condition,
    bool clearCondition = false,
    PostStatus? status,
    bool clearStatus = false,
    PostSortOrder? sort,
    int? page,
  }) {
    return PostFilterQuery(
      query: query ?? this.query,
      locationCode: locationCode ?? this.locationCode,
      location: location ?? this.location,
      condition: clearCondition ? null : (condition ?? this.condition),
      status: clearStatus ? null : (status ?? this.status),
      sort: sort ?? this.sort,
      page: page ?? this.page,
    );
  }

  Map<String, String> toQueryParams() {
    return {
      if (query.trim().isNotEmpty) 'q': query.trim(),
      if (locationCode.trim().isNotEmpty) 'location_code': locationCode.trim(),
      if (location.trim().isNotEmpty) 'location': location.trim(),
      if (condition != null) 'condition': condition!.code,
      if (status != null) 'status': status!.code,
      'sort': sort.code,
      'page': page.toString(),
    };
  }
}

class ProfileUserSummary {
  const ProfileUserSummary({
    required this.displayName,
    required this.defaultLocationCode,
    required this.defaultLocationLabel,
    this.subtitle = '',
  });

  final String displayName;
  final String defaultLocationCode;
  final String defaultLocationLabel;
  final String subtitle;

  String get initials {
    final parts = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'RP';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }
}
