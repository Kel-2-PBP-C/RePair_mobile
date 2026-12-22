import 'package:json_annotation/json_annotation.dart';

part 'bid_response.g.dart';

String _asString(Object? value) => value?.toString() ?? '';

class BidReplacementType {
  static const goods = 'goods';
  static const service = 'service';
}

class BidCondition {
  static const newItem = 'NEW';
  static const good = 'GOOD';
  static const repair = 'REPAIR';
}

class BidStatus {
  static const pending = 'pending';
  static const accepted = 'accepted';
  static const rejected = 'rejected';
}

@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class Bid {
  const Bid({
    required this.id,
    required this.target,
    this.bidder = '',
    this.replacementType = '',
    this.replacementItem = '',
    this.replacementDescription = '',
    this.replacementThumbnail = '',
    this.replacementLocation = '',
    this.replacementLocationCode = '',
    this.replacementCategory = '',
    this.itemYear,
    this.condition = '',
    this.conditionPercentage,
    this.status = '',
    this.createdAt,
  });

  factory Bid.fromJson(Map<String, dynamic> json) => _$BidFromJson(json);

  @JsonKey(fromJson: _asString)
  final String id;
  @JsonKey(fromJson: _asString)
  final String target; // id barter
  @JsonKey(fromJson: _asString)
  final String bidder; // id user
  @JsonKey(defaultValue: '')
  final String replacementType;
  @JsonKey(defaultValue: '')
  final String replacementItem;
  @JsonKey(defaultValue: '')
  final String replacementDescription;
  @JsonKey(defaultValue: '')
  final String replacementThumbnail;
  @JsonKey(defaultValue: '')
  final String replacementLocation;
  @JsonKey(defaultValue: '')
  final String replacementLocationCode;
  @JsonKey(defaultValue: '')
  final String replacementCategory;
  final int? itemYear;
  @JsonKey(defaultValue: '')
  final String condition;
  final int? conditionPercentage;
  @JsonKey(defaultValue: '')
  final String status;
  final DateTime? createdAt;

  Bid copyWith({
    String? id,
    String? target,
    String? bidder,
    String? replacementType,
    String? replacementItem,
    String? replacementDescription,
    String? replacementThumbnail,
    String? replacementLocation,
    String? replacementLocationCode,
    String? replacementCategory,
    int? itemYear,
    String? condition,
    int? conditionPercentage,
    String? status,
    DateTime? createdAt,
  }) {
    return Bid(
      id: id ?? this.id,
      target: target ?? this.target,
      bidder: bidder ?? this.bidder,
      replacementType: replacementType ?? this.replacementType,
      replacementItem: replacementItem ?? this.replacementItem,
      replacementDescription:
          replacementDescription ?? this.replacementDescription,
      replacementThumbnail: replacementThumbnail ?? this.replacementThumbnail,
      replacementLocation: replacementLocation ?? this.replacementLocation,
      replacementLocationCode:
          replacementLocationCode ?? this.replacementLocationCode,
      replacementCategory: replacementCategory ?? this.replacementCategory,
      itemYear: itemYear ?? this.itemYear,
      condition: condition ?? this.condition,
      conditionPercentage: conditionPercentage ?? this.conditionPercentage,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

@JsonSerializable(
  fieldRename: FieldRename.snake,
  includeIfNull: false,
  createFactory: false,
)
class BidRequest {
  const BidRequest({
    required this.target,
    required this.replacementItem,
    required this.replacementDescription,
    this.replacementType = BidReplacementType.goods,
    this.condition = BidCondition.good,
    this.itemYear,
    this.replacementThumbnail,
    this.replacementLocation,
    this.replacementLocationCode,
    this.replacementCategory,
  });

  final String target;
  final String replacementItem;
  final String replacementDescription;
  final String replacementType;
  final String condition;
  final int? itemYear;
  final String? replacementThumbnail;
  final String? replacementLocation;
  final String? replacementLocationCode;
  final String? replacementCategory;

  Map<String, dynamic> toJson() => _$BidRequestToJson(this);
}
