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
  // One load per test file: the engine keeps a family once loaded. Every
  // tier the chains name is loaded, as on a page where all have arrived: a
  // family the test engine does not know is drawn in its own test font.
  Future<void> loadAll() async {
    await _load(kWabMonoFamily, 'WabMono-Regular.ttf');
    await _load(kWabKaiFamily, 'WabZhengKai-Regular.ttf');
    await _load(kWabHansKaiFamily, 'WabKai-Regular.ttf');
    await _load(
      'packages/wabisabi/WabZhengKaiCommon',
      'WabZhengKaiCommon-Regular.ttf',
    );
    await _load('packages/wabisabi/WabKaiCommon', 'WabKaiCommon-Regular.ttf');
    await _load('packages/wabisabi/WabKaiLatin', 'WabKaiLatin-Regular.ttf');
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
      expect(await _pixels('𠮷', kaiChain), await _pixels('𠮷', wenKai));
      expect(await _pixels('事', hansChain), await _pixels('事', wenKai));

      // The default chain: Chinese in 正楷, which has every hanzi in the
      // BMP; what 正楷 lacks, Latin and the supplementary planes, in 文楷.
      expect(await _pixels('事', kai), await _pixels('事', zhengKai));
      expect(await _pixels('从', kai), await _pixels('从', zhengKai));
      expect(await _pixels('𠮷', kai), await _pixels('𠮷', wenKai));
      expect(await _pixels('g', kai), await _pixels('g', wenKai));
      // Forms Big5 leaves out are 正楷's too: 裏 beside 裡, 峯, and the
      // almanac's 寃.
      for (final form in ['裏', '峯', '寃']) {
        expect(await _pixels(form, kai), await _pixels(form, zhengKai));
        expect(await _pixels(form, kai), isNot(await _pixels(form, wenKai)));
      }

      // The Simplified chain: 文楷 throughout.
      expect(await _pixels('事', hans), await _pixels('事', wenKai));

      // Monospace: Latin from WabMono, Chinese from the chain's Kai.
      expect(await _pixels('g', mono), await _pixels('g', latin));
      expect(await _pixels('g', mono), isNot(await _pixels('g', wenKai)));
      expect(await _pixels('事', mono), await _pixels('事', zhengKai));
      expect(await _pixels('事', hansMono), await _pixels('事', wenKai));
    });
  });

  testWidgets('each tier draws a character as the full face does', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await loadAll();
      const zhengKaiCommon = TextStyle(
        fontFamily: 'packages/wabisabi/WabZhengKaiCommon',
        fontSize: 32,
      );
      const wenKaiCommon = TextStyle(
        fontFamily: 'packages/wabisabi/WabKaiCommon',
        fontSize: 32,
      );
      const wenKaiLatin = TextStyle(
        fontFamily: 'packages/wabisabi/WabKaiLatin',
        fontSize: 32,
      );

      // Common forms of Taiwan, the mainland and Japan, in both cuts: Big5's
      // 事 and 裡, GB2312's 从, the mainland's 裏 and 爲, Japan's 説 and 産.
      for (final form in ['事', '裡', '从', '裏', '爲', '説', '産']) {
        expect(
          await _pixels(form, zhengKaiCommon),
          await _pixels(form, zhengKai),
          reason: form,
        );
        expect(
          await _pixels(form, wenKaiCommon),
          await _pixels(form, wenKai),
          reason: form,
        );
      }
      // Kana, which 文楷 has and 正楷 does not.
      expect(await _pixels('カ', wenKaiCommon), await _pixels('カ', wenKai));
      expect(await _pixels('g', wenKaiLatin), await _pixels('g', wenKai));

      // 綫 is left to the full face (JIS level 2): the common cut has none,
      // so it falls to the test font.
      expect(
        await _pixels('綫', zhengKaiCommon),
        isNot(await _pixels('綫', zhengKai)),
      );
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
