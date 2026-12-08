// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'transaction.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Transaction _$TransactionFromJson(Map<String, dynamic> json) => Transaction(
  id: json['id'] as String?,
  swapRequest: json['swap_request'] as String,
  method:
      $enumDecodeNullable(_$TransactionMethodEnumMap, json['method']) ??
      TransactionMethod.meetup,
  status:
      $enumDecodeNullable(_$TransactionStatusEnumMap, json['status']) ??
      TransactionStatus.waiting,
  requesterCourier: json['requester_courier'] as String?,
  requesterResi: json['requester_resi'] as String?,
  requesterDeliveryEstimate: json['requester_delivery_estimate'] == null
      ? null
      : DateTime.parse(json['requester_delivery_estimate'] as String),
  requesterResiValid: json['requester_resi_valid'] as bool? ?? false,
  requesterReceived: json['requester_received'] as bool? ?? false,
  requesterReceivedAt: json['requester_received_at'] == null
      ? null
      : DateTime.parse(json['requester_received_at'] as String),
  ownerCourier: json['owner_courier'] as String?,
  ownerResi: json['owner_resi'] as String?,
  ownerDeliveryEstimate: json['owner_delivery_estimate'] == null
      ? null
      : DateTime.parse(json['owner_delivery_estimate'] as String),
  ownerResiValid: json['owner_resi_valid'] as bool? ?? false,
  ownerReceived: json['owner_received'] as bool? ?? false,
  ownerReceivedAt: json['owner_received_at'] == null
      ? null
      : DateTime.parse(json['owner_received_at'] as String),
  meetupDate: json['meetup_date'] == null
      ? null
      : DateTime.parse(json['meetup_date'] as String),
  meetupLocation: json['meetup_location'] as String?,
  createdAt: json['created_at'] == null
      ? null
      : DateTime.parse(json['created_at'] as String),
  completedAt: json['completed_at'] == null
      ? null
      : DateTime.parse(json['completed_at'] as String),
  reportedAt: json['reported_at'] == null
      ? null
      : DateTime.parse(json['reported_at'] as String),
  requesterStarted: json['requester_started'] as bool? ?? false,
  ownerStarted: json['owner_started'] as bool? ?? false,
);

Map<String, dynamic> _$TransactionToJson(
  Transaction instance,
) => <String, dynamic>{
  'swap_request': instance.swapRequest,
  'method': _$TransactionMethodEnumMap[instance.method]!,
  'status': _$TransactionStatusEnumMap[instance.status]!,
  'requester_courier': instance.requesterCourier,
  'requester_resi': instance.requesterResi,
  'requester_delivery_estimate': instance.requesterDeliveryEstimate
      ?.toIso8601String(),
  'requester_resi_valid': instance.requesterResiValid,
  'requester_received': instance.requesterReceived,
  'requester_received_at': instance.requesterReceivedAt?.toIso8601String(),
  'owner_courier': instance.ownerCourier,
  'owner_resi': instance.ownerResi,
  'owner_delivery_estimate': instance.ownerDeliveryEstimate?.toIso8601String(),
  'owner_resi_valid': instance.ownerResiValid,
  'owner_received': instance.ownerReceived,
  'owner_received_at': instance.ownerReceivedAt?.toIso8601String(),
  'meetup_date': instance.meetupDate?.toIso8601String(),
  'meetup_location': instance.meetupLocation,
  'completed_at': instance.completedAt?.toIso8601String(),
  'reported_at': instance.reportedAt?.toIso8601String(),
  'requester_started': instance.requesterStarted,
  'owner_started': instance.ownerStarted,
};

const _$TransactionMethodEnumMap = {
  TransactionMethod.meetup: 'Meetup',
  TransactionMethod.delivery: 'Delivery',
};

const _$TransactionStatusEnumMap = {
  TransactionStatus.waiting: 'Waiting',
  TransactionStatus.inProgress: 'InProgress',
  TransactionStatus.completed: 'Completed',
  TransactionStatus.cancelled: 'Cancelled',
  TransactionStatus.disputed: 'Disputed',
};
