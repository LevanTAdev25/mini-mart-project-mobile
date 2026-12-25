import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:mini_mart_flutter/base/responsive/base_content.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/src/string_icon.dart';

/// Home page shell: a Tet hero that scrolls with its first card.
class BaseHeroPage extends StatefulWidget {
  const BaseHeroPage({
    super.key,
    required this.header,
    required this.lead,
    required this.children,
    required this.onRefresh,
  });

  static const backdropKey = ValueKey('hero-backdrop');

  /// Hero height below the status bar.
  static const heroHeight = 194.0;

  /// Scroll distance over which the greeting fades away.
  static const greetingFade = 40.0;

  /// Scroll distance at which the first card reaches the status bar.
  static const cardReachesStatus = 68.0;

  /// Greeting row, painted on the hero.
  final Widget header;

  /// The card that overlaps the bottom of the hero.
  final Widget lead;
  final List<Widget> children;
  final RefreshCallback onRefresh;

  @override
  State<BaseHeroPage> createState() => _BaseHeroPageState();
}

class _BaseHeroPageState extends State<BaseHeroPage> {
  final _scroll = ScrollController();

  /// True once the white card is behind the status bar.
  bool _lightTop = false;

  double get _offset => _scroll.hasClients ? _scroll.offset : 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_trackCard);
  }

  void _trackCard() {
    final light = _offset >= BaseHeroPage.cardReachesStatus;
    if (light == _lightTop) return;
    setState(() => _lightTop = light);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: _overlayStyle.copyWith(
      statusBarColor: BaseColor.transparent,
      systemNavigationBarColor: BaseColor.transparent,
      systemNavigationBarDividerColor: BaseColor.transparent,
      systemNavigationBarIconBrightness: Brightness.dark,
      systemNavigationBarContrastEnforced: false,
    ),
    child: ColoredBox(color: BaseColor.tetCanvas, child: _body(context)),
  );

  /// White status icons over the hero, dark ones over light content.
  SystemUiOverlayStyle get _overlayStyle =>
      _lightTop ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light;

  Widget _body(BuildContext context) => ScrollConfiguration(
    behavior: ScrollConfiguration.of(context).copyWith(overscroll: false),
    child: RefreshIndicator(
      color: BaseColor.tetBurgundy,
      backgroundColor: BaseColor.white,
      edgeOffset: MediaQuery.paddingOf(context).top + BaseSpacing.space12,
      onRefresh: widget.onRefresh,
      child: SingleChildScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(
          parent: ClampingScrollPhysics(),
        ),
        padding: EdgeInsets.only(
          bottom: MediaQuery.paddingOf(context).bottom + BaseSpacing.space12,
        ),
        child: _column(context),
      ),
    ),
  );

  Widget _column(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: BaseSpacing.space12,
    children: [
      _top(MediaQuery.paddingOf(context).top),
      for (final child in widget.children) BaseContent(child: child),
    ],
  );

  Widget _top(double inset) => Stack(
    children: [
      Positioned(
        top: 0,
        left: 0,
        right: 0,
        height: inset + BaseHeroPage.heroHeight,
        child: _HeroBackdrop(inset, key: BaseHeroPage.backdropKey),
      ),
      ConstrainedBox(
        constraints: BoxConstraints(minHeight: inset + BaseHeroPage.heroHeight),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: inset + BaseSpacing.space8),
            _fadingHeader(),
            const SizedBox(height: BaseSpacing.space12),
            BaseContent(child: widget.lead),
          ],
        ),
      ),
    ],
  );

  Widget _fadingHeader() => AnimatedBuilder(
    animation: _scroll,
    builder: (context, child) => Opacity(
      opacity: 1 - (_offset / BaseHeroPage.greetingFade).clamp(0.0, 1.0),
      child: child,
    ),
    child: BaseContent(child: widget.header),
  );
}

class _HeroBackdrop extends StatelessWidget {
  const _HeroBackdrop(this.inset, {super.key});

  final double inset;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
    child: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment(-0.2, -1),
          end: Alignment(0.3, 1),
          colors: [
            BaseColor.tetHeroStart,
            BaseColor.tetHeroMid,
            BaseColor.tetHeroEnd,
          ],
          stops: [0.08, 0.5, 0.88],
        ),
      ),
      child: Stack(children: [..._glows(), _decoration()]),
    ),
  );

  List<Widget> _glows() => [
    Positioned(right: -90, top: -90, child: _glow(260, 0.08)),
    Positioned(right: -50, top: -50, child: _glow(180, 0.07)),
    Positioned(left: -60, bottom: -100, child: _glow(240, 0.08)),
  ];

  Widget _glow(double size, double opacity) => SizedBox.square(
    dimension: size,
    child: DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: BaseColor.white.withValues(alpha: opacity),
      ),
    ),
  );

  Widget _decoration() => Positioned(
    right: BaseSpacing.space8,
    top: inset - BaseSpacing.space12,
    child: SvgPicture.asset(
      StringIcon.managerDecoTet,
      width: 152,
      height: 95,
      excludeFromSemantics: true,
    ),
  );
}
