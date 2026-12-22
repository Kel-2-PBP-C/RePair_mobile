// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'barter_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

BarterDetailResponse _$BarterDetailResponseFromJson(
  Map<String, dynamic> json,
) => BarterDetailResponse(
  barter: BarterItem.fromJson(json['barter'] as Map<String, dynamic>),
  owner: BarterOwner.fromJson(json['owner'] as Map<String, dynamic>),
  isOwner: json['is_owner'] as bool? ?? false,
  otherItems:
      (json['other_items'] as List<dynamic>?)
          ?.map((e) => BarterItem.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  inCart: json['in_cart'] as bool? ?? false,
  userHasOffered: json['user_has_offered'] as bool? ?? false,
  isSelectedOfferer: json['is_selected_offerer'] as bool? ?? false,
  myOffer: _bidFromJson(json['my_offer']),
  selectedOffer: _selectedOfferFromJson(json['selected_offer']),
  reviews: _reviewsFromJson(json['reviews']),
);

BarterOwner _$BarterOwnerFromJson(Map<String, dynamic> json) => BarterOwner(
  id: _asString(json['id']),
  username: json['username'] as String,
  name: json['name'] as String,
  initials: json['initials'] as String? ?? '',
  contact: json['contact'] as String? ?? '',
  rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
  reviewCount: (json['review_count'] as num?)?.toInt() ?? 0,
);

BarterItem _$BarterItemFromJson(Map<String, dynamic> json) => BarterItem(
  id: _asString(json['id']),
  title: json['title'] as String,
  description: json['description'] as String? ?? '',
  thumbnail: json['thumbnail'] as String? ?? '',
  condition: json['condition'] as String? ?? '',
  conditionPercentage: (json['condition_percentage'] as num?)?.toInt(),
  itemYear: (json['item_year'] as num?)?.toInt(),
  itemReplacement: json['item_replacement'] as String? ?? '',
  itemLocation: json['item_location'] as String? ?? '',
  locationCode: json['location_code'] as String? ?? '',
  category: json['category'] as String? ?? '',
  categoryLabel: json['category_label'] as String? ?? '',
  status: json['status'] as String? ?? '',
  statusLabel: json['status_label'] as String? ?? '',
  createdAt: json['created_at'] == null
      ? null
      : DateTime.parse(json['created_at'] as String),
  updatedAt: json['updated_at'] == null
      ? null
      : DateTime.parse(json['updated_at'] as String),
  completedAt: json['completed_at'] == null
      ? null
      : DateTime.parse(json['completed_at'] as String),
);
