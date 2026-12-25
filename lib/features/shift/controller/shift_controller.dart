import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/api/base_error_response.dart';
import 'package:mini_mart_flutter/base/controller/base_getx_controller.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/const/cashier_strings.dart';
import 'package:mini_mart_flutter/features/shift/model/shift.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_cash.dart';
import 'package:mini_mart_flutter/features/shift/repository/shift_repository.dart';

enum ShiftScreen {
  loading,
  loadError,
  opening,
  active,
  closing,
  result,
  pending,
  pendingDetail,
  approved,
  pendingConflict;

  bool get isApproval => switch (this) {
    pending || pendingDetail || approved || pendingConflict => true,
    _ => false,
  };
}

class ShiftController extends BaseGetxController {
  ShiftController(
    this._repository, {
    required this.canApprove,
    required this.userId,
    this.approvalOnly = false,
  });

  final ShiftRepository _repository;
  final bool canApprove;
  final int? userId;
  String approvalNote = '';
  bool get ownShift => userId != null && selectedPending?.cashierId == userId;
  final bool approvalOnly;
  final screen = ShiftScreen.loading.obs;
  final error = RxnString();
  final openingCash = TextEditingController(
    text: ShiftCash.format(ShiftCash.defaultOpening),
  );
  final actualCash = TextEditingController();
  final note = TextEditingController();
  final openingSelection = RxnInt(ShiftCash.defaultOpening);
  final cashierForm = GlobalKey<FormState>();

  String? validateCash(String? value) {
    final input = value?.trim() ?? '';
    if (input.isEmpty) {
      return screen.value == ShiftScreen.closing
          ? CashierStrings.closingRequired
          : CashierStrings.openingRequired;
    }
    if (ShiftCash.parseInput(input) != null) return null;
    if (input.endsWith(',')) return CashierStrings.invalidAmount;
    return CashierStrings.amountLimit;
  }

  OpenShift? current;
  int? closingExpectedCash;
  ShiftReconciliation? result;
  String submittedNote = StringValue.empty;
  List<PendingShift>? pending;
  PendingShift? selectedPending;

  bool get busy => isLoadingOverlay.value;

  @override
  void onInit() {
    super.onInit();
    openingCash.addListener(_updateSelection);
    if (approvalOnly) {
      showPending();
      return;
    }
    loadCurrent();
  }

  @override
  void onClose() {
    openingCash.dispose();
    actualCash.dispose();
    note.dispose();
    super.onClose();
  }

  void _updateSelection() {
    openingSelection.value = ShiftCash.parseInput(openingCash.text);
  }

  void selectOpening(int amount) {
    openingCash.text = ShiftCash.format(amount);
  }

  Future<void> refreshScreen() async {
    if (busy || isClosed) return;
    switch (screen.value) {
      case ShiftScreen.pending:
        await showPending();
      case ShiftScreen.active || ShiftScreen.loadError || ShiftScreen.opening:
        await loadCurrent();
      default:
        return;
    }
  }

  Future<void> loadCurrent() async {
    screen.value = ShiftScreen.loading;
    error.value = null;
    try {
      final shift = await _repository.current();
      if (isClosed) return;
      _showCurrent(shift);
    } catch (failure) {
      if (isClosed) return;
      error.value = _message(failure, StringValue.dashboardShiftError);
      screen.value = ShiftScreen.loadError;
    }
  }

  void _showCurrent(OpenShift? shift) {
    current = shift;
    screen.value = shift == null ? ShiftScreen.opening : ShiftScreen.active;
  }

  Future<void> open() async {
    final amount = ShiftCash.parseInput(openingCash.text);
    if (busy || screen.value != ShiftScreen.opening) return;
    if (amount == null) {
      error.value = StringValue.shiftInvalidCash;
      return;
    }
    await _submit(StringValue.shiftOpenError, () async {
      int id;
      try {
        id = await _repository.open(amount);
      } on BaseErrorResponse catch (failure) {
        if (failure.statusCode != 409) rethrow;
        final existing = await _repository.current();
        if (existing == null) rethrow;
        if (!isClosed) _showCurrent(existing);
        return;
      }
      if (isClosed) return;
      final opened = OpenShift(id: id, openingCash: amount);
      _showCurrent(opened);
      await _syncOpenedShift();
    });
  }

  Future<void> _syncOpenedShift() async {
    try {
      final latest = await _repository.current();
      if (isClosed) return;
      _showCurrent(latest);
      screen.refresh();
    } catch (failure) {
      if (!isClosed) {
        error.value = _message(failure, StringValue.dashboardShiftError);
      }
    }
  }

  Future<void> beginClosing() async {
    final shift = current;
    if (busy || shift == null || screen.value != ShiftScreen.active) return;
    closingExpectedCash = null;
    screen.value = ShiftScreen.closing;
    await _submit(StringValue.dashboardShiftError, () async {
      final latest = await _repository.current();
      if (isClosed) return;
      if (latest == null || latest.id != shift.id) {
        actualCash.clear();
        note.clear();
        _showCurrent(latest);
        return;
      }
      current = latest;
      closingExpectedCash = latest.expectedCash;
    });
  }

  Future<void> close() async {
    final shift = current;
    if (busy || shift == null || screen.value != ShiftScreen.closing) return;
    final amount = ShiftCash.parseInput(actualCash.text);
    if (amount == null) {
      error.value = StringValue.shiftInvalidCash;
      return;
    }
    final explanation = note.text.trim();
    await _submit(StringValue.shiftCloseError, () async {
      try {
        result = await _repository.close(shift.id, amount, explanation);
      } on BaseErrorResponse catch (failure) {
        if (failure.statusCode == 409 && !isClosed) {
          error.value = failure.serverMessage ?? StringValue.pendingPayment;
          return;
        }
        if (failure.statusCode != 400 || explanation.isNotEmpty) rethrow;
        if (!isClosed) {
          error.value = failure.serverMessage ?? StringValue.shiftNoteRequired;
        }
        return;
      }
      if (isClosed) return;
      submittedNote = explanation;
      screen.value = ShiftScreen.result;
    });
  }

  Future<void> showPending() async {
    if (!canApprove || busy) return;
    pending = null;
    selectedPending = null;
    screen.value = ShiftScreen.pending;
    await _submit(StringValue.shiftPendingError, _refreshPending);
  }

  void review(PendingShift shift) {
    if (!canApprove || busy || screen.value != ShiftScreen.pending) return;
    error.value = null;
    approvalNote = '';
    selectedPending = shift;
    screen.value = ShiftScreen.pendingDetail;
  }

  Future<void> approve() async {
    final shift = selectedPending;
    if (!canApprove ||
        ownShift ||
        busy ||
        shift == null ||
        screen.value != ShiftScreen.pendingDetail) {
      return;
    }
    await _submit(StringValue.shiftApproveError, () async {
      try {
        await _repository.approve(shift.id, note: approvalNote);
        if (isClosed) return;
        screen.value = ShiftScreen.approved;
      } on BaseErrorResponse catch (failure) {
        if (failure.statusCode != 409 && failure.statusCode != 404) rethrow;
        if (!isClosed) screen.value = ShiftScreen.pendingConflict;
      }
    });
  }

  void backFromReview() {
    error.value = null;
    selectedPending = null;
    screen.value = ShiftScreen.pending;
  }

  Future<void> _refreshPending() async {
    final shifts = await _repository.pending();
    if (isClosed) return;
    pending = shifts;
    screen.refresh();
  }

  void backToCurrent() {
    error.value = null;
    _showCurrent(current);
  }

  Future<void> _submit(String fallback, Future<void> Function() action) async {
    error.value = null;
    isLoadingOverlay.value = true;
    try {
      await action();
    } catch (failure) {
      if (!isClosed) error.value = _message(failure, fallback);
    } finally {
      if (!isClosed) isLoadingOverlay.value = false;
    }
  }

  String _message(Object failure, String fallback) {
    if (failure is BaseErrorResponse) {
      return failure.serverMessage ?? failure.message ?? fallback;
    }
    return fallback;
  }
}
