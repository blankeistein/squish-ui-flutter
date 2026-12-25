import 'package:material_ui/material_ui.dart';
import 'package:squish_ui/squish_ui.dart';

import 'display.dart';
import 'form.dart';
import 'popups.dart';

void main() => runApp(const Gallery());

const _seeds = {
  'Mango': squishMango,
  'Raspberry': Color(0xffe0245e),
  'Blueberry': Color(0xff2f6bff),
  'Mint': Color(0xff1fbf8f),
  'Grape': Color(0xff8b4dff),
  'Tangerine': Color(0xffff6b2c),
};

class Gallery extends StatefulWidget {
  const Gallery({super.key});

  @override
  State<Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<Gallery> {
  Color _seed = squishMango;
  Brightness? _brightness;
  double _depth = 5;
  double _radius = 18;

  @override
  Widget build(BuildContext context) {
    final brightness = _brightness ?? MediaQuery.platformBrightnessOf(context);
    final theme = SquishThemeData.fromSeed(
      seed: _seed,
      brightness: brightness,
      depth: _depth,
      radius: _radius,
    );
    final colors = theme.colors;

    return MaterialApp(
      title: 'Squish UI',
      debugShowCheckedModeBanner: false,
      // Squish widgets need only the SquishTheme below. This gives the Material
      // widgets around them the same colours.
      theme: ThemeData(
        fontFamily: theme.fontFamily,
        scaffoldBackgroundColor: colors.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _seed,
          brightness: brightness,
          primary: colors.primary.color,
          onPrimary: colors.primary.foreground,
          surface: colors.card,
          onSurface: colors.foreground,
        ),
      ),
      builder: (context, child) => SquishTheme(data: theme, child: child!),
      home: _Home(
        seed: _seed,
        depth: _depth,
        radius: _radius,
        onSeed: (seed) => setState(() => _seed = seed),
        onDepth: (depth) => setState(() => _depth = depth),
        onRadius: (radius) => setState(() => _radius = radius),
        onDark: () => setState(
          () => _brightness = brightness == Brightness.dark
              ? Brightness.light
              : Brightness.dark,
        ),
      ),
    );
  }
}

class _Home extends StatefulWidget {
  const _Home({
    required this.seed,
    required this.depth,
    required this.radius,
    required this.onSeed,
    required this.onDepth,
    required this.onRadius,
    required this.onDark,
  });

  final Color seed;
  final double depth;
  final double radius;
  final ValueChanged<Color> onSeed;
  final ValueChanged<double> onDepth;
  final ValueChanged<double> onRadius;
  final VoidCallback onDark;

  @override
  State<_Home> createState() => _HomeState();
}

class _HomeState extends State<_Home> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final dark = theme.colors.brightness == Brightness.dark;

    return Scaffold(
      bottomNavigationBar: SquishNavBar(
        value: _page,
        onChanged: (page) => setState(() => _page = page),
        semanticLabel: 'Pages',
        items: const [
          SquishNavItem(
            value: 0,
            label: 'Basics',
            icon: Icon(Icons.widgets_outlined),
            chosenIcon: Icon(Icons.widgets_rounded),
          ),
          SquishNavItem(
            value: 1,
            label: 'Form',
            icon: Icon(Icons.edit_outlined),
            chosenIcon: Icon(Icons.edit_rounded),
          ),
          SquishNavItem(
            value: 2,
            label: 'Pop-ups',
            icon: Icon(Icons.chat_bubble_outline_rounded),
            chosenIcon: Icon(Icons.chat_bubble_rounded),
          ),
          SquishNavItem(
            value: 3,
            label: 'Shape',
            icon: Icon(Icons.tune_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              // Every page remembers how far you scrolled.
              key: PageStorageKey(_page),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          'Squish UI',
                          style: theme.text(
                            size: 30,
                            lineHeight: 38,
                            weight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                    SquishButton.icon(
                      size: SquishButtonSize.small,
                      variant: SquishButtonVariant.outline,
                      onPressed: widget.onDark,
                      icon: Icon(
                        dark
                            ? Icons.dark_mode_rounded
                            : Icons.light_mode_rounded,
                      ),
                      semanticLabel: dark ? 'Use light mode' : 'Use dark mode',
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _Colours(seed: widget.seed, onSeed: widget.onSeed),
                ...switch (_page) {
                  0 => _basics,
                  1 => formPage,
                  2 => popupsPage,
                  _ => _shape,
                },
              ],
            ),
          ),
        ),
      ),
    );
  }

  static const _basics = [
    PageTitle('Button'),
    _Buttons(),
    PageTitle('Card'),
    _Order(),
    SizedBox(height: 20),
    _Trip(),
    PageTitle('Progress'),
    _Goals(),
    ...displayParts,
  ];

  List<Widget> get _shape => [
    const PageTitle('Shape'),
    SquishCard(
      title: const Text('Try your own'),
      description: const Text('Every control follows along.'),
      child: Column(
        spacing: 12,
        children: [
          SquishSlider(
            label: 'Depth',
            showValue: true,
            value: widget.depth,
            max: 10,
            step: 1,
            format: (value) => '${value.round()}',
            onChanged: widget.onDepth,
          ),
          SquishSlider(
            label: 'Roundness',
            showValue: true,
            value: widget.radius,
            max: 24,
            step: 1,
            format: (value) => '${value.round()}',
            onChanged: widget.onRadius,
          ),
        ],
      ),
    ),
    const SizedBox(height: 24),
    const _Buttons(),
  ];
}

/// The seed colours, as keycaps in their own colour.
class _Colours extends StatelessWidget {
  const _Colours({required this.seed, required this.onSeed});

  final Color seed;
  final ValueChanged<Color> onSeed;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 10,
    children: [
      for (final MapEntry(key: name, value: colour) in _seeds.entries)
        Expanded(
          child: SquishTheme(
            data: SquishTheme.of(context)
                .copyWith(colors: SquishColors.fromSeed(colour)),
            child: Builder(
              builder: (context) {
                final fill = SquishTheme.of(context).colors.primary;
                return Semantics(
                  selected: colour == seed,
                  child: SquishPressable(
                    onPressed: () => onSeed(colour),
                    color: fill.color,
                    edgeColor: fill.edge,
                    semanticLabel: 'Use $name',
                    child: SizedBox(
                      height: 48,
                      child: colour == seed
                          ? Icon(Icons.check_rounded, color: fill.foreground)
                          : null,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
    ],
  );
}

class _Buttons extends StatefulWidget {
  const _Buttons();

  @override
  State<_Buttons> createState() => _ButtonsState();
}

class _ButtonsState extends State<_Buttons> {
  bool _liked = false;
  int _count = 0;

  void _press() => setState(() => _count++);

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 16,
    children: [
      SquishButton(
        size: SquishButtonSize.large,
        onPressed: _press,
        child: Text(_count == 0 ? 'Press me' : 'Pressed $_count times'),
      ),
      Wrap(
        spacing: 12,
        runSpacing: 14,
        children: [
          SquishButton(
            variant: SquishButtonVariant.pop,
            onPressed: _press,
            child: const Text('Pop'),
          ),
          SquishButton(
            variant: SquishButtonVariant.secondary,
            onPressed: _press,
            child: const Text('Secondary'),
          ),
          SquishButton(
            variant: SquishButtonVariant.outline,
            onPressed: _press,
            child: const Text('Outline'),
          ),
          SquishButton(
            variant: SquishButtonVariant.destructive,
            onPressed: _press,
            leading: const Icon(Icons.delete_outline_rounded),
            child: const Text('Delete'),
          ),
          SquishButton(
            variant: SquishButtonVariant.ghost,
            onPressed: _press,
            child: const Text('Ghost'),
          ),
          const SquishButton(onPressed: null, child: Text('Disabled')),
        ],
      ),
      Wrap(
        spacing: 12,
        runSpacing: 14,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SquishButton(
            size: SquishButtonSize.small,
            onPressed: _press,
            child: const Text('Small'),
          ),
          SquishButton(onPressed: _press, child: const Text('Medium')),
          SquishButton.icon(
            variant: SquishButtonVariant.pop,
            onPressed: () => setState(() => _liked = !_liked),
            icon: Icon(
              _liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            ),
            semanticLabel: _liked ? 'Unlike' : 'Like',
          ),
          SquishButton.icon(
            variant: SquishButtonVariant.outline,
            onPressed: _press,
            icon: const Icon(Icons.add_rounded),
            semanticLabel: 'Add',
          ),
        ],
      ),
    ],
  );
}

class _Order extends StatefulWidget {
  const _Order();

  @override
  State<_Order> createState() => _OrderState();
}

class _OrderState extends State<_Order> {
  int _cups = 1;

  @override
  Widget build(BuildContext context) => SquishCard(
    title: const Text('Oat latte'),
    description: const Text('Ready in 6 minutes'),
    footer: Row(
      spacing: 12,
      children: [
        SquishButton.icon(
          variant: SquishButtonVariant.secondary,
          onPressed: _cups > 1 ? () => setState(() => _cups--) : null,
          icon: const Icon(Icons.remove_rounded),
          semanticLabel: 'One less',
        ),
        SizedBox(
          width: 28,
          child: Text(
            '$_cups',
            textAlign: TextAlign.center,
            style: SquishTheme.of(context)
                .text(size: 18, weight: FontWeight.w800),
          ),
        ),
        SquishButton.icon(
          variant: SquishButtonVariant.secondary,
          onPressed: _cups < 9 ? () => setState(() => _cups++) : null,
          icon: const Icon(Icons.add_rounded),
          semanticLabel: 'One more',
        ),
        Expanded(
          child: SquishButton(
            onPressed: () {},
            child: Text('\$${(_cups * 3.9).toStringAsFixed(2)}'),
          ),
        ),
      ],
    ),
  );
}

class _Trip extends StatefulWidget {
  const _Trip();

  @override
  State<_Trip> createState() => _TripState();
}

class _TripState extends State<_Trip> {
  bool _open = false;

  @override
  Widget build(BuildContext context) => SquishCard(
    title: const Text('A card you can press'),
    description: Text(_open ? 'And once more' : 'Go on, try it'),
    action: Icon(
      _open ? Icons.sentiment_very_satisfied_rounded : Icons.touch_app_rounded,
      color: SquishTheme.of(context).colors.primaryText,
      size: 32,
    ),
    onPressed: () => setState(() => _open = !_open),
  );
}

class _Goals extends StatefulWidget {
  const _Goals();

  @override
  State<_Goals> createState() => _GoalsState();
}

class _GoalsState extends State<_Goals> {
  int _books = 5;

  @override
  Widget build(BuildContext context) => SquishCard(
    title: const Text('Reading goal'),
    description: Text('$_books of 12 books'),
    footer: Row(
      spacing: 12,
      children: [
        Expanded(
          child: SquishButton(
            onPressed: _books < 12 ? () => setState(() => _books++) : null,
            child: const Text('Finish a book'),
          ),
        ),
        SquishButton(
          variant: SquishButtonVariant.outline,
          onPressed: _books > 0 ? () => setState(() => _books = 0) : null,
          child: const Text('Reset'),
        ),
      ],
    ),
    child: Column(
      spacing: 20,
      children: [
        SquishProgress(value: _books / 12, label: 'This year', showValue: true),
        SquishProgress(
          value: 0.9,
          fill: SquishTheme.of(context).colors.success,
          label: 'Pages today',
          showValue: true,
        ),
        const SquishProgress(value: null, label: 'Looking for books'),
      ],
    ),
  );
}
