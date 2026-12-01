/// A transparent, "invisible" app bar with an iOS-style large-title
/// collapse and a gradient (or frosted-glass) scrim that hides the seam at
/// the status bar.
///
/// The entry point is [GhostAppBarScaffold].
library;

import 'dart:math' as math;
import 'dart:ui' show ImageFilter, lerpDouble;

// Flutter 3.47 deprecated this import in favour of `package:material_ui`.
// That package ships its *own* copy of `Theme`, so reading it from here would
// miss the `Theme` an app sets up with `package:flutter/material.dart` and
// silently lose dark-mode support. Stay on the framework import until the
// ecosystem has moved over.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// How the area behind the bar is painted.
enum GhostScrimStyle {
  /// A soft gradient from the scrim color to transparent. Cheapest option,
  /// works on every renderer.
  gradient,

  /// Frosted glass: content behind the bar is blurred and tinted with the
  /// scrim color (iOS style). Uses a `BackdropFilter`.
  blur,
}

/// A scaffold body with an "invisible" app bar:
///
/// * The bar has no background — users can't tell it's an app bar.
/// * Content scrolls behind it and dissolves into a soft gradient scrim
///   (or a frosted-glass blur, see [scrimStyle]) that also covers the status
///   bar, with no visible seam.
/// * A large title fades out as you scroll; a compact title fades into
///   the bar (WhatsApp / iOS large-title style).
///
/// Colors follow the ambient [Theme] unless you override them, so it works
/// in light and dark mode out of the box.
///
/// ```dart
/// GhostAppBarScaffold.children(
///   title: 'Chats',
///   children: [for (final c in contacts) ContactTile(c)],
/// )
/// ```
class GhostAppBarScaffold extends StatefulWidget {
  /// Text for both titles, for the common case.
  ///
  /// Optional: pass [largeTitle] and [compactTitle] instead to put arbitrary
  /// widgets in the bar. Whichever of those you supply overrides this.
  final String? title;

  /// Expanded header shown below the bar; scrolls away and fades out.
  ///
  /// Any widget — a title with a subtitle, an avatar row, a search field.
  /// Defaults to [title] rendered with [largeTitleStyle].
  final Widget? largeTitle;

  /// Content that fades into the bar once collapsed past [collapseOffset].
  ///
  /// Any widget. Defaults to [title] rendered with [compactTitleStyle].
  /// While hidden it ignores taps and is excluded from accessibility.
  final Widget? compactTitle;

  /// Style for the default large title. Ignored when [largeTitle] is set.
  ///
  /// Defaults to the theme's `headlineMedium`, bolded.
  final TextStyle? largeTitleStyle;

  /// Style for the default compact title. Ignored when [compactTitle] is set.
  ///
  /// Defaults to the theme's `titleMedium`.
  final TextStyle? compactTitleStyle;

  /// Widget at the start of the bar (e.g. avatar or back button).
  final Widget? leading;

  /// Widgets at the end of the bar (e.g. action buttons).
  final List<Widget> actions;

  /// Whether the compact title is centered in the bar (iOS style) instead of
  /// sitting after [leading].
  final bool centerTitle;

  /// A widget shown under the large title that sticks under the bar once it
  /// scrolls up to it — a search field, tabs, filter chips.
  ///
  /// Its [PreferredSizeWidget.preferredSize] height is used for layout.
  final PreferredSizeWidget? bottom;

  /// Called on pull-to-refresh. When null, pull-to-refresh is disabled.
  final RefreshCallback? onRefresh;

  /// Whether the bar slides away while scrolling down and comes back as soon
  /// as the user scrolls up.
  final bool hideOnScroll;

  /// How the area behind the bar is painted. Defaults to
  /// [GhostScrimStyle.gradient].
  final GhostScrimStyle scrimStyle;

  /// Blur strength for [GhostScrimStyle.blur]. Ignored otherwise.
  final double blurSigma;

  /// Scroll offset (px) after which the compact title is shown.
  final double collapseOffset;

  /// Scrim color the content dissolves into. Alpha is applied by the
  /// gradient.
  ///
  /// Defaults to the theme's [ThemeData.scaffoldBackgroundColor], which is
  /// what you want whenever the scroll view sits directly on the scaffold.
  final Color? scrimColor;

  /// Extra fade distance (px) below the bar for the scrim.
  final double scrimExtent;

  /// Height of the bar row (excluding status bar).
  final double barHeight;

  /// Horizontal padding for bar and large title.
  final double horizontalPadding;

  /// Bottom padding inside the scroll view (e.g. above a nav bar).
  final double bottomPadding;

  /// Slivers shown after the large title. Use [GhostAppBarScaffold.children]
  /// for boxes.
  final List<Widget> slivers;

  /// Optional external scroll controller. If null, one is created
  /// internally.
  final ScrollController? controller;

  /// Creates a ghost app bar around a list of [slivers].
  ///
  /// Supply [title] for a plain text bar, or [largeTitle] and [compactTitle]
  /// to build the bar out of your own widgets.
  const GhostAppBarScaffold({
    super.key,
    this.title,
    this.largeTitle,
    this.compactTitle,
    this.controller,
    this.largeTitleStyle,
    this.compactTitleStyle,
    this.leading,
    this.actions = const [],
    this.centerTitle = false,
    this.bottom,
    this.onRefresh,
    this.hideOnScroll = false,
    this.scrimStyle = GhostScrimStyle.gradient,
    this.blurSigma = 16,
    this.collapseOffset = 30,
    this.scrimColor,
    this.scrimExtent = 34,
    this.barHeight = 64,
    this.horizontalPadding = 20,
    this.bottomPadding = 120,
    required this.slivers,
  }) : assert(
          title != null || (largeTitle != null && compactTitle != null),
          'Provide a title, or both largeTitle and compactTitle.',
        );

  /// Convenience constructor for a plain list of box widgets.
  GhostAppBarScaffold.children({
    Key? key,
    String? title,
    Widget? largeTitle,
    Widget? compactTitle,
    ScrollController? controller,
    TextStyle? largeTitleStyle,
    TextStyle? compactTitleStyle,
    Widget? leading,
    List<Widget> actions = const [],
    bool centerTitle = false,
    PreferredSizeWidget? bottom,
    RefreshCallback? onRefresh,
    bool hideOnScroll = false,
    GhostScrimStyle scrimStyle = GhostScrimStyle.gradient,
    double blurSigma = 16,
    double collapseOffset = 30,
    Color? scrimColor,
    double scrimExtent = 34,
    double barHeight = 64,
    double horizontalPadding = 20,
    double bottomPadding = 120,
    required List<Widget> children,
  }) : this(
          key: key,
          title: title,
          largeTitle: largeTitle,
          compactTitle: compactTitle,
          controller: controller,
          largeTitleStyle: largeTitleStyle,
          compactTitleStyle: compactTitleStyle,
          leading: leading,
          actions: actions,
          centerTitle: centerTitle,
          bottom: bottom,
          onRefresh: onRefresh,
          hideOnScroll: hideOnScroll,
          scrimStyle: scrimStyle,
          blurSigma: blurSigma,
          collapseOffset: collapseOffset,
          scrimColor: scrimColor,
          scrimExtent: scrimExtent,
          barHeight: barHeight,
          horizontalPadding: horizontalPadding,
          bottomPadding: bottomPadding,
          slivers: [SliverList(delegate: SliverChildListDelegate(children))],
        );

  @override
  State<GhostAppBarScaffold> createState() => _GhostAppBarScaffoldState();
}

/// Gap between the bar and the large title.
const double _titleGap = 6;

/// How far past [GhostAppBarScaffold.collapseOffset] the large title keeps
/// fading, so it is fully gone just after the compact title appears.
const double _largeTitleFadeTail = 14;

/// Opacity of the scrim at the very top, and where it is mid-fade.
const double _scrimTopAlpha = 0.95;
const double _scrimMidAlpha = 0.77;

/// Tint over the blurred content in [GhostScrimStyle.blur].
const double _blurTintAlpha = 0.72;

/// How far (px) the user must scroll up before a hidden bar comes back.
const double _showAfterUpTravel = 24;

class _GhostAppBarScaffoldState extends State<GhostAppBarScaffold> {
  late ScrollController _scroll;
  ScrollController? _internal;
  bool _collapsed = false;
  bool _barVisible = true;
  double? _largeTitleHeight;
  double _lastOffset = 0;
  double _upTravel = 0;

  @override
  void initState() {
    super.initState();
    _scroll = widget.controller ?? (_internal = ScrollController());
    _scroll.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(GhostAppBarScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      _scroll.removeListener(_onScroll);
      _internal?.dispose();
      _internal = null;
      _scroll = widget.controller ?? (_internal = ScrollController());
      _scroll.addListener(_onScroll);
    }
    if (!widget.hideOnScroll && !_barVisible) _barVisible = true;
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _internal?.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final double offset = _scroll.offset;
    final bool collapsed = offset > widget.collapseOffset;

    bool visible = _barVisible;
    if (widget.hideOnScroll) {
      // Only hide once the large title (and any bottom) is out of the way.
      final double threshold = widget.collapseOffset +
          widget.barHeight +
          (widget.bottom?.preferredSize.height ?? 0);
      final double delta = offset - _lastOffset;
      if (offset <= threshold) {
        visible = true;
        _upTravel = 0;
      } else if (delta > 0) {
        visible = false;
        _upTravel = 0;
      } else if (delta < 0) {
        // Ignore the small jitter at the end of a drag: only bring the bar
        // back after a deliberate scroll up.
        _upTravel -= delta;
        if (_upTravel > _showAfterUpTravel) visible = true;
      }
    }
    _lastOffset = offset;

    if (collapsed != _collapsed || visible != _barVisible) {
      setState(() {
        _collapsed = collapsed;
        _barVisible = visible;
      });
    }
  }

  void _onLargeTitleSize(Size size) {
    if (size.height == _largeTitleHeight) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _largeTitleHeight = size.height);
    });
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final double statusBar = MediaQuery.paddingOf(context).top;
    final Color scrim = widget.scrimColor ?? theme.scaffoldBackgroundColor;
    final Color onScrim = theme.colorScheme.onSurface;
    final double bottomHeight = widget.bottom?.preferredSize.height ?? 0;

    final TextStyle largeStyle = widget.largeTitleStyle ??
        (theme.textTheme.headlineMedium ?? const TextStyle(fontSize: 30))
            .copyWith(fontWeight: FontWeight.w700, color: onScrim);
    final TextStyle compactStyle = widget.compactTitleStyle ??
        (theme.textTheme.titleMedium ?? const TextStyle(fontSize: 18))
            .copyWith(fontWeight: FontWeight.w600, color: onScrim);

    final Widget largeTitle =
        widget.largeTitle ?? Text(widget.title!, style: largeStyle);
    final Widget compactTitle =
        widget.compactTitle ?? Text(widget.title!, style: compactStyle);

    Widget scrollView = CustomScrollView(
      controller: _scroll,
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: EdgeInsets.only(top: widget.barHeight + _titleGap),
          sliver: SliverToBoxAdapter(
            // Large title — fades out with scroll offset.
            child: AnimatedBuilder(
              animation: _scroll,
              builder: (_, child) {
                final double offset = _scroll.hasClients ? _scroll.offset : 0;
                final double opacity =
                    (1 - offset / (widget.collapseOffset + _largeTitleFadeTail))
                        .clamp(0.0, 1.0);
                return Opacity(opacity: opacity, child: child);
              },
              child: _SizeReporter(
                onSize: _onLargeTitleSize,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(widget.horizontalPadding, 2,
                      widget.horizontalPadding, 16),
                  child: largeTitle,
                ),
              ),
            ),
          ),
        ),
        // Room for the bottom widget, which is drawn in the overlay so it can
        // stick under the bar.
        if (widget.bottom != null)
          SliverToBoxAdapter(child: SizedBox(height: bottomHeight)),
        ...widget.slivers,
        SliverToBoxAdapter(child: SizedBox(height: widget.bottomPadding)),
      ],
    );

    if (widget.onRefresh != null) {
      scrollView = RefreshIndicator(
        onRefresh: widget.onRefresh!,
        edgeOffset: widget.barHeight,
        child: scrollView,
      );
    }

    return Stack(
      children: [
        // ── Content — scrolls behind the invisible bar ──────────────────
        Positioned.fill(
          child: SafeArea(bottom: false, child: scrollView),
        ),

        // ── Overlay: scrim, bar and the sticky bottom ────────────────────
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: AnimatedBuilder(
            animation: _scroll,
            builder: (context, _) {
              final double offset = _scroll.hasClients ? _scroll.offset : 0;

              // Where the bottom widget sits, measured from below the status
              // bar: under the large title, until it reaches the bar.
              final double naturalTop = widget.barHeight +
                  _titleGap +
                  (_largeTitleHeight ?? 0) -
                  offset;
              final double bottomTop = math.max(widget.barHeight, naturalTop);

              // How much of the top the scrim must cover: the bar, plus the
              // part of the bottom widget that has slid up under it.
              final double covered = widget.barHeight +
                  bottomHeight -
                  (naturalTop - widget.barHeight).clamp(0.0, bottomHeight);

              final double scrimHeight =
                  statusBar + covered + widget.scrimExtent;
              final double overlayHeight = math.max(
                scrimHeight,
                statusBar + bottomTop + bottomHeight,
              );

              return AnimatedSlide(
                offset:
                    Offset(0, _barVisible ? 0 : -scrimHeight / overlayHeight),
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: SizedBox(
                  height: overlayHeight,
                  child: Stack(
                    children: [
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: scrimHeight,
                        child: IgnorePointer(
                          child: _Scrim(
                            style: widget.scrimStyle,
                            color: scrim,
                            solidHeight: statusBar + covered,
                            stuckFraction: bottomHeight == 0
                                ? 0
                                : (covered - widget.barHeight) / bottomHeight,
                            blurSigma: widget.blurSigma,
                          ),
                        ),
                      ),
                      Positioned(
                        top: statusBar,
                        left: 0,
                        right: 0,
                        height: widget.barHeight,
                        child: _bar(compactTitle),
                      ),
                      if (widget.bottom != null && _largeTitleHeight != null)
                        Positioned(
                          top: statusBar + bottomTop,
                          left: 0,
                          right: 0,
                          height: bottomHeight,
                          child: widget.bottom!,
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _bar(Widget compactTitle) {
    final Widget title = IgnorePointer(
      ignoring: !_collapsed,
      child: ExcludeSemantics(
        excluding: !_collapsed,
        child: AnimatedOpacity(
          opacity: _collapsed ? 1 : 0,
          duration: const Duration(milliseconds: 180),
          child: compactTitle,
        ),
      ),
    );

    final Widget? trailing = widget.actions.isEmpty
        ? null
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final action in widget.actions) ...[
                const SizedBox(width: 8),
                action,
              ],
            ],
          );

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: widget.horizontalPadding),
      child: widget.centerTitle
          ? NavigationToolbar(
              leading: widget.leading,
              middle: title,
              trailing: trailing,
              middleSpacing: 12,
            )
          : Row(
              children: [
                if (widget.leading != null) ...[
                  widget.leading!,
                  const SizedBox(width: 12),
                ],
                Expanded(child: title),
                if (trailing != null) trailing,
              ],
            ),
    );
  }
}

/// Paints the area behind the bar in the chosen [GhostScrimStyle].
class _Scrim extends StatelessWidget {
  const _Scrim({
    required this.style,
    required this.color,
    required this.solidHeight,
    required this.stuckFraction,
    required this.blurSigma,
  });

  final GhostScrimStyle style;
  final Color color;

  /// Height of the status bar plus everything the bar covers. Below it the
  /// scrim fades out.
  final double solidHeight;

  /// How much of the bottom widget has slid up under the bar, from 0 to 1.
  /// As it sticks, the gradient stays solid down to its lower edge so list
  /// rows don't show around it.
  final double stuckFraction;
  final double blurSigma;

  @override
  Widget build(BuildContext context) {
    switch (style) {
      case GhostScrimStyle.gradient:
        return LayoutBuilder(
          builder: (context, constraints) {
            final double t = stuckFraction.clamp(0.0, 1.0);
            final double solidStop = constraints.maxHeight == 0
                ? 1
                : (solidHeight / constraints.maxHeight).clamp(0.0, 1.0);
            final double midStop = lerpDouble(0.55, solidStop, t)!;
            final double midAlpha =
                lerpDouble(_scrimMidAlpha, _scrimTopAlpha, t)!;
            return DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    color.withValues(alpha: _scrimTopAlpha),
                    color.withValues(alpha: midAlpha),
                    color.withValues(alpha: 0.0),
                  ],
                  stops: [0.0, midStop, 1.0],
                ),
              ),
            );
          },
        );
      case GhostScrimStyle.blur:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: solidHeight,
              child: ClipRect(
                child: BackdropFilter(
                  filter:
                      ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
                  child: ColoredBox(
                    color: color.withValues(alpha: _blurTintAlpha),
                  ),
                ),
              ),
            ),
            // Soften the edge under the frosted area.
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      color.withValues(alpha: _blurTintAlpha * 0.5),
                      color.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
    }
  }
}

/// Reports its child's size after every layout.
class _SizeReporter extends SingleChildRenderObjectWidget {
  const _SizeReporter({required this.onSize, super.child});

  final ValueChanged<Size> onSize;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSizeReporter(onSize);

  @override
  void updateRenderObject(
      BuildContext context, _RenderSizeReporter renderObject) {
    renderObject.onSize = onSize;
  }
}

class _RenderSizeReporter extends RenderProxyBox {
  _RenderSizeReporter(this.onSize);

  ValueChanged<Size> onSize;

  @override
  void performLayout() {
    super.performLayout();
    onSize(size);
  }
}
