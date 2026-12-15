import 'package:chaji/chaji.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wabisabi/wabisabi.dart';

import '_support.dart';

void main() {
  setUpAll(loadFaces);

  /// The boxes [text] is drawn as, measured the way [ChajiText] measures them.
  List<ChajiSlotBox> boxesOf(
    WidgetTester tester,
    String text, {
    bool code = false,
    Progression progression = Progression.rightToLeft,
  }) {
    final result = layout(text, code: code, progression: progression);
    final vertical = result as Vertical;
    return [
      for (final column in vertical.columns)
        for (final slot in column)
          ChajiSlotBox.measure(
            slot,
            theme: const ChajiTheme(),
            fonts: WabFonts.standard,
            color: const Color(0xFF24231F),
            textScale: 1,
            code: code,
          ),
    ];
  }

  group('every slot meets the column the way the page has it', () {
    testWidgets('Han stands upright and a Latin word stays horizontal', (
      tester,
    ) async {
      final boxes = boxesOf(tester, '山a');
      expect(boxes.map((b) => b.slot.kind), [SlotKind.upright, SlotKind.latin]);
      expect(boxes[0].placement, ChajiPlacement.upright);
      expect(boxes[1].placement, ChajiPlacement.horizontal);
    });

    testWidgets('a pause mark and a quotation mark never turn', (tester) async {
      for (final text in ['山、', '山“']) {
        final mark = boxesOf(tester, text).last;
        expect(mark.slot.kind, isIn([SlotKind.corner, SlotKind.quote]));
        expect(
          mark.placement,
          ChajiPlacement.upright,
          reason: 'the face\'s vertical form decides where it sits, not a turn',
        );
      }
    });

    testWidgets('a bracket, a corner bracket and a dash all turn', (
      tester,
    ) async {
      for (final text in ['山（甲', '山「甲', '山—甲', '山…甲']) {
        final mark = boxesOf(tester, text).skip(1).first;
        expect(mark.slot.kind, SlotKind.vform, reason: text);
        expect(mark.placement, ChajiPlacement.turned, reason: text);
      }
    });

    testWidgets('a pair of marks shares one cell', (tester) async {
      final pair = boxesOf(tester, '山？！').last;
      expect(pair.slot.kind, SlotKind.combine);
      expect(pair.placement, ChajiPlacement.combined);
      expect(pair.extent, const ChajiTheme().cell);
      expect(pair.across, const ChajiTheme().cell);
    });

    testWidgets('a bichig run turns as one, and carries its stem across', (
      tester,
    ) async {
      final run = boxesOf(tester, 'ᠮᠣᠩᠭᠣᠯ').single;
      expect(run.slot.kind, SlotKind.mongolian);
      expect(run.placement, ChajiPlacement.turned);
      expect(run.crossShift, greaterThan(0));
      expect(
        run.extent,
        greaterThan(const ChajiTheme().cell),
        reason: 'a word of six letters is longer than one cell',
      );
    });

    testWidgets('a space takes half a cell in prose and a whole one in code', (
      tester,
    ) async {
      final cell = const ChajiTheme().cell;
      final prose = boxesOf(tester, 'ᠮᠣᠩᠭᠣᠯ ᠬᠡᠯᠡ')[1];
      expect(prose.slot.kind, SlotKind.space);
      expect(prose.placement, ChajiPlacement.blank);
      expect(prose.extent, cell * ChajiMetrics.spaceAdvance);

      final indent = boxesOf(tester, '山 山', code: true)[1];
      expect(indent.slot.kind, SlotKind.space);
      expect(indent.extent, cell);
    });
  });

  testWidgets('what is drawn is what was written', (tester) async {
    // No presentation form (U+FE10–U+FE4F) stands in for a character: the
    // text of every box, in order, is the text that went in.
    const source = '山、「引」（甲）——？！a ᠮᠣᠩᠭᠣᠯ';
    final drawn = boxesOf(tester, source).map((b) => b.slot.text).join();
    expect(drawn, source);
    for (final rune in drawn.runes) {
      expect(
        rune,
        isNot(inInclusiveRange(0xFE10, 0xFE4F)),
        reason:
            'a vertical presentation form was drawn in place of a '
            'character the author typed',
      );
    }
  });

  testWidgets('horizontal text is reported, not forced into columns', (
    tester,
  ) async {
    expect(layout('hello world'), isA<Horizontal>());
    await tester.pumpWidget(framed(const ChajiText('hello world')));
    expect(find.text('hello world'), findsOneWidget);
    expect(find.byType(ChajiColumn), findsNothing);
  });

  testWidgets('the progression places the columns, and is not assumed', (
    tester,
  ) async {
    Future<List<double>> lefts(Progression progression) async {
      await tester.pumpWidget(
        framed(
          ChajiText('山\n川', progression: progression),
          size: const Size(200, 200),
        ),
      );
      return tester
          .widgetList<ChajiColumn>(find.byType(ChajiColumn))
          .map((column) => tester.getTopLeft(find.byWidget(column)).dx)
          .toList();
    }

    // The first column of Han sits on the right; of bichig, on the left.
    final han = await lefts(Progression.rightToLeft);
    expect(han.first, greaterThan(han.last));
    final bichig = await lefts(Progression.leftToRight);
    expect(bichig.first, lessThan(bichig.last));
  });

  testWidgets(
    'a column neither opens on a pause mark nor closes on a bracket',
    (tester) async {
      // CLReq 6.1.1. Five cells of column, so the mark would fall at the
      // head of the second one: it takes the character before it down with
      // it, and the first column gives up a cell rather than let the second
      // open on a pause mark.
      const theme = ChajiTheme();
      await tester.pumpWidget(
        framed(const ChajiText('山川异域天、地'), size: Size(400, theme.cell * 5)),
      );
      final columns = tester
          .widgetList<ChajiColumn>(find.byType(ChajiColumn))
          .toList();
      expect(columns.length, 2);
      expect(
        columns[1].boxes.first.slot.text,
        isNot('、'),
        reason: 'a pause mark opened a column',
      );
      expect(columns.first.boxes.last.slot.text, '域');
      expect(columns[1].boxes.map((b) => b.slot.text).join(), '天、地');

      // And the other way: an opening bracket at a column's end goes over.
      await tester.pumpWidget(
        framed(const ChajiText('山川异域天（地'), size: Size(400, theme.cell * 6)),
      );
      final bracketed = tester
          .widgetList<ChajiColumn>(find.byType(ChajiColumn))
          .toList();
      expect(bracketed.first.boxes.last.slot.text, isNot('（'));
      expect(bracketed[1].boxes.first.slot.text, '（');
    },
  );

  testWidgets('a run too long for what is left begins the next column whole', (
    tester,
  ) async {
    // Three cells of column: the Han fills it, and the bichig word, which is
    // longer than three cells, is not cut to fit what remains.
    await tester.pumpWidget(
      framed(
        const ChajiText('山川异 ᠮᠣᠩᠭᠣᠯ'),
        size: Size(400, const ChajiTheme().cell * 3),
      ),
    );
    final columns = tester.widgetList<ChajiColumn>(find.byType(ChajiColumn));
    expect(columns.length, greaterThan(1));
    final runs = [
      for (final column in columns)
        for (final box in column.boxes)
          if (box.slot.kind == SlotKind.mongolian) box,
    ];
    expect(runs.length, 1, reason: 'the run was cut in two');
    expect(runs.single.slot.text, 'ᠮᠣᠩᠭᠣᠯ');
  });
}
