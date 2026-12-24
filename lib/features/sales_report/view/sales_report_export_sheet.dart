part of 'sales_report_page.dart';

Future<void> _showExportSheet(
  BuildContext context,
  SalesReportController controller,
) => showDialog<void>(
  context: context,
  builder: (_) => _ExportSheet(controller),
);

/// Confirms the export, shows progress, then the result.
class _ExportSheet extends StatefulWidget {
  const _ExportSheet(this.controller);
  final SalesReportController controller;

  @override
  State<_ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<_ExportSheet> {
  bool _busy = false;
  bool _done = false;
  String? _message;

  @override
  Widget build(BuildContext context) => BaseSurfaceDialog(
    children: [
      const Icon(
        Icons.file_download_outlined,
        size: 40,
        color: BaseColor.tetBurgundy,
      ),
      const Text(
        ManagerInvoiceStrings.exportTitle,
        textAlign: TextAlign.center,
        style: BaseTextStyles.screenTitle,
      ),
      _file(),
      if (_busy) ...const [
        LinearProgressIndicator(color: BaseColor.tetBurgundy),
        Text(ManagerInvoiceStrings.exporting, style: _muted),
      ],
      if (_message case final message?) ManagerNoticeBanner(message: message),
      ..._actions(),
    ],
  );

  Widget _file() => ManagerProductCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(ManagerInvoiceStrings.fileName, style: _bold),
        Text(widget.controller.filter.value.summary, style: _muted),
      ],
    ),
  );

  List<Widget> _actions() => [
    if (!_done)
      ManagerPrimaryButton(
        label: ManagerInvoiceStrings.exportAction,
        onPressed: _busy ? null : _export,
      ),
    ManagerSecondaryButton(
      muted: true,
      label: _done ? ManagerInvoiceStrings.close : ManagerInvoiceStrings.cancel,
      onPressed: () => Navigator.pop(context),
    ),
  ];

  Future<void> _export() async {
    setState(() {
      _busy = true;
      _message = null;
    });
    final message = await widget.controller.export();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _done = message == ReportStrings.exported;
      _message = message ?? ManagerInvoiceStrings.exportIdle;
    });
  }
}
