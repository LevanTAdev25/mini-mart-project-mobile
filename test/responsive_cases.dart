part of 'widget_test.dart';

/// Texts that may be shortened on purpose: field hints and picker values.
const _mayBeCut = {
  ProductStrings.searchHint,
  ProductStrings.managerSearchHint,
  SalesStrings.search,
  'Nước suối 500 ml · NUOC500',
};

/// Real font metrics, so results match a phone instead of the test font.
Future<void> _loadDeviceFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  final folder = '$root/bin/cache/artifacts/material_fonts';
  await _loadFont('Roboto', [
    for (final weight in ['regular', 'medium', 'bold', 'black'])
      '$folder/roboto-$weight.ttf',
  ]);
  await _loadFont('Be Vietnam Pro', [
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold'])
      'assets/fonts/be_vietnam_pro/BeVietnamPro-$weight.ttf',
  ]);
}

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    final bytes = File(path).readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

const _screenSizes = [
  Size(320, 568),
  Size(360, 740),
  Size(393, 851),
  Size(430, 932),
];
const _textScales = [1.0, 1.3];

const _screens = <String, List<String>>{
  'MANAGER': [
    AppPages.dashboard,
    AppPages.catalog,
    AppPages.inventory,
    AppPages.inventoryImport,
    AppPages.invoices,
    AppPages.invoiceDetail,
    AppPages.salesReport,
    AppPages.shifts,
    AppPages.shiftHistory,
    AppPages.shiftApproval,
  ],
  'ADMIN': [
    AppPages.dashboard,
    AppPages.employeeAccount,
    AppPages.catalog,
    AppPages.inventory,
    AppPages.invoices,
    AppPages.shiftHistory,
  ],
  'CASHIER': [
    AppPages.dashboard,
    AppPages.sales,
    AppPages.catalog,
    AppPages.invoices,
    AppPages.shiftHistory,
  ],
};

void _responsiveTests() {
  group('Responsive', () {
    setUpAll(_loadDeviceFonts);
    testWidgets('clamps large system fonts', _testTextClamp);
    testWidgets('grid drops columns on narrow widths', _testAdaptiveGrid);
    testWidgets('long amounts shrink instead of being cut', _testFitText);
    for (final MapEntry(key: role, value: routes) in _screens.entries) {
      for (final route in routes) {
        testWidgets('$role $route', (tester) async {
          await _checkResponsive(tester, role, route);
        });
      }
    }
  });
}

Future<void> _checkResponsive(
  WidgetTester tester,
  String role,
  String route,
) async {
  if (route == AppPages.sales) await _prepareSalesStorage(tester);
  await _openDashboard(
    tester,
    role,
    responses: List.filled(6, (
      200,
      route == AppPages.sales ? _openSalesShift : 'null',
    )),
  );
  final problems = <String>{};
  var label = '';
  final original = FlutterError.onError;
  FlutterError.onError = (details) {
    final text = details.toString();
    final where = RegExp(r'[\w_]+\.dart:\d+').firstMatch(text)?.group(0);
    problems.add('$label ${details.exceptionAsString()} @ $where');
  };
  try {
    await _visitSizes(tester, route, (value) => label = value, () {
      problems.addAll(_cutTexts(tester).map((text) => '$label cut "$text"'));
      problems.addAll(_otherFonts(tester).map((text) => '$label font "$text"'));
    });
  } finally {
    FlutterError.onError = original;
  }
  expect(problems, isEmpty, reason: problems.join('\n'));
}

Future<void> _visitSizes(
  WidgetTester tester,
  String route,
  ValueChanged<String> onSize,
  VoidCallback check,
) async {
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  if (route != AppPages.dashboard) {
    Get.toNamed<void>(
      route,
      arguments: route == AppPages.invoiceDetail ? '42' : null,
    );
  }
  for (final size in _screenSizes) {
    for (final scale in _textScales) {
      onSize('${size.width.toInt()}x${size.height.toInt()}@$scale');
      tester.view.physicalSize = size;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      await tester.pumpAndSettle();
      await _scrollThrough(tester);
      check();
    }
  }
}

/// Lazy lists only lay out what is visible, so scroll down and back.
Future<void> _scrollThrough(WidgetTester tester) async {
  final lists = find.byWidgetPredicate(
    (widget) =>
        widget is Scrollable && widget.axisDirection == AxisDirection.down,
  );
  if (lists.evaluate().isEmpty) return;
  final position = tester.state<ScrollableState>(lists.first).position;
  for (var step = 0; step < 8; step++) {
    if (position.pixels >= position.maxScrollExtent) break;
    position.jumpTo(
      (position.pixels + 300).clamp(0, position.maxScrollExtent).toDouble(),
    );
    await tester.pumpAndSettle();
  }
  position.jumpTo(0);
  await tester.pumpAndSettle();
}

Iterable<String> _cutTexts(WidgetTester tester) => tester.allRenderObjects
    .whereType<RenderParagraph>()
    .where((paragraph) => paragraph.didExceedMaxLines)
    .map((paragraph) => paragraph.text.toPlainText())
    .where((text) => !_mayBeCut.contains(text));

/// Visible texts not drawn with the app font. Icon glyphs are skipped.
Iterable<String> _otherFonts(WidgetTester tester) => tester.allRenderObjects
    .whereType<RenderParagraph>()
    .where((paragraph) {
      final family = paragraph.text.style?.fontFamily;
      return family != BaseFont.family && !'$family'.contains('Icons');
    })
    .map((p) => '${p.text.toPlainText()} (${p.text.style?.fontFamily})');

Future<void> _testTextClamp(WidgetTester tester) async {
  tester.platformDispatcher.textScaleFactorTestValue = 2;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  late TextScaler scaler;
  await tester.pumpWidget(
    MaterialApp(
      home: BaseResponsive.clampTextScale(
        Builder(
          builder: (context) {
            scaler = MediaQuery.textScalerOf(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    ),
  );
  expect(scaler.scale(10), 13);
}

Future<void> _testAdaptiveGrid(WidgetTester tester) async {
  Widget grid(double width) => MaterialApp(
    home: Center(
      child: SizedBox(
        width: width,
        child: BaseAdaptiveGrid(
          maxColumns: 4,
          minTileWidth: 56,
          children: List.generate(8, (i) => Text('$i')),
        ),
      ),
    ),
  );
  double top(String text) => tester.getTopLeft(find.text(text)).dy;

  await tester.pumpWidget(grid(240));
  expect(top('3'), top('0'));
  await tester.pumpWidget(grid(200));
  expect(top('2'), top('0'));
  expect(top('3'), greaterThan(top('0')));
}

Future<void> _testFitText(WidgetTester tester) async {
  const amount = '999.999.999.999 đ';
  await tester.pumpWidget(
    const MaterialApp(
      home: Center(
        child: SizedBox(
          width: 100,
          child: BaseFitText(amount, style: TextStyle(fontSize: 30)),
        ),
      ),
    ),
  );
  expect(_cutTexts(tester), isEmpty);
  expect(tester.getSize(find.byType(FittedBox)).width, 100);
  expect(tester.takeException(), isNull);
}
