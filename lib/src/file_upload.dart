import 'package:flutter/widgets.dart';

import 'button.dart';
import 'glyph.dart';
import 'pop_in.dart';
import 'press.dart';
import 'progress.dart';
import 'surface.dart';
import 'theme.dart';

/// A big key to pick files with.
///
/// Flutter cannot open the files of a phone by itself, so pick them with a
/// package such as `file_picker` in [onPressed]. Show what was picked with a
/// [SquishFileItem] for each file.
///
/// ```dart
/// SquishFileUpload(
///   title: 'Add your recipes',
///   description: 'Photos or PDFs, up to 5 MB each',
///   onPressed: pickFiles,
/// )
/// ```
class SquishFileUpload extends StatelessWidget {
  /// Creates the key. It is disabled when [onPressed] is null.
  const SquishFileUpload({
    super.key,
    required this.onPressed,
    required this.title,
    this.description,
    this.error,
    this.icon,
    this.over = false,
  });

  /// Called to pick files.
  final VoidCallback? onPressed;

  /// What to add, such as "Add your recipes".
  final String title;

  /// Which files fit.
  final String? description;

  /// What went wrong. Shown instead of [description], and turns it red.
  final String? error;

  /// In the circle, usually an [Icon]. A cloud by default.
  final Widget? icon;

  /// Whether a file is held above it, if your app can receive dropped files. It
  /// then goes halfway down.
  final bool over;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final radius = theme.radius * 1.3;
    final line = error != null
        ? colors.destructive
        : (over ? colors.primary : null);

    return PressDetector(
      onPressed: onPressed,
      latched: over,
      button: true,
      builder: (context, state) => SquishSurface(
        color: state.hovered || over ? colors.muted : colors.card,
        borderColor: line?.color ?? colors.input,
        edgeColor: line?.edge ?? colors.input,
        radius: radius,
        depth: theme.depth,
        press: state.press,
        squash: still ? null : state.squash,
        focusColor: state.focused ? colors.ring : null,
        child: CustomPaint(
          painter: _DashPainter(line?.color ?? colors.border, radius - 9),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 34),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedSlide(
                  offset: Offset(0, over ? -0.12 : 0),
                  duration: still
                      ? Duration.zero
                      : const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  child: Container(
                    width: 64,
                    height: 64,
                    margin: const EdgeInsets.only(bottom: 12),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: colors.primary.color,
                    ),
                    child: IconTheme.merge(
                      data: IconThemeData(
                        color: colors.primary.foreground,
                        size: 34,
                      ),
                      child: icon ?? const GlyphIcon(Glyph.upload),
                    ),
                  ),
                ),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: theme.text(
                    size: 18,
                    lineHeight: 26,
                    weight: FontWeight.w800,
                  ),
                ),
                if (error ?? description case final text?)
                  Semantics(
                    liveRegion: error != null,
                    child: Text(
                      text,
                      textAlign: TextAlign.center,
                      style: theme.text(
                        color: error == null
                            ? colors.mutedForeground
                            : colors.destructiveText,
                        weight: error == null
                            ? FontWeight.w500
                            : FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A dashed line, just inside the outline.
class _DashPainter extends CustomPainter {
  const _DashPainter(this.color, this.radius);

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final box = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(10),
      Radius.circular(radius < 0 ? 0 : radius),
    );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    for (final line in (Path()..addRRect(box)).computeMetrics()) {
      // Whole dashes, so the end meets the start.
      final step = line.length / (line.length / 13).round();
      for (var at = 0.0; at < line.length - 1; at += step) {
        canvas.drawPath(line.extractPath(at, at + step * 0.45), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) =>
      old.color != color || old.radius != radius;
}

/// One file, with its upload and what went wrong.
///
/// ```dart
/// SquishFileItem(
///   name: 'pie.jpg',
///   bytes: 1200000,
///   image: FileImage(photo),
///   progress: sent / total,
///   onRemove: cancel,
/// )
/// ```
class SquishFileItem extends StatelessWidget {
  /// Creates a file.
  const SquishFileItem({
    super.key,
    required this.name,
    this.bytes,
    this.image,
    this.icon,
    this.progress,
    this.error,
    this.onRemove,
  });

  /// The name of the file.
  final String name;

  /// How big it is.
  final int? bytes;

  /// A preview, when it is a picture.
  final ImageProvider? image;

  /// Instead of a preview, usually an [Icon]. A sheet of paper by default.
  final Widget? icon;

  /// From 0 to 1. Leave it out before and after the upload.
  final double? progress;

  /// What went wrong. It turns the file red.
  final String? error;

  /// Adds a cross to remove the file, or to stop the upload.
  final VoidCallback? onRemove;

  /// Writes a size, such as "1.2 MB".
  static String size(int bytes) {
    if (bytes < 1000) return '$bytes B';
    var amount = bytes / 1000;
    var unit = 0;
    while (amount >= 1000 && unit < 3) {
      amount /= 1000;
      unit++;
    }
    final short = unit > 0 && amount < 10
        ? amount.toStringAsFixed(1)
        : amount.toStringAsFixed(0);
    return '$short ${const ['KB', 'MB', 'GB', 'TB'][unit]}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final failed = error != null;
    final uploading = !failed && progress != null && progress! < 1;
    final below = error ?? (bytes == null ? null : size(bytes!));

    final picture = Container(
      width: 56,
      height: 56,
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: failed ? colors.destructive.color : colors.secondary.color,
        borderRadius: BorderRadius.circular(theme.radius * 0.65),
      ),
      child: IconTheme.merge(
        data: IconThemeData(
          color: failed
              ? colors.destructive.foreground
              : colors.secondary.foreground,
          size: 28,
        ),
        child: failed
            ? const GlyphIcon(Glyph.alert, stroke: 3.5)
            : image == null
            ? icon ?? const GlyphIcon(Glyph.file, stroke: 2.5)
            : Opacity(
                opacity: uploading ? 0.4 : 1,
                child: Image(
                  image: image!,
                  width: 56,
                  height: 56,
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                ),
              ),
      ),
    );

    return PopIn(
      trigger: null,
      atFirst: true,
      from: 0.9,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(theme.radius),
          border: Border.all(
            width: 2,
            color: failed ? colors.destructive.color : colors.border,
          ),
        ),
        child: Row(
          spacing: 14,
          children: [
            ExcludeSemantics(child: picture),
            Expanded(
              child: MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.text(
                        lineHeight: 22,
                        weight: FontWeight.w700,
                      ),
                    ),
                    if (uploading)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: SquishProgress(value: progress),
                      )
                    else if (below != null)
                      Text(
                        below,
                        style: theme.text(
                          size: 14,
                          lineHeight: 21,
                          color: failed
                              ? colors.destructiveText
                              : colors.mutedForeground,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (onRemove != null)
              SquishButton.icon(
                onPressed: onRemove,
                variant: SquishButtonVariant.ghost,
                size: SquishButtonSize.small,
                icon: const GlyphIcon(Glyph.close),
                semanticLabel: '${theme.words.remove} $name',
              ),
          ],
        ),
      ),
    );
  }
}
