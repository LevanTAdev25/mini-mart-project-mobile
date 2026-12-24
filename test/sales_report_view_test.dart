import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;
import 'package:mini_mart_flutter/const/sales_report_strings.dart';
import 'package:mini_mart_flutter/core/theme/app_theme.dart';
import 'package:mini_mart_flutter/features/sales_report/controller/sales_report_controller.dart';
import 'package:mini_mart_flutter/features/sales_report/model/report_period.dart';
import 'package:mini_mart_flutter/features/sales_report/repository/sales_report_repository.dart';
import 'package:mini_mart_flutter/features/sales_report/view/sales_report_page.dart';

const _sizes = [Size(320, 568), Size(360, 740), Size(393, 851), Size(430, 932)];

Object _answer(RequestOptions options) {
  if (options.path.endsWith('inventory-valuation')) {
    final all = options.queryParameters['includeInactive'] == true;
    return {'grandTotalValue': all ? '48940000' : '48620000'};
  }
  if (options.path.endsWith('top-products')) {
    return {
      'rows': [
        for (final (name, gross, net) in const [
          ('Sữa Vinamilk 180ml', 1080000, 1044000),
          ('Coca-Cola lon', 960000, 920000),
          ('Mì Hảo Hảo', 648000, 640000),
        ])
          {
            'name': name,
            'totalBaseQty': 1,
            'grossRevenue': gross,
            'netRevenue': net,
          },
      ],
    };
  }
  return _sales();
}

Object _sales() {
  final today = vietnamToday();
  const revenue = [8200000, 10400000, 7600000, 11300000, 14800000, 9500000];
  return {
    'groupBy': 'day',
    'rows': [
      for (final (i, value) in revenue.indexed)
        {
          'bucket': DateTime(
            today.year,
            today.month,
            today.day - i,
          ).toIso8601String().substring(0, 10),
          'orderCount': 32,
          'revenue': value,
          'cogs': value * 3 ~/ 4,
          'grossProfit': value - value * 3 ~/ 4,
          'ordersWithoutCost': 0,
          'refundedCount': 1,
          'refundedTotal': 46000,
          'inventoryLoss': 55000,
        },
    ],
  };
}

SalesReportController _controller() {
  final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'))
    ..interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) => handler.resolve(
          Response(
            requestOptions: options,
            statusCode: 200,
            data: options.path.endsWith('sales')
                ? _answer(options)
                : Map<String, dynamic>.from(_answer(options) as Map),
          ),
        ),
      ),
    );
  return SalesReportController(SalesReportRepository(dio))..onStart();
}

void main() {
  for (final size in _sizes) {
    for (final scale in const [1.0, 1.3]) {
      testWidgets('Report tabs fit ${size.width}x${size.height}@$scale', (
        tester,
      ) async {
        tester.view
          ..physicalSize = size
          ..devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final controller = _controller();
        addTearDown(() => controller.onDelete());
        await tester.pumpWidget(
          GetMaterialApp(
            theme: AppTheme.light,
            home: SalesReportPage(tabController: controller),
          ),
        );
        await tester.pumpAndSettle();
        for (final tab in const [
          ReportStrings.productTab,
          ReportStrings.inventoryTab,
        ]) {
          await tester.tap(find.text(tab));
          await tester.pumpAndSettle();
          await tester.drag(find.byType(ListView), const Offset(0, -600));
          await tester.pumpAndSettle();
        }
        expect(tester.takeException(), isNull);
      });
    }
  }
}
