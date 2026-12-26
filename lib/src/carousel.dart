import 'dart:async';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'button.dart';
import 'curves.dart';
import 'glyph.dart';
import 'press.dart';
import 'theme.dart';

/// Slides that you swipe through, with keys and dots below them.
///
/// ```dart
/// SquishCarousel(
///   height: 220,
///   children: [
///     for (final tip in tips) SquishCard(child: Text(tip)),
///   ],
/// )
/// ```
class SquishCarousel extends StatefulWidget {
  /// Creates the slides, as wide as they can be.
  const SquishCarousel({
    super.key,
    required this.height,
    this.inView = 1,
    this.gap = 16,
    this.start = 0,
    this.onChanged,
    this.controls = true,
    this.semanticLabel,
    required this.children,
  }) : assert(inView >= 1);

  /// The height of the slides.
  final double height;

  /// How many slides you see at once. With 1.2 the next one peeks in.
  final double inView;

  /// The space between slides.
  final double gap;

  /// The index of the slide to start with.
  final int start;

  /// Called with the index of the new slide.
  final ValueChanged<int>? onChanged;

  /// Whether there are keys and dots below the slides.
  final bool controls;

  /// What a screen reader calls the slides.
  final String? semanticLabel;

  /// The slides.
  final List<Widget> children;

  @override
  State<SquishCarousel> createState() => _SquishCarouselState();
}

class _SquishCarouselState extends State<SquishCarousel> {
  static const _curve = Cubic(0.34, 1.15, 0.64, 1);

  late PageController _pages;
  late int _now;

  /// The last slide that can be the first one in view.
  int get _last => (widget.children.length - widget.inView.floor()).clamp(
    0,
    widget.children.length,
  );

  @override
  void initState() {
    super.initState();
    _now = widget.start.clamp(0, _last);
    _pages = _controller();
  }

  @override
  void didUpdateWidget(SquishCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_now > _last) _now = _last;
    if (widget.inView != oldWidget.inView) {
      final old = _pages;
      _pages = _controller();
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
  }

  PageController _controller() =>
      PageController(initialPage: _now, viewportFraction: 1 / widget.inView);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int to) {
    if (to < 0 || to > _last) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _pages.jumpToPage(to);
    } else {
      unawaited(
        _pages.animateToPage(
          to,
          duration: const Duration(milliseconds: 420),
          curve: _curve,
        ),
      );
    }
  }

  void _onPage(int page) {
    final now = page.clamp(0, _last);
    if (now == _now) return;
    setState(() => _now = now);
    widget.onChanged?.call(now);
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final ltr = Directionality.of(context) == TextDirection.ltr;
    final step = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowLeft => ltr ? -1 : 1,
      LogicalKeyboardKey.arrowRight => ltr ? 1 : -1,
      _ => 0,
    };
    if (step == 0) return KeyEventResult.ignored;
    _go(_now + step);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final words = theme.words;
    final count = widget.children.length;
    final half = widget.gap / 2;

    final slides = SizedBox(
      height: widget.height,
      child: LayoutBuilder(
        builder: (context, box) => ClipRect(
          child: OverflowBox(
            // The space at both ends is outside.
            maxWidth: box.maxWidth + widget.gap,
            child: ScrollConfiguration(
              behavior: ScrollConfiguration.of(context).copyWith(
                scrollbars: false,
                overscroll: false,
                dragDevices: PointerDeviceKind.values.toSet(),
              ),
              child: PageView(
                key: ValueKey(widget.inView),
                controller: _pages,
                padEnds: false,
                onPageChanged: _onPage,
                children: [
                  for (final (i, child) in widget.children.indexed)
                    Semantics(
                      container: true,
                      label: '${words.slide} ${i + 1} ${words.outOf} $count',
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: half),
                        child: child,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: widget.semanticLabel,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 16,
        children: [
          slides,
          if (widget.controls && _last > 0)
            Focus(
              canRequestFocus: false,
              skipTraversal: true,
              onKeyEvent: _onKey,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 12,
                children: [
                  _arrow(_now - 1, words.previous, back: true),
                  Flexible(child: _dots(theme)),
                  _arrow(_now + 1, words.next, back: false),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _arrow(int to, String label, {required bool back}) =>
      SquishButton.icon(
        variant: SquishButtonVariant.outline,
        onPressed: to < 0 || to > _last ? null : () => _go(to),
        semanticLabel: label,
        icon: RotatedBox(
          quarterTurns:
              back == (Directionality.of(context) == TextDirection.ltr) ? 1 : 3,
          child: const GlyphIcon(Glyph.chevron, stroke: 3.25),
        ),
      );

  Widget _dots(SquishThemeData theme) {
    final colors = theme.colors;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Wrap(
      alignment: WrapAlignment.center,
      children: [
        for (var i = 0; i <= _last; i++)
          PressDetector(
            onPressed: () => _go(i),
            button: true,
            selected: i == _now,
            semanticLabel: '${theme.words.slide} ${i + 1}',
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 12),
            builder: (context, state) => AnimatedContainer(
              width: i == _now ? 32 : 12,
              height: 12,
              curve: SquishCurves.squish,
              duration: Duration(milliseconds: still ? 0 : 300),
              decoration: ShapeDecoration(
                shape: StadiumBorder(
                  side: state.focused
                      ? BorderSide(width: 3, color: colors.ring)
                      : BorderSide.none,
                ),
                color: i == _now
                    ? colors.primary.color
                    : state.hovered
                    ? colors.mutedForeground
                    : colors.off,
              ),
            ),
          ),
      ],
    );
  }
}
