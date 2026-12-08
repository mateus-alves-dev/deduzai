import 'package:freezed_annotation/freezed_annotation.dart';

part 'outbox_item.freezed.dart';
part 'outbox_item.g.dart';

/// Entity types queued in `sync_outbox`.
enum OutboxEntityType {
  @JsonValue('expense')
  expense('expense'),
  @JsonValue('receipt')
  receipt('receipt'),
  @JsonValue('dependent')
  dependent('dependent'),
  @JsonValue('monthly_checkin')
  monthlyCheckin('monthly_checkin'),
  @JsonValue('tax_profile')
  taxProfile('tax_profile');

  const OutboxEntityType(this.value);

  final String value;

  static OutboxEntityType? tryParse(String? raw) {
    if (raw == null) return null;
    for (final entityType in values) {
      if (entityType.value == raw) return entityType;
    }
    return null;
  }
}

/// Mutation operation kind stored in `sync_outbox`.
enum OutboxOperation {
  @JsonValue('upsert')
  upsert('upsert'),
  @JsonValue('delete')
  delete('delete');

  const OutboxOperation(this.value);

  final String value;

  static OutboxOperation? tryParse(String? raw) {
    if (raw == null) return null;
    for (final op in values) {
      if (op.value == raw) return op;
    }
    return null;
  }
}

/// Lifecycle state of an outbox queue entry.
enum OutboxStatus {
  @JsonValue('pending')
  pending('pending'),
  @JsonValue('in_flight')
  inFlight('in_flight'),
  @JsonValue('failed_permanent')
  failedPermanent('failed_permanent');

  const OutboxStatus(this.value);

  final String value;

  static OutboxStatus? tryParse(String? raw) {
    if (raw == null) return null;
    for (final status in values) {
      if (status.value == raw) return status;
    }
    return null;
  }

  static OutboxStatus fromValue(String? raw) =>
      tryParse(raw) ?? OutboxStatus.pending;
}

/// Domain model representing a single queued cloud sync mutation.
@freezed
abstract class OutboxItem with _$OutboxItem {
  const factory OutboxItem({
    required String id,
    required OutboxEntityType entityType,
    required String entityId,
    required OutboxOperation operation,
    required String payloadJson,
    required DateTime createdAt,
    required DateTime updatedAt,
    @Default(0) int attemptCount,
    DateTime? nextRetryAt,
    String? lastError,
    @Default(OutboxStatus.pending) OutboxStatus status,
  }) = _OutboxItem;

  const OutboxItem._();

  factory OutboxItem.fromJson(Map<String, dynamic> json) =>
      _$OutboxItemFromJson(json);

  bool isDueAt(DateTime now) =>
      status == OutboxStatus.pending &&
      (nextRetryAt == null || !nextRetryAt!.isAfter(now));

  bool get isFailedPermanent => status == OutboxStatus.failedPermanent;
}
