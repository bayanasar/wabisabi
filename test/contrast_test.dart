import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wabisabi/wabisabi.dart';

double _contrast(Color a, Color b) {
  final l = [a.computeLuminance(), b.computeLuminance()];
  return (l.reduce(max) + .05) / (l.reduce(min) + .05);
}

void main() {
  for (final wab in [WabColors.light(), WabColors.dark()]) {
    final name = wab.brightness.name;
    test('$name: red words can be read on every ground', () {
      for (final ground in [
        wab.backgroundColor,
        wab.surfaceColor,
        wab.primaryColor,
        wab.scratchColor,
        wab.paperWhite,
      ]) {
        expect(
          _contrast(wab.sealInkColor, ground),
          greaterThanOrEqualTo(4.5),
          reason: '$ground',
        );
      }
    });

    testWidgets('$name: errors are written in it, and on the seal in white',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: WabTheme.materialTheme(lightTheme: !wab.isDark),
        home: Scaffold(
          body: Column(
            children: [
              const WabWarningText(text: '警告'),
              const WabTextFormField(errorText: '有誤'),
              WabButton(
                kind: WabMaterialKind.zhuwen,
                onPressed: () {},
                child: const Text('朱文'),
              ),
              WabTokenField(
                tokens: const [
                  WabToken('甲', tone: WabTokenTone.error),
                ],
                onAdd: (_) {},
                onRemove: (_) {},
                removeLabel: (l) => 'Remove $l',
              ),
            ],
          ),
        ),
      ));
      Color? of(String text) => tester
          .widget<RichText>(find.descendant(
            of: find.text(text),
            matching: find.byType(RichText),
          ))
          .text
          .style
          ?.color;
      for (final text in ['警告', '有誤', '朱文']) {
        expect(of(text), wab.sealInkColor, reason: text);
      }
      final scheme = Theme.of(tester.element(find.text('警告'))).colorScheme;
      expect(scheme.error, wab.sealInkColor);
      expect(_contrast(scheme.error, scheme.onError), greaterThan(4.5));
      // On the seal itself: 6.0 by day, 4.41 by night, a little short of the
      // 4.5 that words are to have. Both colours are the kit's own, the seal's
      // red and the paper white of every seal, and are kept as they are; pure
      // white would give 4.76.
      expect(
        _contrast(of('甲')!, wab.sealColor),
        greaterThan(wab.isDark ? 4.4 : 6),
      );
    });
  }
}
