import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_size.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/string_value.dart';

class BaseBadge extends StatelessWidget {
  const BaseBadge(
    this.label, {
    super.key,
    this.color = BaseColor.lavender,
    this.icon,
  });
  final String label;
  final IconData? icon;
  final Color color;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(shape: const StadiumBorder(), color: color),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: BaseSpacing.space10,
        vertical: BaseSpacing.space6,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: BaseSize.icon16, color: BaseColor.ink),
            const SizedBox(width: BaseSpacing.space4),
          ],
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: BaseColor.ink,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class BaseIdentity extends StatelessWidget {
  const BaseIdentity({
    super.key,
    required this.title,
    required this.subtitle,
    this.icon,
    this.trailing,
    this.tint = BaseColor.lavender,
  });
  final String title, subtitle;
  final IconData? icon;
  final Widget? trailing;
  final Color tint;

  Widget _avatar() => CircleAvatar(
    radius: BaseSize.radius22,
    backgroundColor: tint,
    foregroundColor: BaseColor.deepPurple,
    child: icon == null
        ? FittedBox(
            child: Text(
              _initials,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          )
        : Icon(icon),
  );

  String get _initials {
    final words = title
        .trim()
        .split(RegExp(r'\s+'))
        .where((v) => v.isNotEmpty)
        .toList();
    if (words.isEmpty) return StringValue.empty;
    return [
      words.first,
      if (words.length > 1) words.last,
    ].map((v) => v.characters.first).join().toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme;
    return Row(
      spacing: BaseSpacing.space12,
      children: [
        _avatar(),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: style.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: BaseColor.ink,
                ),
              ),
              if (subtitle.isNotEmpty)
                Text(
                  subtitle,
                  style: style.bodySmall?.copyWith(color: BaseColor.muted),
                ),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class BaseNotice extends StatelessWidget {
  const BaseNotice(
    this.message, {
    super.key,
    this.retry,
    this.icon = Icons.inbox_outlined,
  });
  final String message;
  final VoidCallback? retry;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Padding(
    padding: BaseSpacing.dashboardBody,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: BaseSpacing.space12,
      children: [
        CircleAvatar(
          backgroundColor: retry == null ? BaseColor.lavender : BaseColor.peach,
          child: Icon(
            retry == null ? icon : Icons.cloud_off_outlined,
            color: BaseColor.deepPurple,
          ),
        ),
        Text(
          message,
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: BaseColor.muted),
        ),
        if (retry != null)
          OutlinedButton.icon(
            onPressed: retry,
            icon: const Icon(Icons.refresh),
            label: const Text(StringValue.dashboardRetry),
          ),
      ],
    ),
  );
}

class BaseSegments<T extends Object> extends StatelessWidget {
  const BaseSegments({
    super.key,
    required this.selected,
    required this.labels,
    required this.onChanged,
  });
  final T selected;
  final Map<T, String> labels;
  final ValueChanged<T>? onChanged;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: BaseColor.paleLavender,
      borderRadius: BorderRadius.circular(BaseSize.radius18),
    ),
    child: Padding(
      padding: const EdgeInsets.all(BaseSpacing.space4),
      child: Row(
        children: [
          for (final item in labels.entries) Expanded(child: _button(item)),
        ],
      ),
    ),
  );
  Widget _button(MapEntry<T, String> item) {
    final chosen = selected == item.key;
    return Semantics(
      selected: chosen,
      child: TextButton(
        style: TextButton.styleFrom(
          foregroundColor: chosen ? BaseColor.white : BaseColor.deepPurple,
          backgroundColor: chosen ? BaseColor.primary : BaseColor.transparent,
          padding: const EdgeInsets.symmetric(
            horizontal: BaseSpacing.space4,
            vertical: BaseSpacing.space10,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(BaseSize.radius13),
          ),
        ),
        onPressed: onChanged == null ? null : () => onChanged!(item.key),
        child: Text(
          item.value,
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class BaseAmount extends StatelessWidget {
  const BaseAmount({
    super.key,
    required this.label,
    required this.amount,
    this.color = BaseColor.lavender,
  });
  final String label, amount;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(BaseSpacing.space16),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(BaseSize.radius18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: BaseSpacing.space4,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: BaseColor.muted,
            fontWeight: FontWeight.w700,
          ),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            amount,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w900,
              color: BaseColor.deepPurple,
            ),
          ),
        ),
      ],
    ),
  );
}

class BaseDetailRow extends StatelessWidget {
  const BaseDetailRow({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
  });
  final String label, value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium;
    final caption = Text(label, style: style?.copyWith(color: BaseColor.muted));
    final data = Text(
      value,
      textAlign: TextAlign.end,
      style: style?.copyWith(
        color: valueColor ?? BaseColor.ink,
        fontWeight: FontWeight.w700,
      ),
    );
    return MergeSemantics(
      child: LayoutBuilder(
        builder: (context, box) {
          if (box.maxWidth < MediaQuery.textScalerOf(context).scale(210)) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: BaseSpacing.space4,
              children: [caption, data],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: BaseSpacing.space12,
            children: [
              Expanded(child: caption),
              Expanded(child: data),
            ],
          );
        },
      ),
    );
  }
}
