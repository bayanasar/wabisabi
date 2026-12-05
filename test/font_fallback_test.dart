import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wabisabi/wabisabi.dart';

Future<void> _load(String family, String file) async {
  final bytes = File('assets/fonts/$file').readAsBytesSync();
  await (FontLoader(
    family,
  )..addFont(Future.value(ByteData.sublistView(bytes))))
      .load();
}

/// The pixels of [text] in [style], on its baseline at a fixed height, so
/// two styles with different line metrics draw a shared glyph in the same
/// place.
Future<Uint8List> _pixels(String text, TextStyle style) async {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
  )..layout();
  final baseline = painter.computeDistanceToActualBaseline(
    TextBaseline.alphabetic,
  );
  final recorder = ui.PictureRecorder();
  painter.paint(Canvas(recorder), Offset(0, 48 - baseline));
  final image = await recorder.endRecording().toImage(96, 64);
  final data = await image.toByteData();
  painter.dispose();
  image.dispose();
  return data!.buffer.asUint8List();
}

void main() {
  // One load per test file: the engine keeps a family once loaded.
  Future<void> loadAll() async {
    await _load(kWabMonoFamily, 'WabMono-Regular.ttf');
    await _load(kWabKaiFamily, 'WabZhengKai-Regular.ttf');
    await _load(kWabHansKaiFamily, 'WabKai-Regular.ttf');
  }

  // The faces alone, with no chain to fall back on.
  const zhengKai = TextStyle(fontFamily: kWabKaiFamily, fontSize: 32);
  const wenKai = TextStyle(fontFamily: kWabHansKaiFamily, fontSize: 32);
  const latin = TextStyle(fontFamily: kWabMonoFamily, fontSize: 32);

  testWidgets('each chain draws each script in the face it names', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await loadAll();

      const kai = TextStyle(
        fontFamily: kWabKaiFamily,
        fontFamilyFallback: kWabKaiFallback,
        fontSize: 32,
      );
      const hans = TextStyle(
        fontFamily: kWabHansKaiFamily,
        fontFamilyFallback: kWabHansKaiFallback,
        fontSize: 32,
      );
      const mono = TextStyle(
        fontFamily: kWabMonoFamily,
        fontFamilyFallback: kWabMonoFallback,
        fontSize: 32,
      );
      const hansMono = TextStyle(
        fontFamily: kWabMonoFamily,
        fontFamilyFallback: kWabHansMonoFallback,
        fontSize: 32,
      );

      // The faces differ, or the rest proves nothing.
      expect(await _pixels('事', zhengKai), isNot(await _pixels('事', wenKai)));

      // The chains' order, read through a first face with no Chinese, so
      // each character comes from the first face in the chain that has it.
      const kaiChain = TextStyle(
        fontFamily: kWabMonoFamily,
        fontFamilyFallback: kWabKaiFallback,
        fontSize: 32,
      );
      const hansChain = TextStyle(
        fontFamily: kWabMonoFamily,
        fontFamilyFallback: kWabHansKaiFallback,
        fontSize: 32,
      );
      expect(await _pixels('事', kaiChain), await _pixels('事', zhengKai));
      expect(await _pixels('从', kaiChain), await _pixels('从', wenKai));
      expect(await _pixels('事', hansChain), await _pixels('事', wenKai));

      // The default chain: Traditional in 正楷; what 正楷 lacks, a
      // Simplified form and Latin, in 文楷.
      expect(await _pixels('事', kai), await _pixels('事', zhengKai));
      expect(await _pixels('从', kai), await _pixels('从', wenKai));
      expect(await _pixels('g', kai), await _pixels('g', wenKai));
      // Big5 as Windows has it (cp950) writes 裏 beside 裡: both are 正楷's.
      expect(await _pixels('裏', kai), await _pixels('裏', zhengKai));
      expect(await _pixels('裏', kai), isNot(await _pixels('裏', wenKai)));

      // The Simplified chain: 文楷 throughout.
      expect(await _pixels('事', hans), await _pixels('事', wenKai));

      // Monospace: Latin from WabMono, Chinese from the chain's Kai.
      expect(await _pixels('g', mono), await _pixels('g', latin));
      expect(await _pixels('g', mono), isNot(await _pixels('g', wenKai)));
      expect(await _pixels('事', mono), await _pixels('事', zhengKai));
      expect(await _pixels('事', hansMono), await _pixels('事', wenKai));
    });
  });

  testWidgets('a scope sets the chain its subtree inherits', (tester) async {
    late TextStyle traditional;
    late TextStyle simplified;
    await tester.pumpWidget(
      MaterialApp(
        home: Column(
          children: [
            WabTypographyScope(
              child: Builder(
                builder: (context) {
                  traditional = DefaultTextStyle.of(context).style;
                  return const SizedBox();
                },
              ),
            ),
            WabTypographyScope(
              simplified: true,
              child: Builder(
                builder: (context) {
                  simplified = DefaultTextStyle.of(context).style;
                  return const SizedBox();
                },
              ),
            ),
          ],
        ),
      ),
    );

    expect(traditional.fontFamily, kWabKaiFamily);
    expect(traditional.fontFamilyFallback, kWabKaiFallback);
    expect(simplified.fontFamily, kWabHansKaiFamily);
    expect(simplified.fontFamilyFallback, kWabHansKaiFallback);
  });
}
