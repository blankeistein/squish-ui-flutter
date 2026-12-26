import 'package:material_ui/material_ui.dart';
import 'package:squish_ui/squish_ui.dart';

import 'form.dart';

/// Things that make people come back.
const rewardParts = [
  PageTitle('Streak'),
  _Days(),
  PageTitle('Reward chest'),
  _Rewards(),
  PageTitle('Confetti'),
  _Party(),
];

class _Days extends StatefulWidget {
  const _Days();

  @override
  State<_Days> createState() => _DaysState();
}

class _DaysState extends State<_Days> {
  bool _done = false;

  @override
  Widget build(BuildContext context) => SquishCard(
    footer: SquishButton(
      onPressed: () => setState(() => _done = !_done),
      variant: _done
          ? SquishButtonVariant.secondary
          : SquishButtonVariant.primary,
      child: Text(_done ? 'Undo' : 'Read for today'),
    ),
    child: Center(
      child: SquishStreak(
        days: _done ? 12 : 11,
        label: 'day streak',
        lit: _done,
        week: [
          const SquishStreakDay(
            label: 'M',
            semanticLabel: 'Monday, done',
            state: SquishStreakState.done,
          ),
          const SquishStreakDay(
            label: 'T',
            semanticLabel: 'Tuesday, done',
            state: SquishStreakState.done,
          ),
          const SquishStreakDay(
            label: 'W',
            semanticLabel: 'Wednesday, frozen',
            state: SquishStreakState.frozen,
          ),
          const SquishStreakDay(
            label: 'T',
            semanticLabel: 'Thursday, done',
            state: SquishStreakState.done,
          ),
          SquishStreakDay(
            label: 'F',
            semanticLabel: _done ? 'Friday, today, done' : 'Friday, today',
            state: _done ? SquishStreakState.done : SquishStreakState.upcoming,
            today: true,
          ),
          const SquishStreakDay(label: 'S', semanticLabel: 'Saturday'),
          const SquishStreakDay(label: 'S', semanticLabel: 'Sunday'),
        ],
      ),
    ),
  );
}

class _Rewards extends StatefulWidget {
  const _Rewards();

  @override
  State<_Rewards> createState() => _RewardsState();
}

class _RewardsState extends State<_Rewards> {
  bool _chest = false;
  bool _gift = false;

  @override
  Widget build(BuildContext context) => Column(
    spacing: 20,
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: SquishRewardChest(
              open: _chest,
              width: 140,
              onOpen: () => setState(() => _chest = true),
              child: const Column(
                children: [
                  SquishRewardIcon(Icon(Icons.diamond_rounded)),
                  Text('+50 gems'),
                ],
              ),
            ),
          ),
          Expanded(
            child: SquishRewardChest(
              look: SquishRewardLook.gift,
              open: _gift,
              width: 140,
              semanticLabel: 'Open your gift',
              onOpen: () => setState(() => _gift = true),
              child: const Column(
                children: [
                  SquishRewardIcon(Icon(Icons.ac_unit_rounded)),
                  Text('1 streak freeze'),
                ],
              ),
            ),
          ),
        ],
      ),
      SquishButton(
        variant: SquishButtonVariant.outline,
        onPressed: _chest || _gift
            ? () => setState(() => _chest = _gift = false)
            : null,
        child: const Text('Close them again'),
      ),
    ],
  );
}

class _Party extends StatelessWidget {
  const _Party();

  @override
  Widget build(BuildContext context) => Center(
    child: Builder(
      builder: (context) => SquishButton(
        variant: SquishButtonVariant.pop,
        size: SquishButtonSize.large,
        leading: const Icon(Icons.celebration_rounded),
        onPressed: () => showSquishConfetti(context),
        child: const Text('I did it!'),
      ),
    ),
  );
}
