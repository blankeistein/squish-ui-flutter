import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:squish_ui/squish_ui.dart';

import 'form.dart';

/// How far something is.
const stepParts = [
  PageTitle('Progress ring'),
  _Rings(),
  PageTitle('Stepper'),
  _Order(),
  SizedBox(height: 20),
  _Parcel(),
  PageTitle('Audio player'),
  _Song(),
];

class _Rings extends StatefulWidget {
  const _Rings();

  @override
  State<_Rings> createState() => _RingsState();
}

class _RingsState extends State<_Rings> {
  int _minutes = 13;

  @override
  Widget build(BuildContext context) {
    final colors = SquishTheme.of(context).colors;
    return SquishCard(
      title: const Text('Goal for today'),
      description: Text('$_minutes of 20 minutes'),
      footer: SquishButton(
        onPressed: () =>
            setState(() => _minutes = _minutes >= 20 ? 0 : _minutes + 7),
        child: Text(_minutes >= 20 ? 'Start again' : 'Read 7 minutes'),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceEvenly,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 16,
        children: [
          SquishProgressRing(
            value: (_minutes / 20).clamp(0, 1),
            size: 112,
            semanticLabel: 'Minutes read',
            child: Text('$_minutes'),
          ),
          SquishProgressRing(
            value: 0.75,
            size: 92,
            thickness: 11,
            fill: colors.success,
            semanticLabel: 'Steps',
            child: SquishProgressRing(
              value: 0.5,
              size: 62,
              thickness: 11,
              fill: colors.pop,
              semanticLabel: 'Water',
            ),
          ),
          const SquishProgressRing(
            value: null,
            size: 56,
            semanticLabel: 'Loading',
          ),
        ],
      ),
    );
  }
}

class _Order extends StatefulWidget {
  const _Order();

  @override
  State<_Order> createState() => _OrderState();
}

class _OrderState extends State<_Order> {
  int _step = 2;

  @override
  Widget build(BuildContext context) => SquishCard(
    footer: SquishButton(
      onPressed: () => setState(() => _step = _step > 3 ? 1 : _step + 1),
      child: Text(switch (_step) {
        3 => 'Pay',
        4 => 'Order something else',
        _ => 'Next step',
      }),
    ),
    child: SquishStepper(
      value: _step,
      onChanged: (value) => setState(() => _step = value),
      steps: const [
        SquishStep(title: 'Bag'),
        SquishStep(title: 'Address'),
        SquishStep(title: 'Pay'),
      ],
    ),
  );
}

class _Parcel extends StatelessWidget {
  const _Parcel();

  @override
  Widget build(BuildContext context) => const SquishCard(
    child: SquishStepper(
      direction: Axis.vertical,
      value: 3,
      steps: [
        SquishStep(title: 'Ordered', description: 'Monday at 9:12'),
        SquishStep(title: 'Packed', description: 'Monday at 15:40'),
        SquishStep(title: 'On its way', description: 'Here before 18:00'),
        SquishStep(title: 'Delivered'),
      ],
    ),
  );
}

/// There is no sound in this gallery, so a timer plays along.
class _Song extends StatefulWidget {
  const _Song();

  @override
  State<_Song> createState() => _SongState();
}

class _SongState extends State<_Song> {
  static const _length = Duration(minutes: 2, seconds: 48);

  Timer? _timer;
  Duration _position = const Duration(seconds: 47);
  double _speed = 1;
  bool _repeat = false;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _play(bool play) {
    _timer?.cancel();
    setState(() {
      if (play && _position >= _length) _position = Duration.zero;
      _timer = play
          ? Timer.periodic(const Duration(milliseconds: 250), (_) => _tick())
          : null;
    });
  }

  void _tick() {
    final next = _position + const Duration(milliseconds: 250) * _speed;
    if (next < _length) {
      setState(() => _position = next);
    } else if (_repeat) {
      setState(() => _position = Duration.zero);
    } else {
      _play(false);
      setState(() => _position = _length);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    spacing: 16,
    children: [
      SquishAudioPlayer(
        title: 'Kitchen hop',
        description: 'The Whisk Trio',
        playing: _timer != null,
        position: _position,
        duration: _length,
        onPlayingChanged: _play,
        onSeek: (position) => setState(() => _position = position),
        speed: _speed,
        onSpeedChanged: (speed) => setState(() => _speed = speed),
        repeat: _repeat,
        onRepeatChanged: (repeat) => setState(() => _repeat = repeat),
      ),
      SquishAudioPlayer.small(
        title: 'The same song',
        playing: _timer != null,
        position: _position,
        duration: _length,
        onPlayingChanged: _play,
        onSeek: (position) => setState(() => _position = position),
      ),
    ],
  );
}
