import 'package:json_annotation/json_annotation.dart';

part 'barter_response.g.dart';

String _asString(Object? value) => value?.toString() ?? '';

@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class BarterDetailResponse {
  const BarterDetailResponse({
    required this.barter,
    required this.owner,
    this.isOwner = false,
    this.otherItems = const [],
  });

  factory BarterDetailResponse.fromJson(Map<String, dynamic> json) =>
      _$BarterDetailResponseFromJson(json);

  final BarterItem barter;
  final BarterOwner owner;
  final bool isOwner;
  final List<BarterItem> otherItems;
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
    if (conditionPercentage != null) return '$conditionPercentage%';
    final trimmed = condition.trim();
    if (trimmed.isEmpty) return '';
    return _conditionLabels[trimmed.toUpperCase()] ?? trimmed;
  }
}
