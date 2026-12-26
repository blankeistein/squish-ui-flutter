import 'package:material_ui/material_ui.dart';
import 'package:squish_ui/squish_ui.dart';

import 'form.dart';

/// Numbers, and ways to get to the rest of them.
const dataParts = [
  PageTitle('Chart'),
  _Bars(),
  SizedBox(height: 20),
  _Lines(),
  SizedBox(height: 20),
  _Day(),
  PageTitle('Table'),
  _Players(),
  PageTitle('Pagination'),
  _Pages(),
  PageTitle('Breadcrumb'),
  _Way(),
  PageTitle('Carousel'),
  _Tips(),
];

class _Bars extends StatefulWidget {
  const _Bars();

  @override
  State<_Bars> createState() => _BarsState();
}

class _BarsState extends State<_Bars> {
  bool _last = false;

  @override
  Widget build(BuildContext context) => SquishCard(
    title: const Text('Minutes a day'),
    description: Text(_last ? 'Last week' : 'This week'),
    action: SquishButton(
      size: SquishButtonSize.small,
      variant: SquishButtonVariant.outline,
      onPressed: () => setState(() => _last = !_last),
      child: Text(_last ? 'This week' : 'Last week'),
    ),
    child: SquishBarChart(
      semanticLabel: 'Minutes a day',
      labels: const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
      series: [
        SquishSeries(
          'Reading',
          _last
              ? const [30, 12, 26, 40, 8, 22, 36]
              : const [18, 32, 24, 28, 44, 52, 20],
        ),
        SquishSeries(
          'Listening',
          _last
              ? const [12, 20, 16, 10, 24, 30, 14]
              : const [10, 14, 30, 12, 20, 26, 34],
        ),
      ],
    ),
  );
}

class _Lines extends StatelessWidget {
  const _Lines();

  @override
  Widget build(BuildContext context) => const SquishCard(
    title: Text('Visitors today'),
    child: SquishLineChart(
      semanticLabel: 'Visitors today',
      labels: ['9:00', '11:00', '13:00', '15:00', '17:00', '19:00'],
      series: [
        SquishSeries('Visitors', [40, 180, 310, 260, 390, 120]),
      ],
    ),
  );
}

class _Day extends StatelessWidget {
  const _Day();

  @override
  Widget build(BuildContext context) => SquishCard(
    title: const Text('Your day'),
    child: SquishDonutChart(
      semanticLabel: 'Your day',
      format: (hours) => '${hours.round()} h',
      parts: const [
        SquishPart('Sleep', 8),
        SquishPart('Work', 7),
        SquishPart('Play', 6),
        SquishPart('Chores', 3),
      ],
      child: const Text('24 h'),
    ),
  );
}

class _Players extends StatefulWidget {
  const _Players();

  @override
  State<_Players> createState() => _PlayersState();
}

class _PlayersState extends State<_Players> {
  final _players = [
    ('Sari', 12, 1240),
    ('Budi', 9, 980),
    ('Ayu', 21, 1610),
    ('Rizky', 3, 450),
  ];
  int _column = 2;
  bool _ascending = false;

  @override
  void initState() {
    super.initState();
    _sort();
  }

  void _sort() {
    _players.sort((a, b) {
      final order = switch (_column) {
        0 => a.$1.compareTo(b.$1),
        1 => a.$2.compareTo(b.$2),
        _ => a.$3.compareTo(b.$3),
      };
      return _ascending ? order : -order;
    });
  }

  @override
  Widget build(BuildContext context) => SquishTable(
    columns: const [
      SquishColumn('Name', sortable: true),
      SquishColumn('Streak', numeric: true, sortable: true),
      SquishColumn('Points', numeric: true, sortable: true),
    ],
    sortColumn: _column,
    ascending: _ascending,
    onSort: (column, ascending) => setState(() {
      _column = column;
      _ascending = ascending;
      _sort();
    }),
    selected: {_players.indexWhere((player) => player.$1 == 'Sari')},
    rows: [
      for (final (name, streak, points) in _players)
        [Text(name), Text('$streak'), Text('$points')],
    ],
    caption: 'Press a name at the top to sort.',
  );
}

class _Pages extends StatefulWidget {
  const _Pages();

  @override
  State<_Pages> createState() => _PagesState();
}

class _PagesState extends State<_Pages> {
  int _page = 5;

  @override
  Widget build(BuildContext context) => Center(
    child: SquishPagination(
      page: _page,
      count: 12,
      onChanged: (page) => setState(() => _page = page),
      semanticLabel: 'Pages of the list',
    ),
  );
}

class _Way extends StatelessWidget {
  const _Way();

  @override
  Widget build(BuildContext context) => SquishBreadcrumb(
    max: 3,
    items: [
      SquishCrumb(
        'Home',
        icon: const Icon(Icons.home_rounded),
        onPressed: () {},
      ),
      SquishCrumb('Languages', onPressed: () {}),
      SquishCrumb('Indonesian', onPressed: () {}),
      SquishCrumb('Food', onPressed: () {}),
      const SquishCrumb('Lesson 4'),
    ],
  );
}

class _Tips extends StatelessWidget {
  const _Tips();

  static const _tips = [
    (Icons.wb_sunny_rounded, 'Start early', 'Five minutes with breakfast.'),
    (Icons.headphones_rounded, 'Listen along', 'On the bus or on a walk.'),
    (Icons.group_rounded, 'Ask a friend', 'Together you keep going.'),
    (Icons.nightlight_rounded, 'Look back', 'Repeat today before bed.'),
  ];

  @override
  Widget build(BuildContext context) => SquishCarousel(
    height: 190,
    semanticLabel: 'Tips',
    children: [
      for (final (icon, title, text) in _tips)
        SquishCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                icon,
                size: 44,
                color: SquishTheme.of(context).colors.primary.color,
              ),
              const SizedBox(height: 12),
              Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
              Text(text, maxLines: 2, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
    ],
  );
}
