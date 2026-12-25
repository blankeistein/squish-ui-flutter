import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'colors.dart';
import 'theme.dart';

/// The size of a [SquishAvatar].
enum SquishAvatarSize {
  /// 32 pixels.
  small(32, 12, 10, 2),

  /// 48 pixels.
  medium(48, 16, 14, 3),

  /// 64 pixels.
  large(64, 20, 18, 3);

  const SquishAvatarSize(this._size, this._text, this._dot, this._gap);

  final double _size;
  final double _text;
  final double _dot;
  final double _gap;
}

/// A round picture of someone. Until it has loaded, or when there is none, you
/// see their initials.
///
/// ```dart
/// SquishAvatar(name: 'Ada Lovelace', image: NetworkImage(url))
/// ```
class SquishAvatar extends StatelessWidget {
  /// Creates an avatar of [name].
  const SquishAvatar({
    super.key,
    required this.name,
    this.image,
    this.icon,
    this.size = SquishAvatarSize.medium,
    this.fill,
    this.status,
    this.semanticLabel,
  });

  /// Who it is. A screen reader says this, and the initials come from it.
  final String name;

  /// The picture.
  final ImageProvider? image;

  /// Shown instead of the initials, usually an [Icon].
  final Widget? icon;

  /// The size.
  final SquishAvatarSize size;

  /// The colours behind the initials.
  final SquishFill? fill;

  /// A dot in the corner in this colour, for example the success colour for
  /// someone who is online. Say what it means in [semanticLabel].
  final Color? status;

  /// What a screen reader says instead of the [name].
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: semanticLabel ?? name,
    child: ExcludeSemantics(
      child: SizedBox.square(
        dimension: size._size,
        child: Stack(
          clipBehavior: Clip.none,
          fit: StackFit.expand,
          children: [
            _Cut(cut: status == null ? null : _dot, child: _face(context)),
            if (status case final status?)
              CustomPaint(
                painter: _DotPainter(status, _dot, Directionality.of(context)),
              ),
          ],
        ),
      ),
    ),
  );

  /// The dot in the corner, from left to right.
  _Hole get _dot {
    final centre = size._size - size._dot / 2 + (size._size < 64 ? 2 : 0);
    return (
      centre: Offset(centre, centre),
      radius: size._dot / 2,
      gap: size._gap,
    );
  }

  Widget _face(BuildContext context) {
    final initials = _Fallback(
      fill: fill,
      size: size,
      child: icon ?? Text(_initials(name)),
    );
    final image = this.image;
    if (image == null) return ClipOval(child: initials);
    return ClipOval(
      child: Image(
        image: image,
        fit: BoxFit.cover,
        excludeFromSemantics: true,
        gaplessPlayback: true,
        frameBuilder: (_, child, frame, _) => frame == null ? initials : child,
        errorBuilder: (_, _, _) => initials,
      ),
    );
  }

  /// The first letters of the first and the last word.
  static String _initials(String name) {
    final words = name.trim().split(RegExp(r'\s+'));
    if (words.first.isEmpty) return '';
    return [
      words.first,
      if (words.length > 1) words.last,
    ].map((word) => word.characters.first.toUpperCase()).join();
  }
}

/// Several [SquishAvatar]s that overlap. When there are more than [max], the last
/// one says how many.
class SquishAvatarGroup extends StatelessWidget {
  /// Creates a group. Give all avatars the same size.
  const SquishAvatarGroup({
    super.key,
    required this.avatars,
    this.max,
    this.semanticLabel,
  }) : assert(max == null || max > 0);

  /// Who is in it.
  final List<SquishAvatar> avatars;

  /// The most avatars to show, not counting the number at the end.
  final int? max;

  /// What a screen reader calls the group.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    if (avatars.isEmpty) return const SizedBox.shrink();
    final size = avatars.first.size;
    final shown = math.min(max ?? avatars.length, avatars.length);
    final rest = avatars.length - shown;
    final faces = [
      ...avatars.take(shown),
      if (rest > 0)
        ClipOval(
          child: SizedBox.square(
            dimension: size._size,
            child: _Fallback(size: size, child: Text('+$rest')),
          ),
        ),
    ];
    final step = size._size * 0.8;

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: semanticLabel,
      child: SizedBox(
        width: step * (faces.length - 1) + size._size,
        height: size._size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            for (final (i, face) in faces.indexed)
              PositionedDirectional(
                start: i * step,
                child: _Cut(
                  cut: i == faces.length - 1
                      ? null
                      : (
                          centre: Offset(step + size._size / 2, size._size / 2),
                          radius: size._size / 2,
                          gap: size._gap,
                        ),
                  child: face,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Fallback extends StatelessWidget {
  const _Fallback({this.fill, required this.size, required this.child});

  final SquishFill? fill;
  final SquishAvatarSize size;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final fill = this.fill ?? theme.colors.secondary;
    return ColoredBox(
      color: fill.color,
      child: Center(
        child: MediaQuery.withNoTextScaling(
          child: IconTheme.merge(
            data: IconThemeData(color: fill.foreground, size: size._size / 2),
            child: DefaultTextStyle(
              style: theme.text(
                size: size._text,
                weight: FontWeight.w800,
                color: fill.foreground,
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// A round hole, measured from the start of the text direction.
typedef _Hole = ({Offset centre, double radius, double gap});

/// Leaves out a circle and a small gap around it, so it looks right on any
/// background.
class _Cut extends StatelessWidget {
  const _Cut({required this.cut, required this.child});

  final _Hole? cut;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cut = this.cut;
    if (cut == null) return child;
    return ClipPath(
      clipper: _CutClipper(cut, Directionality.of(context)),
      child: child,
    );
  }
}

Offset _place(_Hole hole, Size size, TextDirection direction) =>
    direction == TextDirection.ltr
    ? hole.centre
    : Offset(size.width - hole.centre.dx, hole.centre.dy);

class _CutClipper extends CustomClipper<Path> {
  const _CutClipper(this.hole, this.direction);

  final _Hole hole;
  final TextDirection direction;

  @override
  Path getClip(Size size) => Path()
    ..fillType = PathFillType.evenOdd
    // Larger than the avatar, for the dot of a status.
    ..addRect((Offset.zero & size).inflate(size.width))
    ..addOval(
      Rect.fromCircle(
        center: _place(hole, size, direction),
        radius: hole.radius + hole.gap,
      ),
    );

  @override
  bool shouldReclip(_CutClipper old) =>
      old.hole != hole || old.direction != direction;
}

class _DotPainter extends CustomPainter {
  const _DotPainter(this.color, this.hole, this.direction);

  final Color color;
  final _Hole hole;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawCircle(
    _place(hole, size, direction),
    hole.radius,
    Paint()..color = color,
  );

  @override
  bool shouldRepaint(_DotPainter old) =>
      old.color != color || old.hole != hole || old.direction != direction;
}
