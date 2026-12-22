import 'package:json_annotation/json_annotation.dart';
import 'package:repair_mobile/barter_details/models/bid_response.dart';
import 'package:repair_mobile/profile-post/models/profile_post_models.dart';

part 'barter_response.g.dart';

String _asString(Object? value) => value?.toString() ?? '';

Bid? _bidFromJson(Object? raw) {
  if (raw is! Map) return null;
  final map = Map<String, dynamic>.from(raw);
  final id = (map['id'] ?? map['bid_id'] ?? map['offer_id'] ?? '')
      .toString()
      .trim();
  final target = (map['target'] ?? map['post'] ?? '').toString().trim();
  final item = (map['replacement_item'] ?? map['offered_item_title'] ?? '')
      .toString();
  final description =
      (map['replacement_description'] ?? map['offered_item_description'] ?? '')
          .toString();
  if (id.isEmpty && item.isEmpty) return null;
  return Bid(
    id: id,
    target: target,
    bidder: (map['bidder'] ?? '').toString(),
    replacementType: (map['replacement_type'] ?? BidReplacementType.goods)
        .toString(),
    replacementItem: item,
    replacementDescription: description,
    replacementThumbnail:
        (map['replacement_thumbnail'] ?? map['offered_item_thumbnail'] ?? '')
            .toString(),
    replacementLocation:
        (map['replacement_location'] ?? map['offered_item_location'] ?? '')
            .toString(),
    replacementLocationCode:
        (map['replacement_location_code'] ??
                map['offered_item_location_code'] ??
                '')
            .toString(),
    replacementCategory:
        (map['replacement_category'] ?? map['offered_item_category'] ?? '')
            .toString(),
    condition:
        (map['condition'] ?? map['offered_item_condition'] ?? BidCondition.good)
            .toString(),
    status: (map['status'] ?? BidStatus.pending).toString(),
    createdAt: DateTime.tryParse((map['created_at'] ?? '').toString()),
  );
}

SelectedOfferSummary? _selectedOfferFromJson(Object? raw) {
  if (raw is! Map) return null;
  final map = Map<String, dynamic>.from(raw);
  return SelectedOfferSummary(
    id: (map['id'] as num?)?.toInt() ?? 0,
    offererName: (map['offerer_name'] ?? '').toString(),
    offererContact: (map['offerer_contact'] ?? '').toString(),
    offeredItemTitle: (map['offered_item_title'] ?? '').toString(),
    offeredItemDescription: (map['offered_item_description'] ?? '').toString(),
  );
}

PostReviews? _reviewsFromJson(Object? raw) {
  if (raw is! Map) return null;
  return PostReviews.fromJson(Map<String, dynamic>.from(raw));
}

@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class BarterDetailResponse {
  const BarterDetailResponse({
    required this.barter,
    required this.owner,
    this.isOwner = false,
    this.otherItems = const [],
    this.inCart = false,
    this.userHasOffered = false,
    this.isSelectedOfferer = false,
    this.myOffer,
    this.selectedOffer,
    this.reviews,
  });

  factory BarterDetailResponse.fromJson(Map<String, dynamic> json) =>
      _$BarterDetailResponseFromJson(json);

  final BarterItem barter;
  final BarterOwner owner;
  final bool isOwner;
  final List<BarterItem> otherItems;
  @JsonKey(defaultValue: false)
  final bool inCart;
  @JsonKey(defaultValue: false)
  final bool userHasOffered;
  @JsonKey(defaultValue: false)
  final bool isSelectedOfferer;
  @JsonKey(fromJson: _bidFromJson)
  final Bid? myOffer;
  @JsonKey(fromJson: _selectedOfferFromJson)
  final SelectedOfferSummary? selectedOffer;
  @JsonKey(fromJson: _reviewsFromJson)
  final PostReviews? reviews;

  BarterDetailResponse copyWith({
    BarterItem? barter,
    BarterOwner? owner,
    bool? isOwner,
    List<BarterItem>? otherItems,
    bool? inCart,
    bool? userHasOffered,
    bool? isSelectedOfferer,
    Bid? myOffer,
    bool clearMyOffer = false,
    SelectedOfferSummary? selectedOffer,
    PostReviews? reviews,
  }) {
    return BarterDetailResponse(
      barter: barter ?? this.barter,
      owner: owner ?? this.owner,
      isOwner: isOwner ?? this.isOwner,
      otherItems: otherItems ?? this.otherItems,
      inCart: inCart ?? this.inCart,
      userHasOffered: userHasOffered ?? this.userHasOffered,
      isSelectedOfferer: isSelectedOfferer ?? this.isSelectedOfferer,
      myOffer: clearMyOffer ? null : (myOffer ?? this.myOffer),
      selectedOffer: selectedOffer ?? this.selectedOffer,
      reviews: reviews ?? this.reviews,
    );
  }
}

@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class BarterOwner {
  const BarterOwner({
    required this.id,
    required this.username,
    required this.name,
    this.initials = '',
    this.contact = '',
    this.rating = 0.0,
    this.reviewCount = 0,
  });

  factory BarterOwner.fromJson(Map<String, dynamic> json) =>
      _$BarterOwnerFromJson(json);

  @JsonKey(fromJson: _asString)
  final String id;
  final String username;
  final String name;
  @JsonKey(defaultValue: '')
  final String initials;
  @JsonKey(defaultValue: '')
  final String contact;
  @JsonKey(defaultValue: 0.0)
  final double rating;
  @JsonKey(defaultValue: 0)
  final int reviewCount;

  int get stars => rating.round().clamp(0, 5);
}

@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class BarterItem {
  const BarterItem({
    required this.id,
    required this.title,
    this.description = '',
    this.thumbnail = '',
    this.condition = '',
    this.conditionPercentage,
    this.itemYear,
    this.itemReplacement = '',
    this.itemLocation = '',
    this.locationCode = '',
    this.category = '',
    this.categoryLabel = '',
    this.status = '',
    this.statusLabel = '',
    this.createdAt,
    this.updatedAt,
    this.completedAt,
  });

  factory BarterItem.fromJson(Map<String, dynamic> json) =>
      _$BarterItemFromJson(json);

  @JsonKey(fromJson: _asString)
  final String id;
  final String title;
  @JsonKey(defaultValue: '')
  final String description;
  @JsonKey(defaultValue: '')
  final String thumbnail;
  @JsonKey(defaultValue: '')
  final String condition;
  final int? conditionPercentage;
  final int? itemYear;
  @JsonKey(defaultValue: '')
  final String itemReplacement;
  @JsonKey(defaultValue: '')
  final String itemLocation;
  @JsonKey(defaultValue: '')
  final String locationCode;
  @JsonKey(defaultValue: '')
  final String category;
  @JsonKey(defaultValue: '')
  final String categoryLabel;
  @JsonKey(defaultValue: '')
  final String status;
  @JsonKey(defaultValue: '')
  final String statusLabel;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? completedAt;

  static const Map<String, String> _conditionLabels = {
    'NEW': 'Baru',
    'GOOD': 'Bekas - Layak Pakai',
    'REPAIR': 'Butuh Perbaikan',
    'PARTS': 'Butuh Perbaikan',
  };

  String get yearText => itemYear?.toString() ?? '-';

  String get conditionText {
    final trimmed = condition.trim();
    if (trimmed.isEmpty) return '';
    return _conditionLabels[trimmed.toUpperCase()] ?? trimmed;
  }
}
