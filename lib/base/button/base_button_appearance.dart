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
  batch,
  scan,
  nav,
  reconcile,
  bell,
  back,
  dashboardNav;

  Color foreground(bool selected) => switch (this) {
    bell || scan => BaseColor.white,
    primary || catalogPrimary || reconcile => BaseColor.tetWarmWhite,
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
  static const primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      BaseColor.tetButtonStart,
      BaseColor.tetButtonMid,
      BaseColor.tetButtonEnd,
    ],
    stops: [0.0, 0.55, 1.0],
  );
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
      color: filled ? null : BaseColor.tetWarmWhite,
      gradient: filled
          ? primaryGradient
          : outlinedAction || iconOnly
          ? creamGradient
          : null,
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
    color: selected ? null : BaseColor.tetTabSurface,
    border: Border.all(
      color: selected ? BaseColor.tetGoldButtonBorder : BaseColor.tetTabBorder,
      width: selected ? 0.75 : 1,
    ),
    gradient: selected ? primaryGradient : null,
  );
  BoxDecoration? decoration(bool selected, double height) => switch (this) {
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
    primary => _primary(height),
    batch => _batch(selected),
    scan => _scan(),
    nav => _nav(),
    reconcile => _reconcile(),
    bell => _bell(),
  };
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
    gradient: primaryGradient,
    boxShadow: const [
      BoxShadow(
        color: BaseColor.tetFabShadow,
        blurRadius: 10,
        offset: Offset(0, 4),
      ),
    ],
  );
  BoxDecoration _batch(bool selected) => BoxDecoration(
    borderRadius: BorderRadius.circular(14),
    color: selected ? null : BaseColor.tetCreamSurface,
    gradient: selected ? primaryGradient : null,
    border: Border.all(
      color: selected
          ? BaseColor.tetGoldButtonBorder
          : BaseColor.tetGoldTileBorder,
    ),
  );
  BoxDecoration _scan() => BoxDecoration(
    shape: BoxShape.circle,
    border: Border.all(color: BaseColor.tetGoldFabBorder, width: 2),
    gradient: primaryGradient,
  );
  BoxDecoration _nav() =>
      BoxDecoration(borderRadius: BorderRadius.circular(18));
  BoxDecoration _reconcile() => BoxDecoration(
    borderRadius: BorderRadius.circular(10),
    border: Border.all(color: BaseColor.tetGoldButtonBorder, width: 0.75),
    gradient: primaryGradient,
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
    backgroundColor: selected ? BaseColor.primary : BaseColor.lavender,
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
    backgroundColor: selected ? BaseColor.primary : BaseColor.transparent,
    padding: const EdgeInsets.symmetric(
      horizontal: BaseSpacing.space4,
      vertical: BaseSpacing.space10,
    ),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(BaseSize.radius13),
    ),
  ).copyWith(overlayColor: BaseButtonFeedback.focusOnly);
}
