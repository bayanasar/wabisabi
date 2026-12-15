import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:chaji/chaji.dart';

import '_support.dart';

/// The page with nothing set on it, to measure a drawn one against.
Future<Uint8List> _blank(
  WidgetTester tester, {
  Size size = const Size(400, 320),
}) => pixelsOf(tester, framed(const SizedBox.shrink(), size: size));

void main() {
  setUpAll(loadFaces);

  // These two draw every kind of slot there is, at two sizes, and keep what
  // they drew when CHAJI_DUMP asks: a person has to look at vertical text to
  // know it is right, and the rest of the suite measures what a look cannot.
  // What they assert is only that something was set — a column that threw, or
  // one that drew nothing, is the failure a dump would not catch on its own.
  testWidgets('a column at reading size', (tester) async {
    final drawn = await pixelsOf(
      tester,
      framed(
        Theme(
          data: ChajiTheme.materialTheme(chaji: const ChajiTheme(cell: 48)),
          child: const ChajiText('山、「引」（甲）——？！\nᠮᠣᠩᠭᠣᠯ ᠬᠡᠯᠡ Ulaanbaatar'),
        ),
      ),
    );
    dump('close', drawn);
    expect(drawn, isNot(await _blank(tester)));
  });

  testWidgets('a mixed column draws', (tester) async {
    final drawn = await pixelsOf(
      tester,
      framed(
        const ChajiText(
          '山川异域，风月同天。\n'
          '寄诸佛子（共结来缘）——道「不同」而相为谋？！\n'
          'Mongolian ᠮᠣᠩᠭᠣᠯ ᠬᠡᠯᠡ bichig',
        ),
      ),
    );
    dump('mixed', drawn);
    expect(drawn, isNot(await _blank(tester)));
  });
}
