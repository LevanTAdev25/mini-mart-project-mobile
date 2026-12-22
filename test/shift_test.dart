import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;
import 'package:mini_mart_flutter/base/api/base_api.dart';
import 'package:mini_mart_flutter/const/manager_home_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/core/routes/app_routes.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/core/service/session_guard.dart';
import 'package:mini_mart_flutter/core/theme/app_theme.dart';
import 'package:mini_mart_flutter/features/login/model/login_response.dart';
import 'package:mini_mart_flutter/features/shift/controller/shift_controller.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_cash.dart';
import 'package:mini_mart_flutter/features/shift/view/shift_page.dart';

const _token = 'eyJhbGciOiJIUzI1NiJ9.eyJleHAiOjQxMDI0NDQ4MDB9.test';
const _current = {
  'shiftId': 1,
  'openingCash': 100000,
  'openedAt': '2026-12-08T02:00:00.000Z',
};
const _closeBalanced = {'expected': 155000, 'actual': 155000, 'variance': 0};
const _closeShort = {'expected': 120000, 'actual': 115000, 'variance': -5000};
const _pending = {
  'shiftId': 7,
  'cashierId': 3,
  'cashierUsername': 'cashier01',
  'expected': '120000.00',
  'actual': '115000.00',
  'variance': '-5000.00',
  'note': 'Thiếu tiền lẻ',
  'closedAt': '2026-12-08T10:00:00.000Z',
};
const _note = 'Thiếu 5.000 đồng khi kiểm đếm.';

void main() {
  test('Cash preserves decimal values and API bounds', _testCash);
  testWidgets('Cashier opens and closes a balanced shift', _testBalanced);
  testWidgets(
    'Quick amounts keep equal sizes on a narrow screen',
    _testQuickAmounts,
  );
  testWidgets('Open conflict restores the active shift', _testOpenConflict);
  testWidgets(
    'A cash variance keeps the input and sends a note',
    _testVariance,
  );
  testWidgets('Manager reviews and approves a pending shift', _testApproval);
  testWidgets(
    'Approval conflict refreshes the pending queue',
    _testApprovalConflict,
  );
  testWidgets('Admin can open the shifts route', _testAccess);
  testWidgets('Cashier cannot open the approval route', _testApprovalAccess);
  testWidgets('Cashier reviews and filters their shift history', _testHistory);
  testWidgets(
    'Manager requests only their own shift history',
    _testManagerHistory,
  );
}

void _testCash() {
  expect(ShiftCash.parseInput('100.000,25'), 10000025);
  expect(ShiftCash.parseInput('100000.25'), 10000025);
  expect(ShiftCash.parseInput('9.999.999.999.999,99'), 999999999999999);
  expect(ShiftCash.parseInput('10.000.000.000.000'), isNull);
  expect(ShiftCash.parseInput('-1'), isNull);
  expect(ShiftCash.parseInput('1.000,999'), isNull);
  expect(ShiftCash.format(ShiftCash.fromJson('-5000.25')), '−5.000,25');
}

Future<void> _testBalanced(WidgetTester tester) async {
  final api = await _dashboard(tester, 'CASHIER', {
    StringValue.apiCurrentShiftPath: [
      (200, null),
      (200, null),
      (200, _current),
      (200, {..._current, 'expectedCash': 155000}),
      (200, null),
    ],
    StringValue.apiOpenShiftPath: [
      (201, {'shiftId': 1}),
    ],
    StringValue.apiCloseShiftPath: [(200, _closeBalanced)],
  });
  await _tap(tester, find.text(StringValue.dashboardOpenShift));
  expect(find.text(StringValue.shiftReadyTitle), findsOneWidget);
  expect(find.text(StringValue.shiftPendingTitle), findsNothing);
  await _tap(tester, find.widgetWithText(OutlinedButton, '200.000 ₫'));
  await _tap(tester, _button(StringValue.shiftOpeningTitle));
  expect(api.lastBody(StringValue.apiOpenShiftPath), {'openingCash': 200000});
  expect(find.text(StringValue.shiftActiveTitle), findsOneWidget);
  expect(find.textContaining('09:00 · 08/12/2026'), findsOneWidget);
  await _tap(tester, find.text(StringValue.shiftClosingTitle));
  expect(
    find.textContaining('${StringValue.shiftOpeningCash}: 100.000 ₫'),
    findsOneWidget,
  );
  expect(find.text(StringValue.shiftExpectedCash), findsOneWidget);
  expect(find.text('155.000 ₫'), findsOneWidget);
  final cashField = find.byType(EditableText).first;
  expect(tester.widget<EditableText>(cashField).controller.text, isEmpty);
  await tester.enterText(cashField, '155.000');
  await _tap(tester, _button(StringValue.shiftConfirmClose));
  expect(api.lastBody(StringValue.apiCloseShiftPath), {
    'shiftId': 1,
    'actualCash': 155000,
  });
  expect(find.text(StringValue.shiftBalanced), findsOneWidget);
  await _tap(tester, _button(StringValue.shiftBackToDashboard));
  expect(find.text(StringValue.dashboardShiftClosed), findsOneWidget);
}

Future<void> _testQuickAmounts(WidgetTester tester) async {
  await _dashboard(tester, 'CASHIER', {
    StringValue.apiCurrentShiftPath: [(200, null), (200, null)],
  });
  await _tap(tester, find.text(StringValue.dashboardOpenShift));
  tester.view.physicalSize = const Size(240, 720);
  tester.platformDispatcher.textScaleFactorTestValue = 1.4;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpAndSettle();

  final options = [
    for (final label in ['0 ₫', '100.000 ₫', '200.000 ₫'])
      tester.getRect(find.widgetWithText(OutlinedButton, label)),
  ];
  for (final option in options.skip(1)) {
    expect(option.width, closeTo(options.first.width, 0.001));
    expect(option.height, closeTo(options.first.height, 0.001));
    expect(option.top, closeTo(options.first.top, 0.001));
  }
  expect(
    options[1].left - options[0].right,
    closeTo(options[2].left - options[1].right, 0.001),
  );
  expect(tester.takeException(), isNull);
}

Future<void> _testOpenConflict(WidgetTester tester) async {
  await _dashboard(tester, 'CASHIER', {
    StringValue.apiCurrentShiftPath: [
      (200, null),
      (200, null),
      (200, _current),
    ],
    StringValue.apiOpenShiftPath: [
      (409, {'message': 'Ca đang mở'}),
    ],
  });
  await _tap(tester, find.text(StringValue.dashboardOpenShift));
  await _tap(tester, _button(StringValue.shiftOpeningTitle));
  expect(find.text(StringValue.shiftActiveTitle), findsOneWidget);
  expect(find.text('#01'), findsOneWidget);
}

Future<void> _checkClosingBack(WidgetTester tester) async {
  await _tap(tester, find.text(StringValue.shiftClosingTitle));
  final busy = Get.find<ShiftController>().isLoadingOverlay;
  busy.value = true;
  await tester.pump();
  final back = find.widgetWithIcon(IconButton, Icons.arrow_back_rounded);
  expect(tester.widget<IconButton>(back).onPressed, isNull);
  busy.value = false;
  await tester.pumpAndSettle();
  await _tap(tester, back);
  expect(find.text(StringValue.shiftActiveTitle), findsOneWidget);
}

Future<void> _testVariance(WidgetTester tester) async {
  final api = await _dashboard(tester, 'CASHIER', {
    StringValue.apiCurrentShiftPath: [
      (200, _current),
      (200, _current),
      (200, _current),
    ],
    StringValue.apiCloseShiftPath: [
      (400, {'message': StringValue.shiftNoteRequired}),
      (200, _closeShort),
    ],
  });
  await _tap(tester, find.text(StringValue.dashboardShifts).last);
  await _checkClosingBack(tester);
  await _startClosing(tester, '115.000');
  expect(find.text(StringValue.shiftExpectedCash), findsNothing);
  await _tap(tester, _button(StringValue.shiftConfirmClose));
  expect(find.text(StringValue.shiftNoteRequired), findsOneWidget);
  final fields = find.byType(EditableText);
  expect(tester.widget<EditableText>(fields.first).controller.text, '115.000');
  await tester.enterText(fields.last, '  $_note  ');
  await _tap(tester, _button(StringValue.shiftConfirmClose));
  expect(api.lastBody(StringValue.apiCloseShiftPath), {
    'shiftId': 1,
    'actualCash': 115000,
    'note': _note,
  });
  expect(find.text(StringValue.shiftAwaitingApproval), findsOneWidget);
  expect(find.text(_note), findsOneWidget);
}

Future<void> _testApproval(WidgetTester tester) => _approve(tester, 200);

Future<void> _testApprovalConflict(WidgetTester tester) =>
    _approve(tester, 409);

Future<void> _approve(WidgetTester tester, int status) async {
  final api = await _dashboard(tester, 'MANAGER', {
    StringValue.apiCurrentShiftPath: [(200, null)],
    StringValue.apiPendingShiftsPath: [
      (200, [_pending]),
      (200, [_pending]),
      (200, []),
      (200, []),
    ],
    StringValue.apiApproveShiftPath: [
      (
        status,
        status == 200
            ? {'shiftId': 7, 'status': 'CLOSED'}
            : {'message': 'Ca không còn ở trạng thái chờ duyệt'},
      ),
    ],
  });
  await _tap(tester, find.text(ManagerHomeStrings.reconcileAction));
  expect(find.text('1 ${StringValue.shiftPendingCount}'), findsOneWidget);
  expect(find.textContaining('17:00 · 08/12/2026'), findsOneWidget);
  expect(
    find.textContaining('${StringValue.shiftShortLabel} 5.000 ₫'),
    findsOneWidget,
  );
  await _tap(tester, find.text('Ca #07 · cashier01'));
  expect(find.text('${StringValue.shiftReview} #07'), findsOneWidget);
  expect(find.text(_pending['note']! as String), findsOneWidget);
  await _tap(tester, _button(StringValue.shiftApprove));
  expect(api.lastBody(StringValue.apiApproveShiftPath), {'shiftId': 7});
  expect(
    api.requests.where((r) => r.uri.path == StringValue.apiPendingShiftsPath),
    hasLength(2),
  );
  await _checkApprovalResult(tester, status);
}

Future<void> _checkApprovalResult(WidgetTester tester, int status) async {
  final expected = status == 200
      ? '${StringValue.shiftApproved} #07'
      : StringValue.shiftPendingChanged;
  expect(find.text(expected), findsOneWidget);
  await _tap(
    tester,
    _button(
      status == 200
          ? StringValue.shiftSeePending
          : StringValue.shiftReloadPending,
    ),
  );
  expect(find.text(StringValue.shiftPendingEmpty), findsOneWidget);
  await _tap(tester, _button(StringValue.shiftBackToDashboard));
  expect(find.byType(ShiftPage), findsNothing);
  expect(find.text(ManagerHomeStrings.opShiftManagement), findsOneWidget);
}

Future<void> _testApprovalAccess(WidgetTester tester) async {
  final api = await _dashboard(tester, 'CASHIER', {
    StringValue.apiCurrentShiftPath: [(200, null), (200, null)],
  });
  expect(find.text(StringValue.shiftPendingTitle), findsNothing);
  Get.toNamed<void>(AppPages.shiftApproval);
  await tester.pumpAndSettle();
  expect(find.byType(ShiftPage), findsNothing);
  expect(
    api.requests.where((r) => r.uri.path == StringValue.apiPendingShiftsPath),
    isEmpty,
  );
}

Future<void> _testAccess(WidgetTester tester) async {
  final api = await _dashboard(tester, 'ADMIN', {
    StringValue.apiCurrentShiftPath: [(200, null)],
  });
  Get.toNamed<void>(AppPages.shifts);
  await tester.pumpAndSettle();
  expect(find.byType(ShiftPage), findsOneWidget);
  expect(api.requests.single.uri.path, StringValue.apiCurrentShiftPath);
}

Future<void> _startClosing(WidgetTester tester, String cash) async {
  await _tap(tester, find.text(StringValue.shiftClosingTitle));
  await tester.enterText(find.byType(EditableText).first, cash);
}

Future<void> _testHistory(WidgetTester tester) async {
  final api = await _dashboard(tester, 'CASHIER', {
    StringValue.apiCurrentShiftPath: [(200, null), (200, null)],
    StringValue.apiShiftHistoryPath: [
      (200, _historyPage(1, [_openHistoryShift], hasMore: true)),
      (200, _historyPage(2, [_closedHistoryShift])),
      (200, _historyPage(1, [])),
    ],
  });
  await _tap(tester, find.text(StringValue.dashboardOpenShift));
  await _tap(tester, find.text(StringValue.shiftHistoryTitle));
  expect(api.historyQueries.single, {'page': '1'});
  expect(find.text('Ca #01'), findsOneWidget);
  await _tap(tester, find.text('Ca #01'));
  expect(find.text('Mở ca lúc 09:00 · 08/12/2026'), findsOneWidget);
  expect(find.textContaining(StringValue.shiftClosedAt), findsNothing);
  await _tap(tester, find.text('Ca #01'));
  await _tap(tester, _button(StringValue.shiftHistoryLoadMore));
  expect(api.historyQueries.last, {'page': '2'});
  expect(find.text('Ca #01'), findsOneWidget);
  await _tap(tester, find.text('Ca #07'));
  expect(find.text('Mở ca lúc 09:00 · 07/12/2026'), findsOneWidget);
  expect(find.text('Đóng ca lúc 17:00 · 08/12/2026'), findsOneWidget);
  expect(find.text('−5.000 ₫'), findsOneWidget);
  expect(find.text(_pending['note']! as String), findsOneWidget);
  await _tap(
    tester,
    find.widgetWithText(ChoiceChip, StringValue.shiftHistoryPending),
  );
  expect(api.historyQueries.last, {'page': '1', 'status': 'PENDING_APPROVAL'});
  expect(find.text(StringValue.shiftHistoryEmpty), findsOneWidget);
  expect(find.text('Ca #07'), findsNothing);
}

Future<void> _testManagerHistory(WidgetTester tester) async {
  final api = await _dashboard(tester, 'MANAGER', {
    StringValue.apiCurrentShiftPath: [(200, _current), (200, _current)],
    StringValue.apiShiftHistoryPath: [(500, {}), (200, _historyPage(1, []))],
  });
  await _tap(tester, find.text(ManagerHomeStrings.opMyShift));
  await _tap(tester, find.text(StringValue.shiftHistoryTitle));
  await _tap(tester, _button(StringValue.dashboardRetry));
  expect(api.historyQueries, [
    {'page': '1', 'cashierId': '1'},
    {'page': '1', 'cashierId': '1'},
  ]);
  expect(find.text(StringValue.shiftHistoryEmpty), findsOneWidget);
}

const _openHistoryShift = {
  'shiftId': 1,
  'cashierId': 1,
  'cashierUsername': 'cashier01',
  'status': 'OPEN',
  'openingCash': '100000.00',
  'openedAt': '2026-12-08T02:00:00.000Z',
  'expected': null,
  'actual': null,
  'variance': null,
  'note': null,
  'closedAt': null,
};

final _closedHistoryShift = {
  ..._pending,
  'cashierId': 1,
  'status': 'CLOSED',
  'openingCash': '100000.00',
  'openedAt': '2026-12-07T02:00:00.000Z',
};

Map<String, Object> _historyPage(
  int page,
  List<Object> rows, {
  bool hasMore = false,
}) => {'page': page, 'rows': rows, 'pageSize': 20, 'hasMore': hasMore};

Finder _button(String label) => find.widgetWithText(FilledButton, label);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

Future<_ShiftAdapter> _dashboard(
  WidgetTester tester,
  String role,
  Map<String, List<(int, Object?)>> responses,
) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(320, 720);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  final auth = _ShiftTestAuth(role);
  Get.put<AuthService>(auth);
  Get.put(SessionGuard(auth));
  addTearDown(Get.reset);

  final dio = BaseApi().dio;
  final original = dio.httpClientAdapter;
  final adapter = _ShiftAdapter(responses);
  dio.httpClientAdapter = adapter;
  addTearDown(() => dio.httpClientAdapter = original);
  await tester.pumpWidget(
    GetMaterialApp(
      theme: AppTheme.light,
      initialRoute: AppPages.dashboard,
      getPages: AppRoutes.pages,
    ),
  );
  await tester.pumpAndSettle();
  return adapter;
}

class _ShiftTestAuth extends AuthService {
  _ShiftTestAuth(this.role);

  final String role;

  @override
  String? get accessToken => _token;

  @override
  LoginResponse? getToken() => LoginResponse(
    accessToken: _token,
    user: User(id: 1, role: role),
  );
}

class _ShiftAdapter implements HttpClientAdapter {
  _ShiftAdapter(this.responses);

  final Map<String, List<(int, Object?)>> responses;
  final requests = <RequestOptions>[];

  Object? lastBody(String path) =>
      requests.lastWhere((request) => request.path.endsWith(path)).data;

  List<Map<String, String>> get historyQueries => [
    for (final request in requests)
      if (request.uri.path == StringValue.apiShiftHistoryPath)
        request.uri.queryParameters,
  ];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    expect(options.headers['Authorization'], 'Bearer $_token');
    final path = options.uri.path;
    expect(options.method, switch (path) {
      StringValue.apiCurrentShiftPath ||
      StringValue.apiPendingShiftsPath ||
      StringValue.apiShiftHistoryPath => 'GET',
      _ => 'POST',
    });
    final index = requests.where((request) => request.uri.path == path).length;
    requests.add(options);
    final (status, body) = responses[path]![index];
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
