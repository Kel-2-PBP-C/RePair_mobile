// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bid_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Bid _$BidFromJson(Map<String, dynamic> json) => Bid(
  id: _asString(json['id']),
  target: _asString(json['target']),
  bidder: json['bidder'] == null ? '' : _asString(json['bidder']),
  replacementType: json['replacement_type'] as String? ?? '',
  replacementItem: json['replacement_item'] as String? ?? '',
  replacementDescription: json['replacement_description'] as String? ?? '',
  replacementThumbnail: json['replacement_thumbnail'] as String? ?? '',
  replacementLocation: json['replacement_location'] as String? ?? '',
  replacementLocationCode: json['replacement_location_code'] as String? ?? '',
  replacementCategory: json['replacement_category'] as String? ?? '',
  itemYear: (json['item_year'] as num?)?.toInt(),
  condition: json['condition'] as String? ?? '',
  conditionPercentage: (json['condition_percentage'] as num?)?.toInt(),
  status: json['status'] as String? ?? '',
  createdAt: json['created_at'] == null
      ? null
      : DateTime.parse(json['created_at'] as String),
);

Map<String, dynamic> _$BidRequestToJson(BidRequest instance) =>
    <String, dynamic>{
      'target': instance.target,
      'replacement_item': instance.replacementItem,
      'replacement_description': instance.replacementDescription,
      'replacement_type': instance.replacementType,
      'condition': instance.condition,
      'condition_percentage': ?instance.conditionPercentage,
      'item_year': ?instance.itemYear,
      'replacement_thumbnail': ?instance.replacementThumbnail,
      'replacement_location': ?instance.replacementLocation,
      'replacement_location_code': ?instance.replacementLocationCode,
      'replacement_category': ?instance.replacementCategory,
    };
