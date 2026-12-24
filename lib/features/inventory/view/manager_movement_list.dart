part of 'manager_inventory_view.dart';

/// Movements of today, then of each month, one card per group.
List<Widget> movementGroups(List<StockRow> rows) {
  final groups = <String, List<StockRow>>{};
  for (final row in rows) {
    groups.putIfAbsent(_movementHeading(row.time), () => []).add(row);
  }
  return [
    for (final (index, group) in groups.entries.indexed) ...[
      if (index > 0) const SizedBox(height: 14),
      Text(group.key, style: BaseTextStyles.sectionTitle),
      const SizedBox(height: 8),
      _MovementGroup(group.value),
    ],
  ];
}

/// [time] reads "HH:mm dd/MM/yyyy" in Vietnam time.
String _movementHeading(String? time) {
  if (time == null) return StockStrings.movementsTitle;
  final date = time.split(' ').last;
  final today = DateTime.now().toUtc().add(const Duration(hours: 7));
  if (date == ProductInput.displayDate(today)) {
    return StockStrings.todayHeading(date.substring(0, 5));
  }
  final parts = date.split('/');
  return StockStrings.monthHeading(int.parse(parts[1]), parts.last);
}

class _MovementGroup extends StatelessWidget {
  const _MovementGroup(this.rows);
  final List<StockRow> rows;

  @override
  Widget build(BuildContext context) => ManagerProductCard(
    padding: const EdgeInsets.symmetric(horizontal: 14),
    child: Column(
      children: [
        for (final (index, row) in rows.indexed) ...[
          if (index > 0)
            const Divider(height: 1, color: BaseColor.tetGoldBorder),
          _MovementCard(row: row),
        ],
      ],
    ),
  );
}

class _MovementCard extends StatelessWidget {
  const _MovementCard({required this.row});

  final StockRow row;

  @override
  Widget build(BuildContext context) {
    final delta = row.change ?? 0;
    final positive = delta > 0;
    final (icon, bg, fg) = _iconStyle(row.kind);
    final deltaText = positive ? '+$delta' : '$delta';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 20, color: fg),
          ),
          const SizedBox(width: 12),
          Expanded(child: _details()),
          const SizedBox(width: 8),
          Text(
            deltaText,
            style: BaseTextStyles.itemTitle.copyWith(
              color: positive
                  ? BaseColor.snackSuccessIcon
                  : BaseColor.tetRedIcon,
            ),
          ),
        ],
      ),
    );
  }

  Widget _details() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 3,
    children: [
      Text(
        '${row.status} · ${row.title}',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: BaseTextStyles.itemTitle,
      ),
      Text(
        [if (row.time != null) row.time!, row.caption].join(' · '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: BaseTextStyles.caption,
      ),
      if (row.kind == 'IMPORT')
        for (final field in row.fields.where(
          (f) => f.label == StockStrings.price,
        ))
          Text('${field.label} · ${field.value}'),
      if (row.note != null) _note(),
    ],
  );
  Widget _note() => Text(
    row.note!,
    maxLines: 2,
    overflow: TextOverflow.ellipsis,
    style: BaseTextStyles.caption,
  );

  (IconData, Color, Color) _iconStyle(String? kind) {
    return switch (kind) {
      'IMPORT' || 'RETURN' => (
        Icons.local_shipping_outlined,
        BaseColor.snackSuccessBg,
        BaseColor.snackSuccessIcon,
      ),
      'DAMAGED' || 'EXPIRED_WRITEOFF' => (
        Icons.warning_amber_rounded,
        BaseColor.tetSoftRedBg,
        BaseColor.tetRedIcon,
      ),
      'STOCKTAKE_ADJUST' => (
        Icons.tune_rounded,
        BaseColor.tetCreamSurface,
        BaseColor.tetAmberIcon,
      ),
      _ => (
        Icons.shopping_bag_outlined,
        BaseColor.tetCreamSurface,
        BaseColor.tetInk,
      ),
    };
  }
}
