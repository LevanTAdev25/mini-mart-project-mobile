import 'package:mini_mart_flutter/base/form/base_dropdown.dart';
import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/widget/base_bottom_sheet.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/const/invoice_strings.dart';
import 'package:mini_mart_flutter/const/manager_invoice_strings.dart';
import 'package:mini_mart_flutter/features/invoice/controller/invoice_controller.dart';
import 'package:mini_mart_flutter/features/product/view/manager_product_ui.dart';

Future<void> showInvoiceFilterSheet(
  BuildContext context,
  InvoiceController controller,
) => showBaseBottomSheet(
  context,
  (_) => _InvoiceFilterForm(controller),
  dismissible: true,
);

class _InvoiceFilterForm extends StatefulWidget {
  const _InvoiceFilterForm(this.controller);
  final InvoiceController controller;

  @override
  State<_InvoiceFilterForm> createState() => _InvoiceFilterFormState();
}

class _InvoiceFilterFormState extends State<_InvoiceFilterForm> {
  final _form = GlobalKey<FormState>();
  late DateTime? _from = widget.controller.range.value?.start;
  late DateTime? _to = widget.controller.range.value?.end;
  late String _status = widget.controller.status.value ?? '';
  late String _shift = widget.controller.shiftId.value?.toString() ?? '';

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: BaseSpacing.space12,
      children: [
        const Text(
          ManagerInvoiceStrings.filterTitle,
          style: BaseTextStyles.screenTitle,
        ),
        _dates(),
        _shiftField(),
        _statusField(),
        _actions(),
      ],
    ),
  );

  Widget _dates() => Row(
    spacing: BaseSpacing.space10,
    children: [
      Expanded(
        child: _date(
          ManagerInvoiceStrings.fromDate,
          _from,
          (value) => _from = value,
        ),
      ),
      Expanded(
        child: _date(ManagerInvoiceStrings.toDate, _to, (value) => _to = value),
      ),
    ],
  );

  Widget _date(String label, DateTime? value, ValueChanged<DateTime> change) =>
      InkWell(
        onTap: () => _pick(value, change),
        borderRadius: BorderRadius.circular(12),
        child: InputDecorator(
          decoration: _decoration(label),
          child: Text(
            value == null
                ? ManagerInvoiceStrings.anyDate
                : InvoiceStrings.date(value),
            maxLines: 1,
            style: BaseTextStyles.body,
          ),
        ),
      );

  Future<void> _pick(DateTime? value, ValueChanged<DateTime> change) async {
    final now = InvoiceStrings.vietnam(DateTime.now());
    final today = DateTime(now.year, now.month, now.day);
    final date = await showDatePicker(
      context: context,
      initialDate: value ?? today,
      firstDate: DateTime(1),
      lastDate: today,
      currentDate: today,
    );
    if (date != null && mounted) setState(() => change(date));
  }

  Widget _shiftField() => TextFormField(
    initialValue: _shift,
    keyboardType: TextInputType.number,
    decoration: _decoration(ManagerInvoiceStrings.workShift),
    onChanged: (value) => _shift = value.trim(),
    validator: (value) {
      final id = value?.trim() ?? '';
      if (id.isEmpty || (int.tryParse(id) ?? 0) > 0) return null;
      return InvoiceStrings.invalidShift;
    },
  );

  Widget _statusField() => BaseDropdown<String>(
    value: _status,
    label: ManagerInvoiceStrings.state,
    options: {
      '': ManagerInvoiceStrings.allStates,
      for (final value in InvoiceStrings.statuses)
        value: InvoiceStrings.status(value),
    },
    onChanged: (value) => _status = value,
  );

  InputDecoration _decoration(String label) => InputDecoration(
    labelText: label,
    errorMaxLines: 2,
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: BaseColor.tetGoldBorder),
    ),
  );

  Widget _actions() => Row(
    spacing: BaseSpacing.space10,
    children: [
      Expanded(
        child: ManagerSecondaryButton(
          label: ManagerInvoiceStrings.clearFilter,
          onPressed: () => _close(null, null, null),
        ),
      ),
      Expanded(
        flex: 2,
        child: ManagerPrimaryButton(
          label: ManagerInvoiceStrings.applyFilter,
          onPressed: _apply,
        ),
      ),
    ],
  );

  void _apply() {
    if (!_form.currentState!.validate()) return;
    final state = _status.isEmpty ? null : _status;
    _close(_range(), state, int.tryParse(_shift));
  }

  DateTimeRange? _range() {
    final first = _from ?? _to;
    final last = _to ?? _from;
    if (first == null || last == null) return null;
    if (first.isAfter(last)) return DateTimeRange(start: last, end: first);
    return DateTimeRange(start: first, end: last);
  }

  void _close(DateTimeRange? range, String? state, int? shift) {
    Navigator.pop(context);
    widget.controller.range.value = range;
    widget.controller.filterOrder(state, shift);
  }
}
