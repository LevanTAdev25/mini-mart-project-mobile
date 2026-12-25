part of 'base_button.dart';

enum BaseButtonAppearance {
  plain,
  tab,
  catalog,
  catalogPrimary,
  catalogAction,
  catalogIcon,
  danger,
  cream,
  primary,
  flatPrimary,
  chip,
  batch,
  scan,
  nav,
  reconcile,
  bell,
  back,
  dashboardNav,
  stockPrimary,
  stockSecondary,
  stockTab,
  stockCancel,
  stockBack,
  reportTab,
  caution;

  Color foreground(bool selected) => switch (this) {
    chip => selected ? BaseColor.white : BaseColor.loginLabel,
    bell || scan => BaseColor.white,
    primary ||
    flatPrimary ||
    catalogPrimary ||
    reconcile ||
    stockPrimary => BaseColor.tetWarmWhite,
    stockSecondary => BaseColor.tetCrimsonText,
    stockTab => selected ? BaseColor.tetWarmWhite : const Color(0xFF60493C),
    stockCancel => const Color(0xFF57483D),
    stockBack => BaseColor.tetInk,
    reportTab => selected ? BaseColor.tetBurgundy : BaseColor.tetNavMuted,
    caution => BaseColor.tetAmberIcon,
    catalogAction || cream => BaseColor.tetCrimsonText,
    catalogIcon || back => BaseColor.tetInk,
    tab => selected ? BaseColor.tetWarmWhite : BaseColor.tetTabInk,
    batch => selected ? BaseColor.tetWarmWhite : BaseColor.tetInk,
    nav => selected ? BaseColor.tetBurgundy : BaseColor.tetNavMuted,
    dashboardNav => selected ? BaseColor.primary : BaseColor.muted,
    danger => BaseColor.tetRedIcon,
    _ => BaseColor.tetTabInk,
  };

  Color navIndicator(bool selected) => this == nav
      ? foreground(selected)
      : selected
      ? BaseColor.lavender
      : BaseColor.transparent;
  static const creamGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [BaseColor.white, BaseColor.tetCanvas],
  );

  BoxDecoration _decoration(bool filled, bool outlinedAction, bool iconOnly) {
    final radius = BorderRadius.circular(outlinedAction ? 13 : 10);
    return BoxDecoration(
      borderRadius: radius,
      border: Border.all(
        color: filled ? BaseColor.tetGoldButtonBorder : BaseColor.tetGoldBorder,
      ),
      color: filled ? BaseColor.chartActiveBar : BaseColor.tetWarmWhite,
      gradient: !filled && (outlinedAction || iconOnly) ? creamGradient : null,
      boxShadow: [
        if (filled)
          const BoxShadow(
            color: BaseColor.tetNavShadow,
            blurRadius: 4,
            offset: Offset(0, 3),
          ),
        if (outlinedAction || iconOnly)
          BoxShadow(
            color: BaseColor.tetNavShadow.withValues(alpha: 0.07),
            blurRadius: 3,
            offset: const Offset(0, 2),
          ),
      ],
    );
  }

  BoxDecoration _tab(bool selected) => BoxDecoration(
    borderRadius: const BorderRadius.all(Radius.circular(10)),
    color: selected ? BaseColor.chartActiveBar : BaseColor.tetTabSurface,
    border: Border.all(
      color: selected ? BaseColor.tetGoldButtonBorder : BaseColor.tetTabBorder,
      width: selected ? 0.75 : 1,
    ),
  );
  BoxDecoration? decoration(bool selected, double height) => switch (this) {
    chip => BoxDecoration(
      color: selected ? BaseColor.pos : BaseColor.posChip,
      borderRadius: BorderRadius.circular(20),
    ),
    dashboardNav => null,
    back => _cream(),
    plain => null,
    tab => _tab(selected),
    catalog => _decoration(false, false, false),
    catalogPrimary => _decoration(true, false, false),
    catalogAction => _decoration(false, true, false),
    catalogIcon => _decoration(false, false, true),
    danger => _danger(),
    cream => _cream(),
    primary || flatPrimary => _primary(height),
    batch => _batch(selected),
    scan => _scan(),
    nav => _nav(),
    reconcile => _reconcile(),
    bell => _bell(),
    stockPrimary => _stockFace(filled: true),
    stockSecondary => _stockFace(),
    stockCancel => _stockFace(cancel: true),
    stockTab => _stockFace(filled: selected, compact: true),
    stockBack => _stockFace(back: true),
    reportTab => null,
    caution => _caution(),
  };
  BoxDecoration _caution() => BoxDecoration(
    color: BaseColor.tetCreamSurface,
    borderRadius: BorderRadius.circular(13),
    border: Border.all(color: BaseColor.tetGoldTileBorder),
  );
  BoxDecoration _stockFace({
    bool filled = false,
    bool compact = false,
    bool cancel = false,
    bool back = false,
  }) {
    const fade = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [BaseColor.white, Color(0xFFFAF1DF)],
    );
    const subdued = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFFFCF9F3), Color(0xFFF2EBE0)],
    );
    return BoxDecoration(
      borderRadius: BorderRadius.circular(
        compact
            ? 10
            : back
            ? 11
            : 13,
      ),
      color: filled
          ? BaseColor.chartActiveBar
          : compact
          ? const Color(0xFFFCF9F3)
          : null,
      border: Border.all(
        color: filled
            ? BaseColor.tetGoldButtonBorder
            : cancel
            ? const Color(0xFFDDD2C0)
            : const Color(0xFFEBDBB7),
        width: filled ? .75 : 1,
      ),
      gradient: filled || compact
          ? null
          : cancel
          ? subdued
          : fade,
      boxShadow: [
        if (filled)
          BoxShadow(
            color: const Color(0x38650A19),
            blurRadius: compact ? 4 : 6,
            offset: Offset(0, compact ? 3 : 5),
          ),
        if (back)
          const BoxShadow(
            color: Color(0x148A662A),
            blurRadius: 3,
            offset: Offset(0, 2),
          ),
      ],
    );
  }

  BoxDecoration _danger() => BoxDecoration(
    color: BaseColor.tetSoftRedBg,
    borderRadius: BorderRadius.circular(14),
    border: Border.all(color: const Color(0xFFFECACA)),
  );
  BoxDecoration _cream() => BoxDecoration(
    color: BaseColor.tetCreamSurface,
    borderRadius: BorderRadius.circular(14),
    border: Border.all(color: BaseColor.tetGoldTileBorder),
  );
  BoxDecoration _primary(double height) => BoxDecoration(
    borderRadius: BorderRadius.circular(
      height == BaseButtonSize.compact ? 12 : 14,
    ),
    border: Border.all(color: BaseColor.tetGoldButtonBorder, width: 0.75),
    color: BaseColor.chartActiveBar,
    boxShadow: this == flatPrimary
        ? null
        : const [
            BoxShadow(
              color: BaseColor.tetFabShadow,
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
  );
  BoxDecoration _batch(bool selected) => BoxDecoration(
    borderRadius: BorderRadius.circular(14),
    color: selected ? BaseColor.chartActiveBar : BaseColor.tetCreamSurface,
    border: Border.all(
      color: selected
          ? BaseColor.tetGoldButtonBorder
          : BaseColor.tetGoldTileBorder,
    ),
  );
  BoxDecoration _scan() => BoxDecoration(
    shape: BoxShape.circle,
    border: Border.all(color: BaseColor.tetGoldFabBorder, width: 2),
    color: BaseColor.chartActiveBar,
  );
  BoxDecoration _nav() =>
      BoxDecoration(borderRadius: BorderRadius.circular(18));
  BoxDecoration _reconcile() => BoxDecoration(
    borderRadius: BorderRadius.circular(10),
    border: Border.all(color: BaseColor.tetGoldButtonBorder, width: 0.75),
    color: BaseColor.chartActiveBar,
  );
  BoxDecoration _bell() => BoxDecoration(
    color: BaseColor.tetGlassOverlay,
    borderRadius: BorderRadius.circular(19),
    border: Border.all(color: BaseColor.tetGlassBorder),
  );
}

enum _ActionKind { text, outlined, filled, icon, tonalIcon, tonal }

enum BaseButtonRole {
  scanIcon(_ActionKind.icon),
  managerScanIcon(_ActionKind.icon),
  mutedIcon(_ActionKind.icon),
  text(_ActionKind.text),
  link(_ActionKind.text),
  retry(_ActionKind.outlined),
  outlined(_ActionKind.outlined),
  filled(_ActionKind.filled),
  icon(_ActionKind.icon),
  tonalIcon(_ActionKind.tonalIcon),
  tonal(_ActionKind.tonal),
  shift(_ActionKind.outlined),
  period(_ActionKind.filled),
  exportReport(_ActionKind.tonal),
  report(_ActionKind.tonal),
  catalog(_ActionKind.tonal),
  destructive(_ActionKind.text),
  dashboard(_ActionKind.filled),
  back(_ActionKind.tonalIcon),
  segment(_ActionKind.text);

  const BaseButtonRole(this._kind);
  final _ActionKind _kind;
  ButtonStyle? style(BuildContext context, bool selected) => switch (this) {
    retry => OutlinedButton.styleFrom(
      foregroundColor: BaseColor.tetBurgundy,
      side: const BorderSide(color: BaseColor.tetGoldBorder),
    ),
    link => TextButton.styleFrom(
      foregroundColor: BaseColor.tetBurgundy,
      padding: EdgeInsets.zero,
      alignment: Alignment.centerRight,
      minimumSize: const Size.square(BaseButtonSize.icon),
    ),
    shift => _shift(selected),
    period => _period(selected),
    exportReport => _exportReport(),
    report => _report(),
    catalog => _catalog(),
    destructive => _destructive(context),
    dashboard => _dashboard(),
    back => _back(),
    segment => _segment(selected),
    scanIcon => _iconStyle(BaseColor.primary),
    managerScanIcon => _iconStyle(BaseColor.tetCrimsonText),
    mutedIcon => _iconStyle(BaseColor.tetMuted),
    _ => null,
  };
  ButtonStyle _shift(bool selected) => OutlinedButton.styleFrom(
    minimumSize: const Size(0, BaseButtonSize.secondary),
    padding: const EdgeInsets.all(BaseSpacing.space4),
    backgroundColor: selected ? BaseColor.lavender : BaseColor.surface,
    foregroundColor: selected ? BaseColor.primary : BaseColor.ink,
    side: BorderSide(color: selected ? BaseColor.primary : BaseColor.outline),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(BaseSize.radius12),
    ),
  ).copyWith(overlayColor: BaseButtonFeedback.focusOnly);
  ButtonStyle _period(bool selected) => FilledButton.styleFrom(
    padding: EdgeInsets.zero,
    minimumSize: const Size(0, BaseButtonSize.secondary),
    backgroundColor: selected ? BaseColor.chartActiveBar : BaseColor.lavender,
    foregroundColor: selected ? BaseColor.white : BaseColor.primary,
  ).copyWith(overlayColor: BaseButtonFeedback.focusOnly);
  ButtonStyle _exportReport() => FilledButton.styleFrom(
    backgroundColor: BaseColor.lime,
    foregroundColor: BaseColor.deepPurple,
  ).copyWith(overlayColor: BaseButtonFeedback.focusOnly);
  ButtonStyle _report() => FilledButton.styleFrom(
    backgroundColor: BaseColor.lavender,
    foregroundColor: BaseColor.deepPurple,
  ).copyWith(overlayColor: BaseButtonFeedback.focusOnly);
  ButtonStyle _catalog() => FilledButton.styleFrom(
    backgroundColor: BaseColor.lavender,
    foregroundColor: BaseColor.primary,
  ).copyWith(overlayColor: BaseButtonFeedback.focusOnly);
  ButtonStyle _destructive(BuildContext context) => TextButton.styleFrom(
    foregroundColor: Theme.of(context).colorScheme.error,
  ).copyWith(overlayColor: BaseButtonFeedback.focusOnly);
  ButtonStyle _dashboard() => FilledButton.styleFrom(
    backgroundColor: BaseColor.white,
    foregroundColor: BaseColor.deepPurple,
    minimumSize: const Size(0, BaseButtonSize.secondary),
    padding: const EdgeInsets.symmetric(
      horizontal: BaseSpacing.space10,
      vertical: BaseSpacing.space6,
    ),
  ).copyWith(overlayColor: BaseButtonFeedback.focusOnly);
  ButtonStyle _back() => IconButton.styleFrom(
    backgroundColor: BaseColor.paleLavender,
    foregroundColor: BaseColor.ink,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(BaseSize.radius13),
    ),
  ).copyWith(overlayColor: BaseButtonFeedback.focusOnly);
  ButtonStyle _iconStyle(Color color) => ButtonStyle(
    foregroundColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.disabled) ? null : color,
    ),
    overlayColor: BaseButtonFeedback.focusOnly,
  );
  ButtonStyle _segment(bool selected) => TextButton.styleFrom(
    foregroundColor: selected ? BaseColor.white : BaseColor.deepPurple,
    backgroundColor: selected
        ? BaseColor.chartActiveBar
        : BaseColor.transparent,
    padding: const EdgeInsets.symmetric(
      horizontal: BaseSpacing.space4,
      vertical: BaseSpacing.space10,
    ),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(BaseSize.radius13),
    ),
  ).copyWith(overlayColor: BaseButtonFeedback.focusOnly);
}
