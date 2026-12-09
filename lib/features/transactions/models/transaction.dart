import 'package:json_annotation/json_annotation.dart';

part 'transaction.g.dart';

enum TransactionMethod {
  @JsonValue('Meetup')
  meetup,
  @JsonValue('Delivery')
  delivery,
}

enum TransactionStatus {
  @JsonValue('Waiting')
  waiting,
  @JsonValue('InProgress')
  inProgress,
  @JsonValue('Completed')
  completed,
  @JsonValue('Cancelled')
  cancelled,
  @JsonValue('Disputed')
  disputed,
}

@JsonSerializable(fieldRename: FieldRename.snake)
class Transaction {
  const Transaction({
    required this.id,
    required this.swapRequest,
    this.method = TransactionMethod.meetup,
    this.status = TransactionStatus.waiting,
    this.requesterCourier,
    this.requesterResi,
    this.requesterDeliveryEstimate,
    this.requesterResiValid = false,
    this.requesterReceived = false,
    this.requesterReceivedAt,
    this.ownerCourier,
    this.ownerResi,
    this.ownerDeliveryEstimate,
    this.ownerResiValid = false,
    this.ownerReceived = false,
    this.ownerReceivedAt,
    this.meetupDate,
    this.meetupLocation,
    this.createdAt,
    this.completedAt,
    this.reportedAt,
    this.requesterStarted = false,
    this.ownerStarted = false,
  });

  factory Transaction.fromJson(Map<String, dynamic> json) =>
      _$TransactionFromJson(json);

  static String _stringFromJson(dynamic value) => value?.toString() ?? '';

  static TransactionMethod _methodFromJson(dynamic value) {
    final normalized = value?.toString().toLowerCase().trim() ?? '';
    return normalized == 'delivery'
        ? TransactionMethod.delivery
        : TransactionMethod.meetup;
  }

  static String _methodToJson(TransactionMethod method) =>
      method == TransactionMethod.delivery ? 'Delivery' : 'Meetup';

  static TransactionStatus _statusFromJson(dynamic value) {
    final normalized =
        value?.toString().toLowerCase().replaceAll(RegExp(r'[\s_-]+'), '') ??
        '';
    return switch (normalized) {
      'waiting' => TransactionStatus.waiting,
      'inprogress' => TransactionStatus.inProgress,
      'completed' => TransactionStatus.completed,
      'cancelled' || 'canceled' => TransactionStatus.cancelled,
      'disputed' => TransactionStatus.disputed,
      _ => TransactionStatus.waiting,
    };
  }

  @JsonKey(includeToJson: false, fromJson: _nullableStringFromJson)
  final String? id;

  static String? _nullableStringFromJson(dynamic value) => value?.toString();

  @JsonKey(fromJson: _stringFromJson)
  final String swapRequest;

  @JsonKey(
    defaultValue: TransactionMethod.meetup,
    fromJson: _methodFromJson,
    toJson: _methodToJson,
  )
  final TransactionMethod method;

  @JsonKey(defaultValue: TransactionStatus.waiting, fromJson: _statusFromJson)
  final TransactionStatus status;

  // Requester's delivery information
  final String? requesterCourier;
  final String? requesterResi;
  final DateTime? requesterDeliveryEstimate;

  @JsonKey(defaultValue: false)
  final bool requesterResiValid;

  @JsonKey(defaultValue: false)
  final bool requesterReceived;

  final DateTime? requesterReceivedAt;

  // Owner's delivery information
  final String? ownerCourier;
  final String? ownerResi;
  final DateTime? ownerDeliveryEstimate;

  @JsonKey(defaultValue: false)
  final bool ownerResiValid;

  @JsonKey(defaultValue: false)
  final bool ownerReceived;

  final DateTime? ownerReceivedAt;

  // Meetup information
  final DateTime? meetupDate;
  final String? meetupLocation;

  // Timestamps
  @JsonKey(includeToJson: false)
  final DateTime? createdAt;

  final DateTime? completedAt;
  final DateTime? reportedAt;

  // Start parameters
  @JsonKey(defaultValue: false)
  final bool requesterStarted;

  @JsonKey(defaultValue: false)
  final bool ownerStarted;

  bool get isOverdue {
    if (status != TransactionStatus.inProgress) return false;

    final now = DateTime.now();
    const buffer = Duration(days: 2);

    final requesterWaiting =
        !requesterReceived &&
        ownerDeliveryEstimate != null &&
        now.isAfter(ownerDeliveryEstimate!.add(buffer));

    final ownerWaiting =
        !ownerReceived &&
        requesterDeliveryEstimate != null &&
        now.isAfter(requesterDeliveryEstimate!.add(buffer));

    return requesterWaiting || ownerWaiting;
  }

  Map<String, dynamic> toJson() => _$TransactionToJson(this);
}
