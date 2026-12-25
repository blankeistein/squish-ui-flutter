# Changelog

## 0.1.0-dev.5

The rest of what most apps need.

- New: `SquishBadge`, `SquishAvatar`, `SquishAvatarGroup`, `SquishAccordion`,
  `SquishMenu` and `SquishNavBar`.
- `SquishButton` has `latched`, to stay halfway down while something is open.
- Toasts go above a `SquishNavBar` at the bottom of the screen.
- What opens next to a control lines up with its end when there is no room at its
  start.

## 0.1.0-dev.4

- Brighter outlines for fields, checkboxes, radio cards and the slider.
  `SquishColors.input` is now the bright one. `SquishColors.off` is the colour of
  a switch that is off.
- Icons in radio cards have the main colour.

## 0.1.0-dev.3

Everything that opens above the page.

- New: `showSquishDialog`, `showSquishConfirm`, `showSquishSheet`,
  `showSquishToast`, `SquishCalendar` and `SquishDatePicker`.
- New: `SquishWords` in the theme, for the few words that widgets say by
  themselves. English and Indonesian are included.
- A list or calendar closes the keyboard of a text field before it opens.

## 0.1.0-dev.2

Everything for a form.

- New: `SquishInput`, `SquishCheckbox`, `SquishSwitch`, `SquishRadioCards`,
  `SquishSlider`, `SquishTabs` and `SquishSelect`.
- `SquishPressable` has `latched`, to stay halfway down.
- **Changed:** the `label` of `SquishProgress` is now a `String` instead of a
  widget, like in all other controls.

## 0.1.0-dev.1

The first widgets, to try out. Names may still change.

- `SquishTheme`: one seed colour makes every colour, for light and dark mode.
  The colours are the same as in the web version.
- `SquishPressable`: a surface that drops at once when touched, and springs back.
- `SquishButton`, `SquishCard` and `SquishProgress`.
