# Squish UI for Flutter

Playful Flutter widgets with real depth. Every control drops the moment you touch
it and springs back when you let go. One seed colour makes the whole theme.

<img src="https://raw.githubusercontent.com/blankeistein/squish-ui-flutter/main/doc/gallery.png" alt="The gallery app in four colours, with buttons, a card and progress bars" width="830">

This is the Flutter version of [Squish UI](https://github.com/blankeistein/squish-ui)
for the web. It is new: there are three widgets so far, and names may still change.

## Install

It is not on pub.dev yet. Add it to your `pubspec.yaml` from GitHub:

```yaml
dependencies:
  squish_ui:
    git: https://github.com/blankeistein/squish-ui-flutter.git
```

You need Flutter 3.32 or newer.

## Use

Put a `SquishTheme` in the `builder` of your app, so every screen and dialog gets
it:

```dart
import 'package:squish_ui/squish_ui.dart';

MaterialApp(
  builder: (context, child) => SquishTheme(
    data: SquishThemeData.fromSeed(
      seed: const Color(0xff2f6bff),
      brightness: MediaQuery.platformBrightnessOf(context),
    ),
    child: child!,
  ),
  home: const Home(),
)
```

Then use the widgets anywhere. They work with Material, with Cupertino, or with
neither.

```dart
SquishCard(
  title: const Text('Reading goal'),
  description: const Text('9 of 12 books'),
  footer: SquishButton(onPressed: finish, child: const Text('Finish a book')),
  child: const SquishProgress(value: 0.75),
)
```

## Widgets

| Widget | What it does |
| --- | --- |
| `SquishButton` | A keycap. `variant` is `primary`, `pop`, `secondary`, `outline`, `destructive` or `ghost`, and `size` is `small`, `medium` or `large`. |
| `SquishButton.icon` | A square keycap with only an icon. |
| `SquishCard` | A raised surface with a `title`, `description`, `action` and `footer`. With `onPressed` the whole card is a button. |
| `SquishProgress` | A bar from 0 to 1. Without a value it keeps moving. |
| `SquishPressable` | The press itself, for controls of your own. |

The [gallery app](example) shows all of them.

## Theme

`SquishThemeData.fromSeed` takes:

| Option | Default | |
| --- | --- | --- |
| `seed` | Mango, `#ffb01f` | Your colour. |
| `brightness` | light | Light or dark mode. |
| `label` | `SquishLabel.white` | White labels on coloured buttons. `SquishLabel.auto` picks white or dark, for a contrast of at least 4.5:1. |
| `depth` | 5 | How far a control drops. |
| `radius` | 18 | How round it is. |
| `fontFamily` | M PLUS Rounded 1c | Comes with the package. `null` uses the font of your app. |
| `haptics` | on | A short vibration for a tap, on phones. |

White labels look the most playful, but on light colours such as Mango they are
hard to read for some people. Use `SquishLabel.auto` when that matters to you.

Read the colours for your own widgets with `SquishTheme.of(context).colors`.

## Accessibility

- Controls work with a screen reader, and with Enter and Space on a keyboard.
- Small buttons still react to touch in 48 by 48 pixels on phones.
- Buttons grow with large text.
- Springs are off when someone turns animations off on their phone.

## Work on it

```sh
flutter test                       # the package
cd example && flutter run          # the gallery
```

The colours come from the same formula as on the web. `test/palette_test.dart`
checks that both agree, so change them together.

## Licence

[MIT](LICENSE). The font is M PLUS Rounded 1c, under the
[SIL Open Font License](fonts/OFL.txt).
