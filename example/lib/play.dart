import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:squish_ui/squish_ui.dart';

import 'form.dart';
import 'rewards.dart';

/// Things that make learning a game.
const playPage = [
  PageTitle('Lesson path'),
  _Unit(),
  PageTitle('Leaderboard'),
  _League(),
  PageTitle('Podium'),
  _Winners(),
  ...rewardParts,
];

class _Unit extends StatefulWidget {
  const _Unit();

  @override
  State<_Unit> createState() => _UnitState();
}

class _UnitState extends State<_Unit> {
  static const _levels = ['Hello', 'Food', 'Family', 'Animals', 'Travel'];

  /// Every level has three lessons.
  int _lessons = 7;
  bool _chest = false;

  Future<void> _open(int level) async {
    final done = level < _lessons ~/ 3;
    final locked = level > _lessons ~/ 3;
    final start = await showSquishSheet<bool>(
      context,
      builder: (context) => SquishSheet(
        title: _levels[level],
        description: locked
            ? 'Finish the levels above to open this one.'
            : done
            ? 'You did this one. Do it again to remember it better.'
            : 'Lesson ${_lessons % 3 + 1} of 3',
        actions: [
          SquishButton(
            size: SquishButtonSize.large,
            onPressed: locked ? null : () => Navigator.pop(context, !done),
            child: Text(locked ? 'Locked' : 'Start'),
          ),
        ],
      ),
    );
    if (start ?? false) setState(() => _lessons++);
  }

  Widget _node(int level) {
    final now = _lessons ~/ 3;
    return SquishLessonNode(
      label: _levels[level],
      state: level < now
          ? SquishLessonState.done
          : level == now
          ? SquishLessonState.current
          : SquishLessonState.locked,
      progress: level == now ? _lessons % 3 / 3 : 0,
      hint: 'Start',
      onPressed: () => unawaited(_open(level)),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SquishLessonHeader(
        title: 'Unit 1',
        description: 'Talk about yourself',
        action: Icon(
          Icons.menu_book_rounded,
          size: 32,
          color: Color(0xffffffff),
        ),
      ),
      SquishLessonPath(
        semanticLabel: 'Unit 1',
        children: [
          _node(0),
          _node(1),
          _node(2),
          SquishRewardChest(
            open: _chest,
            width: 104,
            onOpen: () => setState(() => _chest = true),
          ),
          _node(3),
          _node(4),
        ],
      ),
      SquishButton(
        variant: SquishButtonVariant.outline,
        onPressed: _lessons == 7 && !_chest
            ? null
            : () => setState(() {
                _lessons = 7;
                _chest = false;
              }),
        child: const Text('Start over'),
      ),
    ],
  );
}

class _League extends StatefulWidget {
  const _League();

  @override
  State<_League> createState() => _LeagueState();
}

class _LeagueState extends State<_League> {
  static const _others = [
    ('Cleo', 1240, 'cat'),
    ('Finn', 1185, 'frog'),
    ('Ada Lovelace', 1020, null),
    ('Bruno', 960, 'bear'),
    ('Grace Hopper', 870, null),
  ];

  int _score = 905;
  int _change = 0;

  int _rank(int score) =>
      _others.where((other) => other.$2 >= score).length + 1;

  void _earn() => setState(() {
    final before = _rank(_score);
    _score += 60;
    _change = before - _rank(_score);
  });

  @override
  Widget build(BuildContext context) {
    final fills = SquishTheme.of(context).colors;
    final everyone = [..._others, ('You', _score, 'you')]
      ..sort((one, other) => other.$2.compareTo(one.$2));
    final done = _rank(_score) == 1;

    return SquishCard(
      footer: SquishButton(
        onPressed: done
            ? () => setState(() {
                _score = 905;
                _change = 0;
              })
            : _earn,
        child: Text(done ? 'Play again' : 'Earn 60 XP'),
      ),
      child: SquishLeaderboard(
        semanticLabel: 'Ruby league',
        zones: const [
          SquishLeaderboardZone(
            after: 3,
            label: 'On to the next league',
            leading: Icon(Icons.keyboard_double_arrow_up_rounded),
          ),
        ],
        entries: [
          for (final (name, score, picture) in everyone)
            SquishLeaderboardEntry(
              name: name,
              score: '$score XP',
              you: picture == 'you',
              change: picture == 'you' ? _change : 0,
              avatar: switch (picture) {
                null => SquishAvatar(name: name),
                'you' => SquishAvatar(
                  name: name,
                  fill: fills.pop,
                  icon: const Icon(Icons.person_rounded),
                ),
                _ => SquishAvatar(
                  name: name,
                  image: AssetImage('assets/$picture.png'),
                ),
              },
            ),
        ],
      ),
    );
  }
}

class _Winners extends StatelessWidget {
  const _Winners();

  @override
  Widget build(BuildContext context) => const SquishPodium(
    semanticLabel: 'Winners of last week',
    entries: [
      SquishLeaderboardEntry(
        name: 'Bruno',
        score: '2,310 XP',
        avatar: SquishAvatar(
          name: 'Bruno',
          size: SquishAvatarSize.large,
          image: AssetImage('assets/bear.png'),
        ),
      ),
      SquishLeaderboardEntry(
        name: 'Cleo',
        score: '2,140 XP',
        avatar: SquishAvatar(
          name: 'Cleo',
          size: SquishAvatarSize.large,
          image: AssetImage('assets/cat.png'),
        ),
      ),
      SquishLeaderboardEntry(
        name: 'Finn',
        score: '1,980 XP',
        avatar: SquishAvatar(
          name: 'Finn',
          size: SquishAvatarSize.large,
          image: AssetImage('assets/frog.png'),
        ),
      ),
    ],
  );
}
