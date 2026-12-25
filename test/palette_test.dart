import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:squish_ui/src/palette.dart';

String hex(int color) => color.toRadixString(16).padLeft(6, '0');

void main() {
  test('gives the same colours as the web version', () {
    // One line per palette: seed, label, mode, then every colour. To make the
    // file again, see tool/web_palettes.mts.
    final path =
        Platform.environment['WEB_PALETTES'] ?? 'test/data/web_palettes.txt';
    final lines = File(path).readAsLinesSync();
    final names = lines.first.split(' ');
    var different = 0;
    for (final line in lines.skip(1).where((line) => line.isNotEmpty)) {
      final [seed, label, mode, colours] = line.split(' ');
      final tokens = generateTokens(
        int.parse(seed, radix: 16),
        dark: mode == 'dark',
        label: SquishLabel.values.byName(label),
      );
      expect(tokens.keys, names);
      for (var i = 0; i < names.length; i++) {
        final want = colours.substring(i * 6, i * 6 + 6);
        final got = hex(tokens[names[i]]!);
        if (got != want) {
          different++;
          printOnFailure('#$seed $label $mode ${names[i]}: $got, web $want');
        }
      }
    }
    expect(different, 0);
  });

  test('outlines of controls are bright and clear', () {
    for (var seed = 0; seed < 0x1000000; seed += 0x0b3a17) {
      for (final dark in [false, true]) {
        final tokens = generateTokens(seed, dark: dark);
        final outline = brightOutline(tokens, dark: dark);
        for (final name in ['background', 'card']) {
          expect(
            contrast(outline, tokens[name]!),
            greaterThanOrEqualTo(3),
            reason: '${hex(seed)} on $name, dark: $dark',
          );
        }
      }
    }
  });
}
