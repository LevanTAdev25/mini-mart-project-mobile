import 'package:mini_mart_flutter/features/shift/model/shift_cash.dart';

final class OpenShift {
  const OpenShift({
    required this.id,
    required this.openingCash,
    this.openedAt,
    this.expectedCash,
  });

  factory OpenShift.fromJson(Object? data) {
    if (data case {
      'shiftId': final int id,
      'openingCash': final Object cash,
      'openedAt': final String openedAt,
    }) {
      final expectedCash = data['expectedCash'];
      return OpenShift(
        id: id,
        openingCash: ShiftCash.fromJson(cash),
        openedAt: DateTime.parse(openedAt),
        expectedCash: expectedCash == null
            ? null
            : ShiftCash.fromJson(expectedCash),
      );
    }
    throw const FormatException();
  }

  final int id;
  final int openingCash;
  final DateTime? openedAt;
  final int? expectedCash;
}

final class ShiftReconciliation {
  const ShiftReconciliation(this.expected, this.actual, this.variance);

  factory ShiftReconciliation.fromJson(Object? data) {
    if (data case {
      'expected': final Object expected,
      'actual': final Object actual,
      'variance': final Object variance,
    }) {
      return ShiftReconciliation(
        ShiftCash.fromJson(expected),
        ShiftCash.fromJson(actual),
        ShiftCash.fromJson(variance),
      );
    }
    throw const FormatException();
  }

  final int expected;
  final int actual;
  final int variance;

  bool get isBalanced => variance == 0;
}

final class PendingShift {
  const PendingShift({
    required this.id,
    required this.cashierId,
    required this.cashierUsername,
    required this.closedAt,
    required this.note,
    required this.cash,
  });

  factory PendingShift.fromJson(Object? data) {
    if (data case {
      'shiftId': final int id,
      'cashierId': final int? cashierId,
      'cashierUsername': final String? username,
      'closedAt': final String closedAt,
      'note': final String note,
    }) {
      return PendingShift(
        id: id,
        cashierId: cashierId,
        cashierUsername: username,
        closedAt: DateTime.parse(closedAt),
        note: note,
        cash: ShiftReconciliation.fromJson(data),
      );
    }
    throw const FormatException();
  }

  final int id;
  final int? cashierId;
  final String? cashierUsername;
  final DateTime closedAt;
  final String note;
  final ShiftReconciliation cash;
}
