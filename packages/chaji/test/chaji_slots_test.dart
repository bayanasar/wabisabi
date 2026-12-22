import 'package:chaji/chaji.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wabisabi/wabisabi.dart';

import '_support.dart';

/// A viewport narrower than the passage set in it.
const _port = Size(120, 200);

/// Bichig, whose columns advance the other way: left to right. The scroll
/// has to open on the first column for either progression, in an
/// application running either way.
final _bichigPassage = List.filled(9, 'ᠮᠣᠩᠭᠣᠯ ᠬᠡᠯᠡ ᠪᠢᠴᠢᠭ').join(' ');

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

  /// Sets a text in columns of so many cells, and gives each column's text.
  Future<List<String>> Function(String text, int cells, {bool code}) columnsFor(
    WidgetTester tester,
  ) => (text, cells, {code = false}) async {
    await tester.pumpWidget(
      framed(
        ChajiText(text, code: code),
        size: Size(400, const ChajiTheme().cell * cells),
      ),
    );
    return tester
        .widgetList<ChajiColumn>(find.byType(ChajiColumn))
        .map((c) => c.boxes.map((b) => b.slot.text).join())
        .toList();
  };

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

  testWidgets('the slots are measured once, and let go when they change', (
    tester,
  ) async {
    // A window being dragged rebuilds the layout on every frame. Measuring
    // every slot again each time would build a paragraph per slot per frame
    // and drop the last lot on the floor, which is what the engine's leak
    // tracking complains about.
    //
    // Every step below keeps the tree the same shape and changes one thing
    // in it. A step that added or removed a widget would unmount the state
    // and release the measurements that way, and prove nothing about the
    // step itself.
    List<ChajiSlotBox> drawn() => tester
        .widgetList<ChajiColumn>(find.byType(ChajiColumn))
        .expand((c) => c.boxes)
        .toList();
    Future<void> show(
      String text, {
      double height = 120,
      ChajiTheme theme = const ChajiTheme(),
    }) => tester.pumpWidget(
      framed(
        ChajiThemeScope(theme: theme, child: ChajiText(text)),
        size: Size(400, height),
      ),
    );

    await show('山川异域风月同天', height: 200);
    final first = drawn();
    expect(first, isNotEmpty);

    // A different height cuts the columns somewhere else; the slots in them
    // are the same measurements.
    await show('山川异域风月同天');
    expect(identical(drawn().first, first.first), isTrue);

    // New text is measured again, and what the old text left is released.
    await show('天地玄黃');
    expect(identical(drawn().first, first.first), isFalse);
    expect(first.first.painter!.debugDisposed, isTrue);

    // A new theme is a new measurement: the cell is what a slot is measured
    // against. Through a scope and not through `ThemeData`, because Material
    // animates a theme over 200 ms and one frame would still show the old
    // cell.
    final themed = drawn();
    await show('天地玄黃', theme: const ChajiTheme(cell: 24));
    expect(drawn().first.extent, closeTo(24, 0.01));
    expect(identical(drawn().first, themed.first), isFalse);
    expect(themed.first.painter!.debugDisposed, isTrue);

    // Text vertext answers horizontally draws no columns, and lets what the
    // columns were measured as go.
    final standing = drawn();
    await show('Flutter renders this one', theme: const ChajiTheme(cell: 24));
    expect(find.byType(ChajiColumn), findsNothing);
    expect(standing.first.painter!.debugDisposed, isTrue);

    // And what is left standing goes when the widget does.
    await show('天地玄黃');
    final last = drawn();
    await tester.pumpWidget(framed(const SizedBox.shrink()));
    expect(last.first.painter!.debugDisposed, isTrue);
  });

  testWidgets('a passage is laid out once, and again when it is asked anew', (
    tester,
  ) async {
    // A slot vertext made is the same object for as long as its layout is
    // kept, and a new one from every call: so whose slots are drawn says
    // whether vertext was asked again.
    Future<Slot> show(
      String text, {
      bool code = false,
      Progression progression = Progression.rightToLeft,
      double cell = 16,
    }) async {
      await tester.pumpWidget(
        framed(
          ChajiThemeScope(
            theme: ChajiTheme(cell: cell),
            child: ChajiText(text, code: code, progression: progression),
          ),
        ),
      );
      final box = tester
          .widgetList<ChajiColumn>(find.byType(ChajiColumn))
          .first
          .boxes
          .first;
      expect(box.extent, closeTo(cell, 0.01), reason: 'not measured anew');
      return box.slot;
    }

    // A new theme measures the slots again; it does not cut them again.
    final first = await show('山 川');
    expect(identical(await show('山 川', cell: 24), first), isTrue);

    // Each of the three things a layout is asked with asks for another.
    var last = first;
    for (final next in [
      () => show('山 河'),
      () => show('山 河', code: true),
      () => show('山 河', code: true, progression: Progression.leftToRight),
    ]) {
      final slot = await next();
      expect(identical(slot, last), isFalse);
      last = slot;
    }
  });

  testWidgets('a turned mark narrower than its cell is centred in it', (
    tester,
  ) async {
    // A turned slot runs down the column by the painter's width, not its
    // height. A fullwidth bracket fills its cell and nothing shows; a
    // half-width one is narrower, and drawn from the cell's head it would
    // hang from the top with the gap below.
    final boxes = boxesOf(tester, '甲(乙');
    final bracket = boxes[1];
    expect(bracket.slot.text, '(');
    expect(bracket.placement, ChajiPlacement.turned);
    expect(
      bracket.painter!.width,
      lessThan(bracket.extent),
      reason: 'the case this is about needs a mark narrower than its cell',
    );

    const offset = 40.0;
    final canvas = _Translations();
    bracket.paint(canvas, const ChajiTheme().columnPitch, offset);
    expect(
      canvas.last.dy,
      closeTo(offset + (bracket.extent - bracket.painter!.width) / 2, 0.01),
    );

    // And a fullwidth one, whose width is its cell, does not move at all.
    final full = boxesOf(tester, '甲（乙')[1];
    final there = _Translations();
    full.paint(there, const ChajiTheme().columnPitch, offset);
    expect(there.last.dy, closeTo(offset, 0.5));
    for (final box in boxes) {
      box.dispose();
    }
  });

  testWidgets(
    'the marks the page holds off a line head are held off a column head',
    (tester) async {
      // The page keeps a mark off a line's head two ways: a no-break group
      // for the marks its `may_not_start_a_line` names, and the browser's own
      // line breaking for the rest. chaji breaks its columns itself, so it
      // owes both. vertext reports a lone `？` as `neutral`, a `:` as
      // `vform`, and neither as a mark, so a rule reading the kinds let both
      // open a column.
      final columnsOf = columnsFor(tester);

      // The issue's own example: five cells, and the second column must not
      // open on the question mark.
      expect(await columnsOf('山川异域天？地', 5), <String>['山川异域', '天？地']);

      // The same for the half-width marks, the colon vertext turns, and the
      // double primes CLReq lists but no bracket table does.
      for (final mark in <String>[
        '！',
        '?',
        '!',
        ',',
        '.',
        ';',
        ':',
        '〞',
        '〟',
        // The half-width marks and the white square bracket, which vertext
        // classes as corner punctuation or as neutral.
        '｡',
        '､',
        '･',
        '〛',
        '｣',
      ]) {
        expect(await columnsOf('山川异域天$mark地', 5), <String>[
          '山川异域',
          '天$mark地',
        ], reason: '$mark opened a column');
      }

      // A connector mark, an interpunct and a solidus hold to what came
      // before them: the page's `joins`, which a bracket table does not
      // cover.
      for (final mark in <String>[
        '～',
        '〜',
        '~',
        '-',
        '–',
        '－',
        '·',
        '・',
        '‧',
        '/',
        '／',
      ]) {
        expect(await columnsOf('山川异域天$mark地', 5), <String>[
          '山川异域',
          '天$mark地',
        ], reason: '$mark opened a column');
      }

      // A lone `—` is a connector and holds; a pair of them is a dash, which
      // may open a column, and the rule below keeps that pair whole.
      expect(await columnsOf('山川异域天—地', 5), <String>['山川异域', '天—地']);

      // A run of them goes over whole with the character before it, whether
      // it repeats one mark or takes two in turn.
      expect(await columnsOf('山川异域天～～～地', 5), <String>['山川异域', '天～～～地']);
      expect(await columnsOf('山川异域～～～～地', 5), <String>['山川异', '域～～～～', '地']);
      expect(await columnsOf('山川异域天～·～·地', 5), <String>['山川异域', '天～·～·', '地']);
      // A dash after one may open a column, as a dash may anywhere.
      expect(await columnsOf('山川异～——地', 5), <String>['山川异～', '——地']);
      // One after a dash goes with the dash, and opens none.
      for (final mark in <String>['～', '·', '/']) {
        expect(await columnsOf('山川异——$mark地', 5), <String>[
          '山川异',
          '——$mark地',
        ], reason: '$mark opened a column');
      }

      // Eight at most: held whole, a run of any length could outrun the
      // column by as much. What is past the bound breaks where it falls.
      final run = '～' * 12;
      expect(await columnsOf('山川$run地', 5), <String>[
        '山',
        '川${'～' * 8}',
        '～～～～地',
      ]);
      // And with nothing before it to hold it, a line drawn with such marks
      // is as long as its author made it, and breaks like any text.
      expect(await columnsOf('$run地', 5), <String>['～' * 5, '～' * 5, '～～地']);
      expect(await columnsOf('山川 $run地', 5), <String>[
        '山川 ～～',
        '～' * 5,
        '～' * 5,
        '地',
      ]);

      // Nothing joins across a space: the page opens no group at one, and the
      // browser breaks after it.
      expect(await columnsOf('山川异域 / 地', 5), <String>['山川异域 ', '/ 地']);

      // An opening double prime may not close a column either, as
      // `may_not_end_a_line` has it: the mark goes over with what follows it
      // and the column gives up a cell. Without the rule the first column
      // would fill all five and end on the mark.
      expect(await columnsOf('山川异域〝甲', 5), <String>['山川异域', '〝甲']);

      // Nor may the half-width and the white square bracket.
      expect(await columnsOf('山川异域〚甲', 5), <String>['山川异域', '〚甲']);
      expect(await columnsOf('山川异域｢甲', 5), <String>['山川异域', '｢甲']);
    },
  );

  testWidgets('a dash and an ellipsis are one mark in two slots', (
    tester,
  ) async {
    // Each is two slots, and the page leaves holding them together to the
    // browser, which will not break inside either. Nothing breaks a column
    // for chaji, so the pair goes over whole.
    final columnsOf = columnsFor(tester);

    expect(await columnsOf('山川——地', 3), <String>['山川', '——地']);
    expect(await columnsOf('山川……地', 3), <String>['山川', '……地']);

    // A longer run goes over whole too, up to the bound of the connectors:
    // the browser breaks inside no run of them, but one held at any length
    // could outrun the column by as much.
    expect(await columnsOf('山川———地', 3), <String>['山川', '———', '地']);
    expect(await columnsOf('山川${'—' * 12}地', 5), <String>[
      '山川',
      '—' * 8,
      '————地',
    ]);
  });

  group('a space at a column\'s end', () {
    testWidgets('hangs past it, and opens no column', (tester) async {
      // Five characters fill the column, so the space has no room in it. On
      // the page it hangs past the line's end; opening the next column with
      // it would stand that column's first character half a cell down.
      final columnsOf = columnsFor(tester);
      expect(await columnsOf('山川异域天 地', 5), ['山川异域天 ', '地']);
      expect(await columnsOf('山川异域天   地', 5), ['山川异域天   ', '地']);
      // With room for it, it closes the column all the same.
      expect(await columnsOf('山川异域 天地', 5), ['山川异域 ', '天地']);
      // Words of bichig and Latin, which a space parts everywhere.
      expect(await columnsOf('ᠮᠣᠩᠭᠣᠯ ᠬᠡᠯᠡ', 1), ['ᠮᠣᠩᠭᠣᠯ ', 'ᠬᠡᠯᠡ']);
      expect(await columnsOf('山川异域天 gerel 地', 5), ['山川异域天 ', 'gerel 地']);
    });

    testWidgets('takes none of the column\'s length', (tester) async {
      final length = const ChajiTheme().cell * 5;
      Future<double> height(String text, {bool code = false}) async {
        await tester.pumpWidget(
          framed(
            Align(
              alignment: Alignment.topLeft,
              child: ChajiColumn(
                boxes: boxesOf(tester, text, code: code),
                length: length,
                code: code,
              ),
            ),
          ),
        );
        return tester.getSize(find.byType(ChajiColumn)).height;
      }

      expect(await height('山川异域天   '), closeTo(length, 0.01));
      // Between two characters it takes its half cell, as it always did, and
      // in code it is a cell of indentation wherever it stands.
      expect(await height('山川异域 天'), closeTo(length * 1.1, 0.01));
      expect(await height('山川异域天 ', code: true), closeTo(length * 1.2, 0.01));
    });

    testWidgets('does not part a mark from what it belongs to', (tester) async {
      final columnsOf = columnsFor(tester);
      for (final spaces in [' ', '  ', '\u3000', '\t']) {
        for (final mark in [...'）］」』】〛｣，。；：！？,.!?｡､”'.characters, '？！']) {
          expect(await columnsOf('山川异域天$spaces$mark地', 5), [
            '山川异域',
            '天$spaces$mark地',
          ], reason: '$mark opened a column');
          expect(await columnsOf('山川异域$spaces$mark地', 5), [
            '山川异',
            '域$spaces$mark地',
          ], reason: '$mark opened a column');
        }
        for (final mark in '（［「『【〚｢“'.characters) {
          expect(await columnsOf('山川异域$mark$spaces天地', 5), [
            '山川异域',
            '$mark$spaces天地',
          ], reason: '$mark closed a column');
        }
      }
      // The blank an exercise leaves to be filled in, between its brackets.
      expect(await columnsOf('山川是（    ）。天', 6), ['山川是', '（    ）。天']);
      // The bound on what goes over is eight marks after the character; the
      // spaces between them are not marks.
      const marks = ' ） 」 』 ） 」 』 ） 。';
      expect(await columnsOf('山川天$marks地', 13), ['山川', '天$marks', '地']);
    });

    testWidgets('parts them where nothing better can be done', (tester) async {
      // A blank longer than the column, and a column that would be left
      // empty: what follows the space begins the next column, rather than
      // being drawn as far past this one's end as the space is long.
      final columnsOf = columnsFor(tester);
      expect(await columnsOf('山（            ）。天', 5), [
        '山（            ',
        '）。天',
      ]);
      expect(await columnsOf('（          天地', 5), ['（          ', '天地']);
      expect(await columnsOf('天 ）。地', 2), ['天 ', '）。', '地']);
    });

    testWidgets('holds both sides together when it is a no-break space', (
      tester,
    ) async {
      final columnsOf = columnsFor(tester);
      for (final space in ['\u00a0', '\u2007', '\u202f']) {
        expect(await columnsOf('山川异域$space天地', 5), ['山川异', '域$space天地']);
        expect(await columnsOf('山川异域天$space地', 5), ['山川异域', '天$space地']);
        // No column holds the three, and they stay together: it is no place
        // to break even when there is no other.
        expect(await columnsOf('天$space地', 1), ['天$space地']);
      }
    });

    testWidgets('is indentation in code, and stays a cell of it', (
      tester,
    ) async {
      final columnsOf = columnsFor(tester);
      expect(await columnsOf('山川异域天 地', 5, code: true), ['山川异域天', ' 地']);
      expect(await columnsOf('山川异域 。地', 5, code: true), ['山川异域', ' 。地']);
      expect(await columnsOf('山川异（ 域', 5, code: true), ['山川异（ ', '域']);
      // Nor is it a place to break where nothing better is left, as a space
      // in prose is.
      expect(await columnsOf('山 。。。。。地', 5, code: true), ['山', ' 。。。。。', '地']);
    });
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

      // Two marks together go over together, and take the character they
      // belong to with them: carrying only the first would have left the
      // second at the head of the new column, which is the rule again.
      await tester.pumpWidget(
        framed(const ChajiText('山川甲）」'), size: Size(400, theme.cell * 4)),
      );
      final group = tester
          .widgetList<ChajiColumn>(find.byType(ChajiColumn))
          .toList();
      expect(group.length, 2);
      expect(group.first.boxes.map((b) => b.slot.text).join(), '山川');
      expect(group[1].boxes.map((b) => b.slot.text).join(), '甲）」');

      // A group that cannot be moved without emptying the column is set
      // where it falls and overruns: `山甲）」』` in three cells gives 山
      // and then the whole group, rather than a column of 甲 and one
      // opening on ）.
      await tester.pumpWidget(
        framed(const ChajiText('山甲）」』'), size: Size(400, theme.cell * 3)),
      );
      final overrun = tester
          .widgetList<ChajiColumn>(find.byType(ChajiColumn))
          .toList();
      expect(overrun.length, 2);
      expect(overrun.first.boxes.map((b) => b.slot.text).join(), '山');
      expect(overrun[1].boxes.map((b) => b.slot.text).join(), '甲）」』');

      // The largest group that still moves: a character and the eight marks
      // after it, which is the bound itself. The marks before it are not
      // counted.
      final columnsOf = columnsFor(tester);
      const eight = '）」』）」』）」';
      expect(await columnsOf('山甲$eight地', 9), ['山', '甲$eight', '地']);
      expect(await columnsOf('山“（甲$eight地', 11), ['山', '“（甲$eight', '地']);

      // Past the bound the group overruns, though a column would hold it.
      expect(await columnsOf('山川甲$eight』地', 11), ['山川甲$eight』', '地']);
      // As it does where moving it would leave an empty column.
      expect(await columnsOf('甲）」』）」', 5), ['甲）」』）」']);

      // A group no column could hold overruns as well: two cells, an
      // opening bracket and a word longer than the whole column. Breaking
      // would put 山 alone and the group in a column too short for it
      // anyway.
      await tester.pumpWidget(
        framed(const ChajiText('山（ᠮᠣᠩᠭᠣᠯ'), size: Size(400, theme.cell * 2)),
      );
      final wide = tester
          .widgetList<ChajiColumn>(find.byType(ChajiColumn))
          .toList();
      expect(wide.length, 1);
      expect(wide.single.boxes.map((b) => b.slot.text).join(), '山（ᠮᠣᠩᠭᠣᠯ');

      // And the other way, for a group of opening marks as well as one.
      await tester.pumpWidget(
        framed(const ChajiText('山（「甲'), size: Size(400, theme.cell * 3)),
      );
      final opened = tester
          .widgetList<ChajiColumn>(find.byType(ChajiColumn))
          .toList();
      expect(opened.length, 2);
      expect(opened.first.boxes.map((b) => b.slot.text).join(), '山');
      expect(opened[1].boxes.map((b) => b.slot.text).join(), '（「甲');

      // However many there are: the bound is on the marks after a character.
      const ten = '（「（「（「（「（「';
      expect(await columnsOf('山$ten甲', 11), ['山', '$ten甲']);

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

  testWidgets(
    'a scroll opens on the first column, whichever way the app runs',
    (tester) async {
      // A horizontal viewport starts at the side the ambient direction begins
      // on, and the columns run right to left inside it. Reversed in a
      // left-to-right application and not in a right-to-left one, the reader
      // opens on the first column either way.
      const long =
          '山川异域，风月同天。寄诸佛子，共结来缘。日月盈昃，辰宿列张。'
          '天地玄黄，宇宙洪荒。寒来暑往，秋收冬藏。闰余成岁，律吕调阳。'
          '云腾致雨，露结为霜。金生丽水，玉出昆冈。剑号巨阙，珠称夜光。';
      final passages = <(String, Progression)>[
        (long, Progression.rightToLeft),
        (_bichigPassage, Progression.leftToRight),
      ];
      for (final (passage, progression) in passages) {
        for (final direction in TextDirection.values) {
          // Inside the frame, not around it: a MaterialApp installs a
          // Directionality of its own, which would swallow one outside.
          await tester.pumpWidget(
            framed(
              Directionality(
                textDirection: direction,
                child: ChajiText(
                  passage,
                  progression: progression,
                  scrollable: true,
                ),
              ),
              size: _port,
            ),
          );
          final columns = find.byType(ChajiColumn);
          expect(tester.widgetList(columns).length, greaterThan(1));
          final first = tester.getRect(columns.first);
          final port = tester.getRect(find.byType(SingleChildScrollView));
          // The passage must be wider than what holds it, or the first column
          // is in view whichever way the viewport starts and this measures
          // nothing.
          expect(
            tester.getRect(find.byType(Row).last).width,
            greaterThan(port.width),
          );
          expect(
            first.left >= port.left - 0.01 && first.right <= port.right + 0.01,
            isTrue,
            reason:
                'the first column is outside the viewport in $direction: '
                '$first against $port',
          );
        }
      }
    },
  );

  testWidgets('a passage reaches a screen reader whole, and once', (
    tester,
  ) async {
    // Every column is painted, so without this a reader of the page by ear
    // is given nothing at all.
    final semantics = tester.ensureSemantics();
    const passage = '山川异域，风月同天。寄诸佛子，共结来缘。';
    await tester.pumpWidget(framed(const ChajiText(passage)));
    expect(find.bySemanticsLabel(passage), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('the gap between columns follows the system text size', (
    tester,
  ) async {
    // Every slot grows with the reader's setting; a column that kept the
    // theme's own pitch would have the columns touching at twice the size.
    const theme = ChajiTheme();
    await tester.pumpWidget(
      framed(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: const ChajiText('山川\n异域'),
        ),
      ),
    );
    final width = tester.getSize(find.byType(ChajiColumn).first).width;
    expect(width, closeTo(theme.columnPitch * 2, 0.01));
  });

  testWidgets('a run longer than a whole column still begins one', (
    tester,
  ) async {
    // Nothing has to move with it, so the break is taken: the word begins a
    // column of its own and overruns its end, rather than starting halfway
    // down the column before it.
    const theme = ChajiTheme();
    await tester.pumpWidget(
      framed(const ChajiText('山ᠮᠣᠩᠭᠣᠯ'), size: Size(400, theme.cell * 2)),
    );
    final columns = tester
        .widgetList<ChajiColumn>(find.byType(ChajiColumn))
        .toList();
    expect(columns.length, 2);
    expect(columns.first.boxes.single.slot.text, '山');
    expect(columns[1].boxes.single.slot.kind, SlotKind.mongolian);
    expect(columns[1].boxes.single.extent, greaterThan(theme.cell * 2));
  });

  testWidgets('a column holding a run longer than itself is as long as it', (
    tester,
  ) async {
    // Two cells of column and a bichig word longer than that. Given room,
    // the column's box is as long as the word, so a parent that clips to the
    // column does not cut the end off it. A parent that gives it less still
    // holds it to less, and the word runs past the strip, as it does on the
    // page.
    const theme = ChajiTheme();
    final length = theme.cell * 2;
    final run = ChajiSlotBox.measure(
      (layout('ᠮᠣᠩᠭᠣᠯ') as Vertical).columns.single.single,
      theme: theme,
      fonts: WabFonts.standard,
      color: const Color(0xFF24231F),
      textScale: 1,
      code: false,
    );
    expect(run.extent, greaterThan(length));
    await tester.pumpWidget(
      framed(
        Align(
          alignment: Alignment.topLeft,
          child: ChajiColumn(boxes: [run], length: length),
        ),
      ),
    );
    expect(
      tester.getSize(find.byType(ChajiColumn)).height,
      closeTo(run.extent, 0.01),
    );
  });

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

/// A canvas that remembers where it was asked to draw. The turned slot's
/// placement along the column is a translation, and a recorded one is
/// cheaper to read than a raster.
class _Translations implements Canvas {
  final List<Offset> translations = <Offset>[];

  Offset get last => translations.last;

  @override
  void translate(double dx, double dy) => translations.add(Offset(dx, dy));

  // Everything else a painter asks of a canvas is accepted and dropped.
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
