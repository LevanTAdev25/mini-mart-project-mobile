import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mini_mart_flutter/base/widget/base_skeleton.dart';
import 'package:mini_mart_flutter/const/manager_home_strings.dart';
import 'package:mini_mart_flutter/features/dashboard/model/manager_home_summary.dart';
import 'package:mini_mart_flutter/features/dashboard/view/manager_revenue_chart.dart';

void main() {
  testWidgets('Shows empty message when period has no sales revenue', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ManagerRevenueChart(
            range: ManagerChartRange.sevenDays,
            bars: const [
              RevenueBarPoint(
                label: '22/12',
                detailLabel: '22/12 · Hôm nay',
                revenue: 0,
              ),
            ],
            selectedIndex: 0,
            loading: false,
            onRangeChanged: (_) {},
            onSelectBar: (_) {},
          ),
        ),
      ),
    );
    expect(find.text(ManagerHomeStrings.chartEmpty), findsOneWidget);
    expect(find.text(ManagerHomeStrings.chartSevenDays), findsOneWidget);
    expect(find.text(ManagerHomeStrings.chartSixMonths), findsOneWidget);
  });

  testWidgets('Renders bars, formats millions, and switches selection/range', (
    tester,
  ) async {
    var selected = 1;
    var range = ManagerChartRange.sevenDays;
    final bars = const [
      RevenueBarPoint(label: '21/12', detailLabel: '21/12', revenue: 950000000),
      RevenueBarPoint(
        label: '22/12',
        detailLabel: '22/12 · Hôm nay',
        revenue: 1245000000,
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => ManagerRevenueChart(
              range: range,
              bars: bars,
              selectedIndex: selected,
              loading: false,
              onRangeChanged: (next) => setState(() => range = next),
              onSelectBar: (idx) => setState(() => selected = idx),
            ),
          ),
        ),
      ),
    );

    expect(find.text(ManagerHomeStrings.chartEmpty), findsNothing);
    expect(find.text('9,5'), findsOneWidget);
    expect(find.text('12,45'), findsOneWidget);
    expect(find.text('12.450.000 ₫'), findsOneWidget);

    await tester.tap(find.text('21/12'));
    await tester.pumpAndSettle();
    expect(find.text('9.500.000 ₫'), findsOneWidget);

    await tester.tap(find.text(ManagerHomeStrings.chartSixMonths));
    await tester.pumpAndSettle();
    expect(range, ManagerChartRange.sixMonths);
  });

  testWidgets('Switches to thousand unit when all bars are under 1 million', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ManagerRevenueChart(
            range: ManagerChartRange.sevenDays,
            bars: const [
              RevenueBarPoint(
                label: '21/12',
                detailLabel: '21/12',
                revenue: 4500000,
              ),
              RevenueBarPoint(
                label: '22/12',
                detailLabel: '22/12 · Hôm nay',
                revenue: 82000000,
              ),
            ],
            selectedIndex: 1,
            loading: false,
            onRangeChanged: (_) {},
            onSelectBar: (_) {},
          ),
        ),
      ),
    );

    expect(find.text(ManagerHomeStrings.chartUnitThousand), findsOneWidget);
    expect(find.text('45'), findsOneWidget);
    expect(find.text('820'), findsOneWidget);
    expect(find.text('820.000 ₫'), findsOneWidget);
  });

  testWidgets('Shows compact k suffix for small bar in million-scale chart', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ManagerRevenueChart(
            range: ManagerChartRange.sevenDays,
            bars: const [
              RevenueBarPoint(
                label: '21/12',
                detailLabel: '21/12',
                revenue: 4500000,
              ),
              RevenueBarPoint(
                label: '22/12',
                detailLabel: '22/12 · Hôm nay',
                revenue: 1245000000,
              ),
            ],
            selectedIndex: 1,
            loading: false,
            onRangeChanged: (_) {},
            onSelectBar: (_) {},
          ),
        ),
      ),
    );

    expect(find.text(ManagerHomeStrings.chartUnitMillion), findsOneWidget);
    expect(find.text('45k'), findsOneWidget);
    expect(find.text('12,45'), findsOneWidget);
  });

  testWidgets('Shows BaseSkeleton while refreshing chart', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ManagerRevenueChart(
            range: ManagerChartRange.sevenDays,
            bars: const [],
            selectedIndex: 0,
            loading: false,
            refreshing: true,
            onRangeChanged: (_) {},
            onSelectBar: (_) {},
          ),
        ),
      ),
    );
    expect(find.byType(BaseSkeleton), findsOneWidget);
  });
}
