import 'package:mini_mart_flutter/features/shift/model/shift.dart';

enum ManagerChartRange { sevenDays, sixMonths }

final class RevenueBarPoint {
  const RevenueBarPoint({
    required this.label,
    required this.detailLabel,
    required this.revenue,
  });

  final String label;
  final String detailLabel;
  final int revenue;
}

final class ManagerTodayMetrics {
  const ManagerTodayMetrics({
    this.revenue = 0,
    this.orders = 0,
    this.grossProfit = 0,
  });

  final int revenue;
  final int orders;
  final int? grossProfit;
}

final class ExpiringAlert {
  const ExpiringAlert({required this.count, this.nearestDays});

  final int count;
  final int? nearestDays;
}

final class LowStockAlert {
  const LowStockAlert({
    required this.count,
    required this.productName,
    required this.qty,
    required this.unit,
  });

  final int count;
  final String productName;
  final int qty;
  final String unit;
}

final class ManagerHomeSummary {
  const ManagerHomeSummary({
    this.displayName = '',
    this.metrics = const ManagerTodayMetrics(),
    this.pendingShift,
    this.pendingShiftCount = 0,
    this.expiring,
    this.lowStock,
  });

  final String displayName;
  final ManagerTodayMetrics metrics;
  final PendingShift? pendingShift;
  final int pendingShiftCount;
  final ExpiringAlert? expiring;
  final LowStockAlert? lowStock;

  int get urgentCount =>
      (pendingShift != null ? 1 : 0) +
      (expiring != null && expiring!.count > 0 ? 1 : 0) +
      (lowStock != null && lowStock!.count > 0 ? 1 : 0);

  String get initials {
    final parts = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '';
    if (parts.length == 1) {
      final word = parts.first;
      return word.length >= 2
          ? word.substring(0, 2).toUpperCase()
          : word.toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}
