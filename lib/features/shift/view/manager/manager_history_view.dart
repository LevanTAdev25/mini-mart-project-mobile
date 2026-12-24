import 'package:mini_mart_flutter/base/form/base_dropdown.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/widget/manager_widgets.dart';
import 'package:mini_mart_flutter/const/manager_shift_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/product/view/manager_product_ui.dart';
import 'package:mini_mart_flutter/features/shift/controller/shift_history_controller.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_history.dart';
import 'package:mini_mart_flutter/features/shift/view/manager/manager_shift_entries.dart';

/// Shift history with status and employee filters for the manager.
class ManagerShiftHistoryView extends StatelessWidget {
  const ManagerShiftHistoryView({super.key, required this.controller});

  final ShiftHistoryController controller;

  @override
  Widget build(BuildContext context) => Obx(() {
    final id = controller.cashierId.value;
    final name = id == null ? null : controller.staff[id];
    final rows = controller.rows.toList(growable: false);
    return ManagerProductScaffold(
      title: name == null
          ? StringValue.shiftHistoryTitle
          : '${ManagerShiftStrings.shiftsOf} $name',
      children: [
        _filters(controller.selectedStatus.value),
        _employees(),
        if (rows.isNotEmpty)
          ManagerShiftRows(history: controller, entries: rows),
        ...managerHistoryFooter(controller),
        if (id != null)
          ManagerSecondaryButton(
            label: ManagerShiftStrings.clearEmployee,
            onPressed: () => _selectEmployee(0),
          ),
      ],
    );
  });

  Widget _filters(ShiftHistoryStatus? selected) =>
      ManagerTabBar<ShiftHistoryStatus?>(
        values: const [null, ...ShiftHistoryStatus.values],
        selected: selected,
        labelOf: (status) => switch (status) {
          ShiftHistoryStatus.open => ManagerShiftStrings.open,
          ShiftHistoryStatus.closed => ManagerShiftStrings.closed,
          ShiftHistoryStatus.pendingApproval => ManagerShiftStrings.pending,
          null => ManagerShiftStrings.all,
        },
        onSelected: controller.filterBy,
      );

  Widget _employees() {
    if (controller.staffFailed.value) {
      return ManagerSecondaryButton(
        label: StringValue.staffLoadFailed,
        onPressed: controller.loadStaff,
      );
    }
    final id = controller.cashierId.value ?? 0;
    return BaseDropdown<int>(
      key: ValueKey('$id/${controller.staff.length}'),
      value: id,
      options: {0: StringValue.allEmployees, ...controller.staff},
      onChanged: _selectEmployee,
    );
  }

  void _selectEmployee(int id) {
    controller.cashierId.value = id == 0 ? null : id;
    controller.reload();
  }
}
