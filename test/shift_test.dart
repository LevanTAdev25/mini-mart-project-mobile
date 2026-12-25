import 'package:mini_mart_flutter/const/manager_shift_strings.dart';
import 'package:mini_mart_flutter/const/confirm_strings.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/widget/base_empty_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;
import 'package:mini_mart_flutter/base/api/base_api.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:mini_mart_flutter/const/manager_home_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/core/routes/app_routes.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/core/service/session_guard.dart';
import 'package:mini_mart_flutter/core/theme/app_theme.dart';
import 'package:mini_mart_flutter/features/login/model/login_response.dart';
import 'package:mini_mart_flutter/const/cashier_strings.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/sales_strings.dart';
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
  testWidgets(
    'Recent orders stay in the current shift and survive missing details',
    _testRecentOrders,
  );
  testWidgets('Recent orders can retry without closing the shift', (
    tester,
  ) async {
    await _dashboard(tester, 'CASHIER', {
      StringValue.apiCurrentShiftPath: [(200, _current), (200, _current)],
      StringValue.apiOrdersPath: [(500, {}), (200, _historyPage(1, []))],
    });
    expect(find.text(CashierStrings.activeShift(1)), findsOneWidget);
    expect(find.text(CashierStrings.unavailable), findsOneWidget);
    expect(
      tester.widget<Icon>(find.byIcon(Icons.cloud_off_outlined)).color,
      BaseColor.returnText,
    );
    await _tap(tester, _button(StringValue.dashboardRetry));
    expect(find.text(CashierStrings.noOrders), findsOneWidget);
    expect(find.text(CashierStrings.noOrdersHint), findsOneWidget);
    final receipt = find.descendant(
      of: find.byType(BaseEmptyState),
      matching: find.byIcon(Icons.receipt_long_outlined),
    );
    expect(tester.widget<Icon>(receipt).color, BaseColor.tetBurgundy);
  });
  testWidgets('Admin force closes a shift with actual cash and reason', (
    tester,
  ) async {
    final path = StringValue.forceClosePath(1);
    final api = await _dashboard(tester, 'ADMIN', {
      StringValue.apiShiftHistoryPath: [
        (200, _historyPage(1, [_openHistoryShift])),
        (200, _historyPage(1, [])),
      ],
      StringValue.apiCreateUserPath: [(200, _historyPage(1, []))],
      path: [
        (200, {'shiftId': 1, 'status': 'CLOSED', 'closedBy': 2}),
      ],
    });
    Get.toNamed<void>(AppPages.shiftHistory);
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Ca #01'));
    await _tap(tester, find.text(StringValue.forceClose));
    await tester.enterText(find.byType(TextFormField).first, '100000');
    await tester.enterText(find.byType(TextFormField).last, '  Kiểm két  ');
    await _tap(tester, _button(StringValue.forceClose).last);
    expect(api.lastBody(path), {'actualCash': 100000, 'note': 'Kiểm két'});
    expect(find.text(StringValue.shiftHistoryEmpty), findsOneWidget);
  });
  testWidgets('Manager cannot approve their own shift', (tester) async {
    final own = {..._pending, 'cashierId': 1};
    final api = await _dashboard(tester, 'MANAGER', {
      StringValue.apiCurrentShiftPath: [(200, null)],
      StringValue.apiPendingShiftsPath: [
        (200, [own]),
        (200, [own]),
      ],
    });
    await _tap(tester, find.text(ManagerHomeStrings.reconcileAction));
    expect(find.text(ManagerShiftStrings.needOtherApprover), findsOneWidget);
    expect(find.text(ManagerShiftStrings.review), findsNothing);
    expect(
      api.requests.any((r) => r.uri.path == StringValue.apiApproveShiftPath),
      isFalse,
    );
  });
  testWidgets('Cashier opens and closes a balanced shift', _testBalanced);
  testWidgets(
    'Quick amounts keep equal sizes on a narrow screen',
    _testQuickAmounts,
  );
  testWidgets('Open conflict restores the active shift', _testOpenConflict);
  testWidgets('Cashier dismisses opening by tapping outside', _tapOutside);
  testWidgets('Submitting a shift blocks both dismiss gestures', _busySheet);
  testWidgets(
    'A cash variance keeps the input and sends a note',
    _testVariance,
  );
  testWidgets('Cashier sees variance before submitting and can cancel', (
    tester,
  ) async {
    final api = await _dashboard(tester, 'CASHIER', {
      StringValue.apiCurrentShiftPath: [
        (200, _current),
        (200, {..._current, 'expectedCash': 120000}),
        (200, _current),
      ],
    });
    await _tap(tester, find.text(StringValue.dashboardShifts));
    await tester.enterText(find.byType(EditableText).first, '115.000');
    await tester.pumpAndSettle();
    expect(find.textContaining('−5.000 ₫'), findsOneWidget);
    await _tap(tester, _button(CashierStrings.submitNote));
    expect(find.text(StringValue.shiftNoteRequired), findsOneWidget);
    expect(
      find.widgetWithText(TextFormField, StringValue.shiftNoteRequired),
      findsOneWidget,
    );
    await tester.enterText(find.byType(EditableText).last, _note);
    await tester.pumpAndSettle();
    expect(find.text(StringValue.shiftNoteRequired), findsNothing);
    await _dragSheet(tester);
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(api.requests.every((request) => request.method == 'GET'), isTrue);
  });
  testWidgets('Manager reviews and approves a pending shift', _testApproval);
  testWidgets(
    'Approval conflict refreshes the pending queue',
    _testApprovalConflict,
  );
  testWidgets(
    'Admin opens shift history without requesting a personal shift',
    _testAccess,
  );
  testWidgets('Cashier cannot open the approval route', _testApprovalAccess);
  testWidgets('Cashier reviews and filters their shift history', _testHistory);
  testWidgets('Manager can view all shift history', _testManagerHistory);
}

Future<void> _dragSheet(WidgetTester tester) async {
  final top = tester.getTopLeft(find.byType(BottomSheet));
  await tester.flingFrom(
    top + const Offset(150, 14),
    const Offset(0, 420),
    1500,
  );
}

Future<void> _tapOutside(WidgetTester tester) async {
  final api = await _dashboard(tester, 'CASHIER', {
    StringValue.apiCurrentShiftPath: [(200, null), (200, null), (200, null)],
  });
  await _tap(tester, find.text(StringValue.dashboardOpenShift));
  expect(find.text('Hủy bỏ'), findsNothing);
  await tester.tapAt(const Offset(10, 50));
  await tester.pumpAndSettle();
  expect(find.byType(BottomSheet), findsNothing);
  expect(api.requests.every((request) => request.method == 'GET'), isTrue);
}

Future<void> _busySheet(WidgetTester tester) async {
  final api = await _dashboard(tester, 'CASHIER', {
    StringValue.apiCurrentShiftPath: [
      (200, null),
      (200, null),
      (200, _current),
      (200, _current),
    ],
    StringValue.apiOpenShiftPath: [
      (201, {'shiftId': 1}),
    ],
  });
  final pending = Completer<void>();
  api.pending = pending.future;
  await _tap(tester, find.text(StringValue.dashboardOpenShift));
  await tester.tap(_button(CashierStrings.confirm));
  await tester.pumpAndSettle();
  await tester.tap(find.text(ConfirmStrings.agree));
  await tester.pump();
  await tester.pump();
  await tester.tapAt(const Offset(10, 50));
  await tester.pump(const Duration(milliseconds: 500));
  expect(find.byType(BottomSheet), findsOneWidget);
  await _dragSheet(tester);
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump();
  expect(find.byType(BottomSheet), findsOneWidget);
  pending.complete();
  await tester.pumpAndSettle();
  expect(find.text(CashierStrings.activeShift(1)), findsOneWidget);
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

Map<String, Object> _order(int id, {int shift = 1}) => {
  'orderId': id,
  'orderCode': 'ORD-$id',
  'cashierId': 1,
  'shiftId': shift,
  'status': 'COMPLETED',
  'createdAt': '2026-12-08T02:32:00Z',
  'subtotal': 107000,
  'discountTotal': 0,
  'total': 107000,
};

Map<String, Object> _detail(int id, List<Object> payments) => {
  ..._order(id),
  'items': [],
  'payments': payments,
};

Future<void> _testRecentOrders(WidgetTester tester) async {
  final path = StringValue.apiOrdersPath;
  final api = await _dashboard(tester, 'CASHIER', {
    StringValue.apiCurrentShiftPath: [(200, _current)],
    path: [
      (
        200,
        _historyPage(1, [
          _order(5, shift: 2),
          _order(4),
          _order(3),
          _order(2),
          _order(1),
        ]),
      ),
    ],
    '$path/4': [
      (
        200,
        _detail(4, [
          {'method': 'CASH', 'amount': 7000},
          {'method': 'BANK', 'amount': 100000},
        ]),
      ),
    ],
    '$path/3': [(404, {})],
    '$path/2': [
      (
        200,
        _detail(2, [
          {'method': 'BANK', 'amount': 107000},
        ]),
      ),
    ],
  });
  _checkRecentOrders(api);
}

void _checkRecentOrders(_ShiftAdapter api) {
  final requests = api.requests.where(
    (r) => r.uri.path.startsWith(StringValue.apiOrdersPath),
  );
  expect(requests, hasLength(4));
  expect(requests.first.uri.queryParameters['shiftId'], '1');
  expect(find.text('ORD-5'), findsNothing);
  expect(find.text('ORD-1'), findsNothing);
  expect(find.text('ORD-3'), findsOneWidget);
  expect(find.text('107.000 đ'), findsNWidgets(3));
  expect(find.text('09:32 · Tiền mặt + CK'), findsOneWidget);
  expect(find.text('09:32'), findsOneWidget);
  expect(find.text('09:32 · Chuyển khoản'), findsOneWidget);
}

Future<void> _testBalanced(WidgetTester tester) async {
  final api = await _dashboard(tester, 'CASHIER', {
    StringValue.apiCurrentShiftPath: [
      (200, null),
      (200, null),
      (200, _current),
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
  expect(find.text(CashierStrings.open), findsOneWidget);
  expect(find.text(StringValue.shiftPendingTitle), findsNothing);
  await tester.enterText(find.byType(EditableText).first, '');
  await _tap(tester, _button(CashierStrings.confirm));
  expect(
    find.widgetWithText(TextFormField, CashierStrings.openingRequired),
    findsOneWidget,
  );
  await _tap(tester, find.widgetWithText(BaseButton, '2.000.000 ₫'));
  expect(find.text(CashierStrings.openingRequired), findsNothing);
  await _tap(tester, _button(CashierStrings.confirm));
  await _agree(tester);
  expect(api.lastBody(StringValue.apiOpenShiftPath), {'openingCash': 2000000});
  expect(find.text(CashierStrings.noOrders), findsOneWidget);
  expect(find.byType(BottomSheet), findsNothing);
  expect(find.text(CashierStrings.activeShift(1)), findsOneWidget);
  await _tap(tester, find.text(StringValue.shiftClosingTitle));
  expect(find.byType(BottomSheet), findsOneWidget);
  expect(find.byType(ShiftPage), findsNothing);
  await _closeBalancedShift(tester, api);
}

Future<void> _closeBalancedShift(WidgetTester tester, _ShiftAdapter api) async {
  expect(find.text('100.000 ₫'), findsOneWidget);
  expect(find.text(StringValue.shiftExpectedCash), findsOneWidget);
  expect(find.text('155.000 ₫'), findsOneWidget);
  final cashField = find.byType(EditableText).first;
  expect(tester.widget<EditableText>(cashField).controller.text, isEmpty);
  await _checkClosingErrors(tester, api);
  await _checkCashierSizes(tester);
  await tester.enterText(cashField, '155.000');
  await tester.pumpAndSettle();
  expect(find.text(CashierStrings.amountLimit), findsNothing);
  await _tap(tester, _button(StringValue.shiftConfirmClose));
  await _agree(tester);
  expect(api.lastBody(StringValue.apiCloseShiftPath), {
    'shiftId': 1,
    'actualCash': 155000,
  });
  expect(find.text(CashierStrings.closedSuccessfully), findsOneWidget);
  final check = find.byIcon(Icons.check_rounded);
  final badge = find
      .ancestor(of: check, matching: find.byType(DecoratedBox))
      .first;
  final decoration =
      tester.widget<DecoratedBox>(badge).decoration as BoxDecoration;
  expect(decoration.color, BaseColor.tetBurgundy);
  expect(decoration.shape, BoxShape.circle);
  await _checkCashierSizes(tester);
  await _tap(tester, _button(StringValue.shiftBackToDashboard));
  expect(find.text(StringValue.dashboardShiftClosed), findsOneWidget);
  expect(find.text(CashierStrings.recentOrders), findsNothing);
}

Future<void> _checkCashierSizes(WidgetTester tester) async {
  final original = tester.view.physicalSize;
  for (final size in const [
    Size(320, 568),
    Size(360, 740),
    Size(393, 851),
    Size(430, 932),
  ]) {
    tester.view.physicalSize = size;
    for (final scale in [1.0, 1.3]) {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  }
  tester.platformDispatcher.clearTextScaleFactorTestValue();
  tester.view.physicalSize = original;
  await tester.pumpAndSettle();
}

Future<void> _checkClosingErrors(WidgetTester tester, _ShiftAdapter api) async {
  expect(find.text(CashierStrings.closingHint), findsOneWidget);
  for (final (input, error) in [
    ('', CashierStrings.closingRequired),
    ('10,', CashierStrings.invalidAmount),
    ('10000000000000', CashierStrings.amountLimit),
  ]) {
    await tester.enterText(find.byType(EditableText).first, input);
    await tester.pumpAndSettle();
    expect(find.text(error), findsNothing);
    await _tap(tester, _button(StringValue.shiftConfirmClose));
    expect(find.widgetWithText(TextFormField, error), findsOneWidget);
    expect(find.text(StringValue.shiftInvalidCash), findsNothing);
    expect(
      api.requests.any((r) => r.uri.path == StringValue.apiCloseShiftPath),
      isFalse,
    );
  }
}

void _expectCenteredAction(WidgetTester tester, String label) {
  final face = find.descendant(of: _button(label), matching: find.byType(Ink));
  final decoration = tester.widget<Ink>(face).decoration as BoxDecoration;
  expect(decoration.boxShadow, isNull);
  expect(
    tester.getCenter(find.text(label)).dy,
    closeTo(tester.getCenter(face).dy, 0.5),
  );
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

  _expectCenteredAction(tester, CashierStrings.confirm);
  _expectCenteredAction(tester, '500.000 ₫');
  final options = [
    for (final label in ['500.000 ₫', '1.000.000 ₫', '2.000.000 ₫'])
      tester.getRect(find.widgetWithText(BaseButton, label)),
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
      (200, _current),
    ],
    StringValue.apiOpenShiftPath: [
      (409, {'message': 'Ca đang mở'}),
    ],
  });
  await _tap(tester, find.text(StringValue.dashboardOpenShift));
  await _tap(tester, _button(CashierStrings.confirm));
  await _agree(tester);
  expect(find.text(CashierStrings.activeShift(1)), findsOneWidget);
  expect(find.byType(BottomSheet), findsNothing);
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
  await tester.enterText(find.byType(EditableText).first, '115.000');
  expect(find.text(StringValue.shiftExpectedCash), findsNothing);
  await _tap(tester, _button(StringValue.shiftConfirmClose));
  await _agree(tester);
  expect(find.text(StringValue.shiftNoteRequired), findsOneWidget);
  final fields = find.byType(EditableText);
  expect(tester.widget<EditableText>(fields.first).controller.text, '115.000');
  await tester.enterText(fields.last, '  $_note  ');
  await _tap(tester, _button(StringValue.shiftConfirmClose));
  await _agree(tester);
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
  expect(find.textContaining('#07 · cashier01'), findsOneWidget);
  await _tap(tester, find.text(ManagerShiftStrings.review));
  expect(find.text('${ManagerShiftStrings.detailTitle} #07'), findsOneWidget);
  await _tap(tester, find.text(ManagerShiftStrings.continueApprove));
  await _tap(tester, find.text(ManagerShiftStrings.approve));
  await _agree(tester);
  expect(api.lastBody(StringValue.apiApproveShiftPath), {'shiftId': 7});
  expect(
    api.requests.where((r) => r.uri.path == StringValue.apiPendingShiftsPath),
    hasLength(2),
  );
  await _checkApprovalResult(tester, status);
}

Future<void> _checkApprovalResult(WidgetTester tester, int status) async {
  if (status == 200) {
    expect(
      find.textContaining('${ManagerShiftStrings.approvedHeading} #07'),
      findsOneWidget,
    );
    await _tap(tester, find.text(ManagerShiftStrings.overview));
    expect(find.text(ManagerHomeStrings.opShiftManagement), findsOneWidget);
    return;
  }
  expect(find.text(StringValue.shiftPendingChanged), findsOneWidget);
  await _tap(tester, find.text(StringValue.shiftReloadPending));
  expect(find.text(StringValue.shiftPendingEmpty), findsOneWidget);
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
    StringValue.apiShiftHistoryPath: [(200, _historyPage(1, []))],
    StringValue.apiCreateUserPath: [(200, _historyPage(1, []))],
  });
  Get.toNamed<void>(AppPages.shifts);
  await tester.pumpAndSettle();
  expect(find.byType(ShiftPage), findsNothing);
  expect(api.historyQueries.single, {'page': '1'});
  expect(
    api.requests.any((r) => r.uri.path == StringValue.apiCurrentShiftPath),
    isFalse,
  );
}

Future<void> _testHistory(WidgetTester tester) async {
  final api = await _dashboard(tester, 'CASHIER', {
    StringValue.apiCurrentShiftPath: [
      (200, null),
      (200, {..._current, 'expectedCash': 155000}),
    ],
    StringValue.apiShiftHistoryPath: [
      (200, _historyPage(1, [_openHistoryShift], hasMore: true)),
      (200, _historyPage(2, [_closedHistoryShift])),
      (200, _historyPage(1, [])),
    ],
  });
  await _tap(tester, find.text(SalesStrings.profile));
  await _tap(tester, find.text(CashierStrings.history));
  expect(find.text('155.000 ₫'), findsOneWidget);
  expect(find.text('${CashierStrings.revenue}: 55.000 ₫'), findsOneWidget);
  expect(api.historyQueries.single, {'page': '1'});
  expect(
    find.text(CashierStrings.loaded(CashierStrings.shiftsCount(1))),
    findsOneWidget,
  );
  expect(find.text('Ca #01'), findsOneWidget);
  await _tap(tester, find.text('Ca #01'));
  expect(find.text('Mở ca lúc 09:00 · 08/12/2026'), findsOneWidget);
  expect(find.textContaining(StringValue.shiftClosedAt), findsNothing);
  await _tap(tester, find.text('Ca #01'));
  await _tap(tester, _button(StringValue.shiftHistoryLoadMore));
  expect(api.historyQueries.last, {'page': '2'});
  expect(find.text(CashierStrings.shiftsCount(1)), findsNWidgets(2));
  expect(find.text('Ca #01'), findsOneWidget);
  await _tap(tester, find.text('Ca #07'));
  expect(find.text('Mở ca lúc 09:00 · 07/12/2026'), findsOneWidget);
  expect(find.text('Đóng ca lúc 17:00 · 08/12/2026'), findsOneWidget);
  expect(find.text('−5.000 ₫'), findsOneWidget);
  expect(find.text(_pending['note']! as String), findsOneWidget);
  await _checkEmptyHistory(tester);
  expect(api.historyQueries.last, {'page': '1', 'status': 'PENDING_APPROVAL'});
}

Future<void> _checkEmptyHistory(WidgetTester tester) async {
  await _tap(tester, _button(StringValue.shiftHistoryPending));
  expect(find.text(CashierStrings.noMatchingShifts), findsOneWidget);
  expect(find.text(CashierStrings.noMatchingShiftsHint), findsOneWidget);
  expect(
    tester.widget<Icon>(find.byIcon(Icons.event_busy_outlined)).color,
    BaseColor.tetBurgundy,
  );
  expect(find.text('Ca #07'), findsNothing);
}

Future<void> _testManagerHistory(WidgetTester tester) async {
  final api = await _dashboard(tester, 'MANAGER', {
    StringValue.apiCurrentShiftPath: [
      (200, _current),
      (200, {..._current, 'expectedCash': 155000}),
    ],
    StringValue.apiShiftHistoryPath: [(500, {}), (200, _historyPage(1, []))],
    StringValue.apiCreateUserPath: [(200, _historyPage(1, []))],
  });
  await _tap(tester, find.text(ManagerHomeStrings.opMyShift));
  expect(find.byType(ShiftPage), findsOneWidget);
  expect(find.byType(BottomSheet), findsNothing);
  expect(find.textContaining(StringValue.shiftStartedAt), findsOneWidget);
  expect(find.text(StringValue.shiftOpeningCash), findsOneWidget);
  await _tap(tester, find.text(StringValue.shiftHistoryTitle));
  expect(find.textContaining(CashierStrings.currentShift), findsNothing);
  expect(find.textContaining(CashierStrings.revenue), findsNothing);
  expect(find.text(StringValue.shiftExpectedCash), findsNothing);
  await _tap(tester, _button(StringValue.dashboardRetry));
  expect(
    api.requests.where((r) => r.uri.path == StringValue.apiCurrentShiftPath),
    hasLength(2),
  );
  expect(api.historyQueries, [
    {'page': '1'},
    {'page': '1'},
  ]);
  expect(find.text(StringValue.shiftHistoryEmpty), findsOneWidget);
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
  expect(find.byType(ShiftPage), findsOneWidget);
  expect(find.byType(BottomSheet), findsNothing);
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

Finder _button(String label) => find.widgetWithText(BaseButton, label);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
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

  @override
  Future<Map<String, dynamic>> profile() async => {'username': 'cashier01'};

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
  Future<void>? pending;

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
      _ when path.startsWith(StringValue.apiOrdersPath) => 'GET',
      StringValue.apiCreateUserPath ||
      StringValue.apiCurrentShiftPath ||
      StringValue.apiPendingShiftsPath ||
      StringValue.apiShiftHistoryPath => 'GET',
      _ => 'POST',
    });
    final index = requests.where((request) => request.uri.path == path).length;
    requests.add(options);
    if (options.method == 'POST') await pending;
    final (
      status,
      body,
    ) = path == StringValue.apiOrdersPath && !responses.containsKey(path)
        ? (200, _historyPage(1, []))
        : responses[path]![index];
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

Future<void> _agree(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.tap(find.text(ConfirmStrings.agree));
  await tester.pumpAndSettle();
}
