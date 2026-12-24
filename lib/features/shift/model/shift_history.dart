import 'package:mini_mart_flutter/features/shift/model/shift_cash.dart';

enum ShiftHistoryStatus {
  open('OPEN'),
  closed('CLOSED'),
  pendingApproval('PENDING_APPROVAL');

  const ShiftHistoryStatus(this.apiValue);

  final String apiValue;

  factory ShiftHistoryStatus.fromJson(String value) {
    for (final status in values) {
      if (status.apiValue == value) return status;
    }
    throw const FormatException();
  }
}

final class ShiftHistoryEntry {
  const ShiftHistoryEntry({
    required this.id,
    required this.status,
    required this.openedAt,
    required this.openingCash,
    this.closedAt,
    this.expected,
    this.actual,
    this.variance,
    this.note,
    this.cashier,
    this.closedBy,
    this.approvedBy,
    this.approvedAt,
    this.approvalNote,
  });

  factory ShiftHistoryEntry.fromJson(Object? data) {
    if (data case {
      'shiftId': final int id,
      'status': final String status,
      'openedAt': final String openedAt,
      'openingCash': final Object openingCash,
      'closedAt': final String? closedAt,
      'expected': final expected,
      'actual': final actual,
      'variance': final variance,
      'note': final String? note,
    }) {
      return ShiftHistoryEntry(
        id: id,
        status: ShiftHistoryStatus.fromJson(status),
        openedAt: DateTime.parse(openedAt),
        openingCash: ShiftCash.fromJson(openingCash),
        closedAt: closedAt == null ? null : DateTime.parse(closedAt),
        expected: _optionalCash(expected),
        actual: _optionalCash(actual),
        variance: _optionalCash(variance),
        note: note,
        cashier: (data['cashierUsername'] ?? data['cashierId'])?.toString(),
        closedBy: data['closedBy']?.toString(),
        approvedBy: data['approvedBy']?.toString(),
        approvedAt: DateTime.tryParse(data['approvedAt']?.toString() ?? ''),
        approvalNote: data['approvalNote'] as String?,
      );
    }
    throw const FormatException();
  }

  final int id;
  final ShiftHistoryStatus status;
  final DateTime openedAt;
  final int openingCash;
  final DateTime? closedAt;
  final int? expected;
  final int? actual;
  final int? variance;
  final String? note;
  final String? cashier, closedBy, approvedBy, approvalNote;
  final DateTime? approvedAt;

  static int? _optionalCash(Object? value) =>
      value == null ? null : ShiftCash.fromJson(value);
}

final class ShiftHistoryResult {
  const ShiftHistoryResult(this.rows, this.hasMore);

  factory ShiftHistoryResult.fromJson(Object? data, {required int page}) {
    if (data case {
      'rows': final List<Object?> rows,
      'page': final int responsePage,
      'pageSize': final int pageSize,
      'hasMore': final bool hasMore,
    } when responsePage == page && pageSize > 0) {
      return ShiftHistoryResult(
        rows.map(ShiftHistoryEntry.fromJson).toList(growable: false),
        hasMore,
      );
    }
    throw const FormatException();
  }

  final List<ShiftHistoryEntry> rows;
  final bool hasMore;
}
