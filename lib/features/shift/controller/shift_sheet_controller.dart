import 'package:get/get.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/features/shift/controller/shift_controller.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_cash.dart';

class ShiftSheetController extends ShiftController {
  ShiftSheetController(super.repository)
    : super(
        canApprove: false,
        userId: Get.isRegistered<AuthService>()
            ? Get.find<AuthService>().getToken()?.user?.id
            : null,
      );

  static const amounts = [50000000, 100000000, 200000000];

  @override
  void onInit() {
    selectOpening(amounts.first);
    super.onInit();
  }

  @override
  Future<void> loadCurrent() async {
    await super.loadCurrent();
    if (isClosed || screen.value != ShiftScreen.active) return;
    closingExpectedCash = current?.expectedCash;
    screen.value = ShiftScreen.closing;
  }

  int? get variance {
    final actual = ShiftCash.parseInput(actualCash.text);
    final expected = closingExpectedCash;
    if (actual == null || expected == null) return null;
    return actual - expected;
  }

  String? validateNote(String? value) {
    if ((variance ?? 0) == 0 || (value ?? '').trim().isNotEmpty) return null;
    return StringValue.shiftNoteRequired;
  }

  @override
  Future<void> close() async {
    if (validateNote(note.text) case final message?) {
      error.value = message;
      return;
    }
    await super.close();
  }
}
