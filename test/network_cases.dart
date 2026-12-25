part of 'widget_test.dart';

class _NetworkLinks implements Connectivity {
  ConnectivityResult link = ConnectivityResult.none;
  final events = StreamController<List<ConnectivityResult>>.broadcast();

  @override
  Future<List<ConnectivityResult>> checkConnectivity() async => [link];

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged => events.stream;
}

NetworkStatusService _monitor(_NetworkLinks links) {
  final dio = Dio();
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (request, handler) => handler.resolve(
        Response(
          requestOptions: request,
          statusCode: 200,
          data: {'status': 'ok'},
        ),
      ),
    ),
  );
  return Get.put(NetworkStatusService(dio, connectivity: links));
}

Future<void> _bannerCollapses(WidgetTester tester) async {
  final links = _NetworkLinks();
  final network = _monitor(links);
  addTearDown(tester.view.reset);
  tester.view.devicePixelRatio = 1;
  try {
    for (final size in _screenSizes) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery.withClampedTextScaling(
            minScaleFactor: 1.3,
            child: child!,
          ),
          home: BaseNetworkBanner(network, key: ValueKey(size)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(StringValue.networkOffline), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text(StringValue.networkOffline), findsNothing);
      expect(find.byIcon(Icons.wifi_off_rounded), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  } finally {
    network.onDelete();
    await links.events.close();
    Get.reset();
  }
}

void _networkCases() {
  testWidgets('Network notice shrinks to an icon', _bannerCollapses);
  testWidgets(
    'Network banner survives startup and announces one recovery',
    _bannerRecovery,
  );
  testWidgets('Network recovery keeps the cashier cart', _cashierCartRecovery);
  testWidgets(
    'Network recovery waits for the interrupted request',
    _busyRecovery,
  );
  testWidgets(
    'Network recovery resumes a blocked startup session',
    _recoverSession,
  );
  testWidgets(
    'Network recovery refreshes home then cached manager tabs once',
    _managerRecovery,
  );
}

Future<void> _bannerRecovery(WidgetTester tester) async {
  final links = _NetworkLinks();
  final network = _monitor(links);
  try {
    await tester.pumpWidget(MaterialApp(home: BaseNetworkBanner(network)));
    await tester.pump();
    expect(find.text(StringValue.networkOffline), findsOneWidget);
    links.link = ConnectivityResult.wifi;
    links.events.add([links.link]);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text(StringValue.networkRestored), findsOneWidget);
    unawaited(network.check());
    await tester.pumpAndSettle();
    expect(network.recovery.value, 1);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.text(StringValue.networkRestored), findsNothing);
  } finally {
    network.onDelete();
    await links.events.close();
    Get.reset();
  }
}

Future<void> _cashierCartRecovery(WidgetTester tester) async {
  await _prepareSalesStorage(tester);
  final links = _NetworkLinks();
  final network = _monitor(links);
  try {
    final api = await _openDashboard(
      tester,
      'CASHIER',
      responses: List.filled(6, (200, _openSalesShift)),
    );
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    api.availableStock = 10;
    final bar = find.byType(BaseBottomNavigation);
    await tester.tap(
      find.descendant(of: bar, matching: find.text(SalesStrings.title)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(SalesStrings.plus).first);
    await tester.pumpAndSettle();
    final reads = api.activeProductRequests;
    links.link = ConnectivityResult.wifi;
    unawaited(network.check());
    await tester.pumpAndSettle();
    expect(api.activeProductRequests, greaterThan(reads));
    expect(find.text(SalesStrings.checkout), findsOneWidget);
    expect(api.productWrites, isEmpty);
  } finally {
    network.onDelete();
    await links.events.close();
  }
}

Future<void> _busyRecovery(WidgetTester tester) async {
  final links = _NetworkLinks();
  final network = _monitor(links);
  var busy = true;
  var requests = 0;
  try {
    await tester.pumpWidget(
      MaterialApp(
        home: BaseNetworkRefresh(
          busy: () => busy,
          refresh: () async {
            requests++;
          },
          child: const SizedBox.shrink(),
        ),
      ),
    );
    links.link = ConnectivityResult.wifi;
    unawaited(network.check());
    await tester.pumpAndSettle();
    expect(requests, 0);
    busy = false;
    await tester.pump(const Duration(milliseconds: 150));
    expect(requests, 1);
  } finally {
    network.onDelete();
    await links.events.close();
    Get.reset();
  }
}

Future<void> _recoverSession(WidgetTester tester) async {
  final links = _NetworkLinks();
  final network = _monitor(links);
  final auth = _TestAuthService()..saved = _expiredSession();
  _registerAuth(auth);
  final dio = BaseApi().dio;
  var offline = true;
  final outage = InterceptorsWrapper(
    onRequest: (options, handler) {
      if (!offline) return handler.next(options);
      handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        ),
      );
    },
  );
  dio.interceptors.add(outage);
  final paths = _mockRotation([200]);
  try {
    await _finishSplash(tester, leavesSplash: false);
    // By now the notice has shrunk to its icon.
    expect(find.byIcon(Icons.wifi_off_rounded), findsWidgets);
    expect(find.byType(BaseDialog), findsOneWidget);
    expect(find.text(StringValue.connectionLostTitle), findsOneWidget);
    offline = false;
    links.link = ConnectivityResult.wifi;
    unawaited(network.check());
    await tester.pumpAndSettle();
    expect(find.byType(BaseDialog), findsNothing);
    expect(find.byType(DashboardPage), findsOneWidget);
    expect(
      paths.where((path) => path == StringValue.apiRefreshPath),
      hasLength(1),
    );
  } finally {
    auth.cancelRefresh();
    dio.interceptors.remove(outage);
    network.onDelete();
    await links.events.close();
  }
}

Future<void> _managerRecovery(WidgetTester tester) async {
  final links = _NetworkLinks();
  final network = _monitor(links);
  try {
    final api = await _openDashboard(
      tester,
      'MANAGER',
      responses: const [(200, 'null'), (200, 'null')],
    );
    Future<void> visit(String tab) async {
      await _tapManagerTab(tester, tab);
      await tester.pumpAndSettle();
    }

    await visit(ManagerHomeStrings.navInventory);
    await visit(ManagerHomeStrings.navReports);
    await visit(ManagerHomeStrings.navHome);
    final batches = api.batchCalls;
    final profiles = api.profileCalls;
    links.link = ConnectivityResult.mobile;
    unawaited(network.check());
    await tester.pumpAndSettle();
    expect(api.profileCalls, profiles + 1);
    expect(api.batchCalls, batches);
    final reports = api.reports.length;
    await visit(ManagerHomeStrings.navInventory);
    expect(api.batchCalls, batches + 1);
    expect(api.reports.length, reports);
    await visit(ManagerHomeStrings.navReports);
    expect(api.reports.length, greaterThan(reports));
    await visit(ManagerHomeStrings.navInventory);
    expect(api.batchCalls, batches + 1);
  } finally {
    network.onDelete();
    await links.events.close();
  }
}
