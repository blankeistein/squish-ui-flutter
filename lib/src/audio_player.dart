import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'button.dart';
import 'glyph.dart';
import 'pressable.dart';
import 'slider.dart';
import 'surface.dart';
import 'theme.dart';

/// The keys and the slider for a sound.
///
/// This package has no other packages in it, so it does not make the sound. Use
/// it with a package such as [just_audio](https://pub.dev/packages/just_audio),
/// and pass on what that says.
///
/// ```dart
/// SquishAudioPlayer(
///   title: 'Kitchen hop',
///   playing: playing,
///   position: position,
///   duration: duration,
///   onPlayingChanged: (play) => play ? player.play() : player.pause(),
///   onSeek: player.seek,
/// )
/// ```
class SquishAudioPlayer extends StatefulWidget {
  /// Creates a card with everything on it.
  const SquishAudioPlayer({
    super.key,
    this.title,
    this.description,
    this.cover,
    required this.playing,
    this.loading = false,
    required this.position,
    required this.duration,
    required this.onPlayingChanged,
    required this.onSeek,
    this.skip = const Duration(seconds: 10),
    this.speed = 1,
    this.speeds = const [1, 1.25, 1.5, 2],
    this.onSpeedChanged,
    this.repeat = false,
    this.onRepeatChanged,
    this.error,
  }) : _small = false;

  /// Creates a row with only what you need most.
  const SquishAudioPlayer.small({
    super.key,
    this.title,
    required this.playing,
    this.loading = false,
    required this.position,
    required this.duration,
    required this.onPlayingChanged,
    required this.onSeek,
    this.error,
  }) : _small = true,
       description = null,
       cover = null,
       skip = const Duration(seconds: 10),
       speed = 1,
       speeds = const [1],
       onSpeedChanged = null,
       repeat = false,
       onRepeatChanged = null;

  final bool _small;

  /// What it is called.
  final String? title;

  /// Such as who made it.
  final String? description;

  /// A picture, or notes when there is none.
  final Widget? cover;

  /// Whether you hear it now.
  final bool playing;

  /// Whether it still waits for the sound.
  final bool loading;

  /// How far it is.
  final Duration position;

  /// How long it is, or null while nobody knows.
  final Duration? duration;

  /// Called to play it, with true, or to pause it. Without it the key is
  /// disabled.
  final ValueChanged<bool>? onPlayingChanged;

  /// Called with the place to go to, once you let go of the slider.
  final ValueChanged<Duration>? onSeek;

  /// How far the two keys next to play jump.
  final Duration skip;

  /// How fast it plays. 1 is normal.
  final double speed;

  /// The speeds to go through.
  final List<double> speeds;

  /// Called with the next one of [speeds]. Without it there is no key for that.
  final ValueChanged<double>? onSpeedChanged;

  /// Whether it starts again at the end.
  final bool repeat;

  /// Called to turn [repeat] on or off. Without it there is no key for that.
  final ValueChanged<bool>? onRepeatChanged;

  /// What went wrong.
  final String? error;

  @override
  State<SquishAudioPlayer> createState() => _SquishAudioPlayerState();
}

class _SquishAudioPlayerState extends State<SquishAudioPlayer> {
  /// Where you drag to. The sound follows when you let go.
  Duration? _dragged;
  bool _dragging = false;

  Duration get _length => widget.duration ?? Duration.zero;
  bool get _known => _length > Duration.zero;

  @override
  void didUpdateWidget(SquishAudioPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    // It arrived.
    if (!_dragging && widget.position != oldWidget.position) _dragged = null;
  }

  Duration _within(Duration time) => Duration(
    microseconds: time.inMicroseconds.clamp(0, _length.inMicroseconds),
  );

  static String _clock(Duration time) {
    String two(int number) => '$number'.padLeft(2, '0');
    final seconds = two(time.inSeconds % 60);
    return time.inHours == 0
        ? '${time.inMinutes}:$seconds'
        : '${time.inHours}:${two(time.inMinutes % 60)}:$seconds';
  }

  static String _factor(double speed) =>
      '${speed == speed.roundToDouble() ? speed.round() : speed}×';

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    final words = theme.words;
    final small = widget._small;
    final shown = _dragged ?? _within(widget.position);
    final canSeek = _known && widget.onSeek != null;

    final slider = SquishSlider(
      semanticLabel: words.position,
      value: math.min(
        shown.inMilliseconds.toDouble(),
        _known ? _length.inMilliseconds.toDouble() : 1,
      ),
      max: math.max(1, _length.inMilliseconds.toDouble()),
      nudge: 5000,
      format: (value) =>
          '${_clock(Duration(milliseconds: value.round()))} / '
          '${_clock(_length)}',
      onChanged: canSeek
          ? (value) => setState(() {
              _dragging = true;
              _dragged = Duration(milliseconds: value.round());
            })
          : null,
      onChangeEnd: (value) {
        _dragging = false;
        widget.onSeek?.call(Duration(milliseconds: value.round()));
      },
    );
    final faded = theme
        .text(
          size: 14,
          lineHeight: 20,
          weight: FontWeight.w700,
          color: colors.mutedForeground,
        )
        .copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    // The slider says these to screen readers.
    Widget clock(Duration time) =>
        ExcludeSemantics(child: Text(_clock(time), style: faded));

    final play = _PlayKey(
      size: small ? 48 : 64,
      playing: widget.playing,
      loading: widget.loading,
      onPressed: widget.onPlayingChanged == null
          ? null
          : () => widget.onPlayingChanged!(!widget.playing),
    );
    Widget title(String text, double size) => Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.text(
        size: size,
        lineHeight: size * 1.4,
        weight: FontWeight.w800,
      ),
    );
    final error = widget.error == null
        ? null
        : Semantics(
            liveRegion: true,
            child: Text(
              widget.error!,
              style: faded.copyWith(color: colors.destructiveText),
            ),
          );

    Widget skip(bool forward) {
      final seconds = widget.skip.inSeconds;
      return SquishButton.icon(
        variant: SquishButtonVariant.secondary,
        onPressed: canSeek
            ? () => widget.onSeek!(
                _within(shown + widget.skip * (forward ? 1 : -1)),
              )
            : null,
        semanticLabel:
            '${forward ? words.forward : words.rewind} '
            '$seconds ${words.seconds}',
        // The arrow goes round the number of seconds.
        icon: ExcludeSemantics(
          child: Stack(
            alignment: Alignment.center,
            children: [
              GlyphIcon(
                forward ? Glyph.forward : Glyph.rewind,
                size: 32,
                stroke: 2,
              ),
              Text(
                '$seconds',
                textScaler: TextScaler.noScaling,
                style: theme.text(
                  size: 10,
                  lineHeight: 12,
                  weight: FontWeight.w900,
                  color: colors.secondary.foreground,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final contents = small
        ? Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 4,
            children: [
              Row(
                spacing: 16,
                children: [
                  play,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (widget.title case final text?) title(text, 16),
                        Row(
                          spacing: 12,
                          children: [
                            Expanded(child: slider),
                            clock(
                              widget.playing || shown > Duration.zero
                                  ? shown
                                  : _length,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              ?error,
            ],
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              Row(
                spacing: 16,
                children: [
                  ExcludeSemantics(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(theme.radius * 0.8),
                      child: Container(
                        width: 72,
                        height: 72,
                        color: colors.pop.color,
                        child: IconTheme.merge(
                          data: IconThemeData(
                            color: colors.pop.foreground,
                            size: 36,
                          ),
                          child:
                              widget.cover ??
                              const Center(child: GlyphIcon(Glyph.music)),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (widget.title case final text?) title(text, 18),
                        if (widget.description case final text?)
                          Text(
                            text,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: faded,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  slider,
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [clock(shown), clock(_length)],
                  ),
                ],
              ),
              ?error,
              // Like the keys of a real player, also from right to left. Smaller
              // when there is less room.
              Directionality(
                textDirection: TextDirection.ltr,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    spacing: 12,
                    children: [
                      SizedBox(
                        width: 60,
                        child: widget.onSpeedChanged == null
                            ? null
                            : _speed(words.speed),
                      ),
                      skip(false),
                      play,
                      skip(true),
                      SizedBox(
                        width: 60,
                        child: widget.onRepeatChanged == null
                            ? null
                            : _repeat(theme),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );

    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: SquishSurface(
        color: colors.card,
        borderColor: colors.border,
        edgeColor: colors.border,
        radius: theme.radius * 1.2,
        depth: theme.depth,
        child: Padding(
          padding: small
              ? const EdgeInsets.symmetric(horizontal: 16, vertical: 12)
              : const EdgeInsets.all(20),
          child: contents,
        ),
      ),
    );
  }

  Widget _speed(String label) {
    final speeds = widget.speeds;
    final now = _factor(widget.speed);
    return Semantics(
      container: true,
      button: true,
      label: '$label, $now',
      excludeSemantics: true,
      onTap: () => _nextSpeed(speeds),
      child: _PlainKey(
        onPressed: () => _nextSpeed(speeds),
        child: Text(now, maxLines: 1, softWrap: false),
      ),
    );
  }

  void _nextSpeed(List<double> speeds) => widget.onSpeedChanged!(
    speeds[(speeds.indexOf(widget.speed) + 1) % speeds.length],
  );

  Widget _repeat(SquishThemeData theme) {
    void toggle() => widget.onRepeatChanged!(!widget.repeat);
    return Semantics(
      container: true,
      button: true,
      toggled: widget.repeat,
      label: theme.words.repeat,
      excludeSemantics: true,
      onTap: toggle,
      child: _PlainKey(
        onPressed: toggle,
        child: GlyphIcon(
          Glyph.repeat,
          color: widget.repeat
              ? theme.colors.primaryText
              : theme.colors.mutedForeground,
          stroke: widget.repeat ? 3.5 : 2.75,
        ),
      ),
    );
  }
}

/// A key without a face, for what matters less.
class _PlainKey extends StatelessWidget {
  const _PlainKey({required this.onPressed, required this.child});

  final VoidCallback onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final colors = theme.colors;
    return SquishPressable(
      onPressed: onPressed,
      color: colors.muted.withValues(alpha: 0),
      edgeColor: colors.muted.withValues(alpha: 0),
      hoverColor: colors.muted,
      pressedColor: colors.secondary.color,
      depth: 0,
      child: SizedBox(
        height: 48,
        child: Center(
          child: DefaultTextStyle.merge(
            style: theme.text(weight: FontWeight.w800),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _PlayKey extends StatefulWidget {
  const _PlayKey({
    required this.size,
    required this.playing,
    required this.loading,
    required this.onPressed,
  });

  final double size;
  final bool playing;
  final bool loading;
  final VoidCallback? onPressed;

  @override
  State<_PlayKey> createState() => _PlayKeyState();
}

class _PlayKeyState extends State<_PlayKey>
    with SingleTickerProviderStateMixin {
  late final _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  bool get _waits => widget.playing && widget.loading;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(_PlayKey oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    if (_waits && !_spin.isAnimating) unawaited(_spin.repeat());
    if (!_waits && _spin.isAnimating) _spin.stop();
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final fill = theme.colors.primary;
    final size = widget.size;
    final icon = size * 0.46;
    return SquishPressable(
      onPressed: widget.onPressed,
      color: fill.color,
      edgeColor: fill.edge,
      radius: double.infinity,
      semanticLabel: widget.playing ? theme.words.pause : theme.words.play,
      child: SizedBox(
        width: size + theme.depth,
        height: size,
        child: Center(
          child: _waits
              ? RotationTransition(
                  turns: _spin,
                  child: GlyphIcon(
                    Glyph.loading,
                    size: icon,
                    stroke: 3.5,
                    color: fill.foreground,
                  ),
                )
              : Padding(
                  // The middle of a triangle is not where its box has it.
                  padding: EdgeInsets.only(left: widget.playing ? 0 : 3),
                  child: GlyphIcon(
                    widget.playing ? Glyph.pause : Glyph.play,
                    size: icon,
                    stroke: 1,
                    filled: true,
                    color: fill.foreground,
                  ),
                ),
        ),
      ),
    );
  }
}
