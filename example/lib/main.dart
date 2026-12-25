import 'package:material_ui/material_ui.dart';
import 'package:squish_ui/squish_ui.dart';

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

class _Home extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final theme = SquishTheme.of(context);
    final dark = theme.colors.brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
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
                      onPressed: onDark,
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
                _Colours(seed: seed, onSeed: onSeed),
                const _Title('Button'),
                const _Buttons(),
                const _Title('Card'),
                const _Order(),
                const SizedBox(height: 20),
                const _Trip(),
                const _Title('Progress'),
                const _Goals(),
                const _Title('Shape'),
                _Stepper(
                  label: 'Depth',
                  value: depth,
                  step: 1,
                  max: 10,
                  onChanged: onDepth,
                ),
                const SizedBox(height: 16),
                _Stepper(
                  label: 'Roundness',
                  value: radius,
                  step: 3,
                  max: 24,
                  onChanged: onRadius,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 40, bottom: 16),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: SquishTheme.of(context)
            .text(size: 22, lineHeight: 28, weight: FontWeight.w800),
      ),
    ),
  );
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
        SquishProgress(
          value: _books / 12,
          label: const Text('This year'),
          showValue: true,
        ),
        SquishProgress(
          value: 0.9,
          fill: SquishTheme.of(context).colors.success,
          label: const Text('Pages today'),
          showValue: true,
        ),
        const SquishProgress(value: null, label: Text('Looking for books')),
      ],
    ),
  );
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.label,
    required this.value,
    required this.step,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double step;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 12,
    children: [
      Expanded(
        child: Text(
          '$label: ${value.round()}',
          style: SquishTheme.of(context).text(weight: FontWeight.w700),
        ),
      ),
      SquishButton.icon(
        variant: SquishButtonVariant.outline,
        onPressed: value > 0 ? () => onChanged(value - step) : null,
        icon: const Icon(Icons.remove_rounded),
        semanticLabel: 'Less ${label.toLowerCase()}',
      ),
      SquishButton.icon(
        variant: SquishButtonVariant.outline,
        onPressed: value < max ? () => onChanged(value + step) : null,
        icon: const Icon(Icons.add_rounded),
        semanticLabel: 'More ${label.toLowerCase()}',
      ),
    ],
  );
}
