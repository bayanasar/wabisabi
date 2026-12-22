import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wabisabi/wabisabi.dart';

Widget _page(Widget child, {double width = 400}) => MaterialApp(
      theme: WabTheme.materialTheme(),
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: width, child: child),
        ),
      ),
    );

TextStyle _styleOf(WidgetTester tester, String text) {
  final rich = tester.widget<RichText>(
    find.descendant(of: find.text(text), matching: find.byType(RichText)),
  );
  return rich.text.style!;
}

void main() {
  testWidgets('a tap, Enter and Space each press it once', (tester) async {
    var presses = 0;
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(_page(WabListRow(
      title: const Text('雨前'),
      focusNode: focus,
      onTap: () => presses++,
    )));
    await tester.tap(find.byType(WabListRow));
    expect(presses, 1);
    focus.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    expect(presses, 3);
  });

  testWidgets('Tab reaches pressable rows only', (tester) async {
    await tester.pumpWidget(_page(Column(children: [
      WabListRow(title: const Text('一'), onTap: () {}),
      const WabListRow(title: Text('二')),
      WabListRow(title: const Text('三'), onTap: () {}),
    ])));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    final focused = FocusManager.instance.primaryFocus!.context!;
    expect(
      find.descendant(
        of: find.byWidget(focused.findAncestorWidgetOfExactType<WabListRow>()!),
        matching: find.text('三'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a screen reader hears one selected button with its texts',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_page(WabListRow(
      title: const Text('雨前'),
      subtitle: const Text('新茶已到'),
      trailing: const Text('九時'),
      selected: true,
      onTap: () {},
    )));
    expect(
      tester.getSemantics(find.byType(WabListRow)),
      matchesSemantics(
        label: '雨前\n新茶已到\n九時',
        isButton: true,
        isSelected: true,
        hasSelectedState: true,
        isEnabled: true,
        hasEnabledState: true,
        isFocusable: true,
        hasTapAction: true,
        hasFocusAction: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('not pressable without onTap: not a button, not focusable',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_page(const WabListRow(title: Text('茶已盡'))));
    expect(
      tester.getSemantics(find.byType(WabListRow)),
      // And not one that is off: there is nothing to press.
      matchesSemantics(label: '茶已盡', hasSelectedState: true),
    );
    semantics.dispose();
  });

  testWidgets('sets the title heavier when emphasised, texts to one line',
      (tester) async {
    await tester.pumpWidget(_page(Column(children: [
      const WabListRow(title: Text('新'), subtitle: Text('副')),
      const WabListRow(title: Text('舊'), emphasised: true),
    ])));
    expect(_styleOf(tester, '新').fontWeight, FontWeight.w400);
    expect(_styleOf(tester, '舊').fontWeight, FontWeight.w700);
    expect(_styleOf(tester, '新').fontSize, WabType.body);
    expect(_styleOf(tester, '副').fontSize, WabType.gloss);
    final title = tester.widget<RichText>(
      find.descendant(of: find.text('新'), matching: find.byType(RichText)),
    );
    expect(title.maxLines, 1);
    expect(title.overflow, TextOverflow.ellipsis);
  });

  testWidgets('a long title ends in an ellipsis in a narrow row',
      (tester) async {
    await tester.pumpWidget(_page(
      WabListRow(
        title: Text('很长的标题' * 20),
        trailing: const Text('昨日'),
        onTap: () {},
      ),
      width: 200,
    ));
    expect(tester.takeException(), isNull);
  });

  /// The row's three layers, outermost first: edge, fill, focus.
  List<BoxDecoration> layers(WidgetTester tester, Finder row) => tester
      .widgetList<DecoratedBox>(
        find.descendant(of: row, matching: find.byType(DecoratedBox)),
      )
      .take(3)
      .map((d) => d.decoration as BoxDecoration)
      .toList();

  testWidgets('selected: a sheet under it and a seal edge at its start', (
    tester,
  ) async {
    await tester.pumpWidget(_page(Column(children: [
      WabListRow(title: const Text('選'), selected: true, onTap: () {}),
      WabListRow(title: const Text('否'), onTap: () {}),
    ])));
    final wab = WabTheme.of(tester.element(find.byType(WabListRow).first));
    final on = layers(tester, find.byType(WabListRow).first);
    final off = layers(tester, find.byType(WabListRow).last);
    final edge = on[0].border! as BorderDirectional;
    expect(edge.start.color, wab.sealColor);
    expect(on[1].color, wab.surfaceColor);
    expect((off[0].border! as BorderDirectional).start, BorderSide.none);
    expect(off[1].color, isNull);
  });

  testWidgets('the seal edge follows the reading start, right to left', (
    tester,
  ) async {
    await tester.pumpWidget(_page(Directionality(
      textDirection: TextDirection.rtl,
      child: WabListRow(
        title: const Text('عنوان'),
        selected: true,
        onTap: () {},
      ),
    )));
    final row = find.byType(WabListRow);
    final wab = WabTheme.of(tester.element(row));
    // Directional, so Flutter paints `start` on the right in RTL; a
    // physical left border would stay on the left.
    final edge = layers(tester, row)[0].border!;
    expect(edge, isA<BorderDirectional>());
    expect((edge as BorderDirectional).start.color, wab.sealColor);
    expect(edge.end, BorderSide.none);
  });

  testWidgets('a pointer washes a pressable row, not one without onTap', (
    tester,
  ) async {
    await tester.pumpWidget(_page(Column(children: [
      WabListRow(title: const Text('可'), onTap: () {}),
      const WabListRow(title: Text('不可')),
    ])));
    // As on a desktop: highlights follow a pointer and a keyboard.
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
    addTearDown(
      () => FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.automatic,
    );
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.text('可')));
    await tester.pump();
    expect(layers(tester, find.byType(WabListRow).first)[1].color, isNotNull);
    await mouse.moveTo(tester.getCenter(find.text('不可')));
    await tester.pump();
    expect(layers(tester, find.byType(WabListRow).first)[1].color, isNull);
    expect(layers(tester, find.byType(WabListRow).last)[1].color, isNull);
  });

  testWidgets('the focus, shown from the keyboard, is ruled round it', (
    tester,
  ) async {
    await tester.pumpWidget(_page(
      WabListRow(title: const Text('焦'), onTap: () {}),
    ));
    final row = find.byType(WabListRow);
    expect(layers(tester, row)[2].border, isNull);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    final wab = WabTheme.of(tester.element(row));
    expect((layers(tester, row)[2].border! as Border).top.color, wab.textColor);
  });

  testWidgets('leading and trailing: muted gloss, regular, one line', (
    tester,
  ) async {
    await tester.pumpWidget(_page(WabListRow(
      leading: const WabSealMark(text: '茶', size: 28),
      title: const Text('題'),
      subtitle: const Text('副'),
      trailing: const Text('後'),
      onTap: () {},
    )));
    expect(find.byType(WabSealMark), findsOneWidget);
    final wab = WabTheme.of(tester.element(find.byType(WabListRow)));
    for (final text in ['副', '後']) {
      final style = _styleOf(tester, text);
      expect(style.color, wab.mutedColor, reason: text);
      expect(style.fontSize, WabType.gloss, reason: text);
      expect(style.fontWeight, FontWeight.w400, reason: text);
    }
    expect(_styleOf(tester, '題').fontWeight, FontWeight.w400);
  });

  testWidgets('a long trailing note is cut short, the title keeps room', (
    tester,
  ) async {
    await tester.pumpWidget(_page(
      WabListRow(
        leading: const WabSealMark(text: '茶', size: 28),
        title: const Text('雨前龍井'),
        trailing: const Text('二〇二六年十二月十九日下午九時三十分'),
        onTap: () {},
      ),
      width: 220,
    ));
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.text('雨前龍井')).width, greaterThan(40));
  });

  group('WabWidth', () {
    testWidgets('of reads the window’s width, not its height', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(700, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      late WabWidth seen;
      await tester.pumpWidget(Builder(builder: (context) {
        seen = WabWidth.of(context);
        return const SizedBox();
      }));
      expect(seen, WabWidth.medium);
    });

    test('steps at 600 and 1200', () {
      expect(WabWidth.forWidth(400), WabWidth.compact);
      expect(WabWidth.forWidth(599.9), WabWidth.compact);
      expect(WabWidth.forWidth(600), WabWidth.medium);
      expect(WabWidth.forWidth(1199.9), WabWidth.medium);
      expect(WabWidth.forWidth(1200), WabWidth.expanded);
    });
  });

  testWidgets('panes take their widths and share the rest, ruled apart',
      (tester) async {
    await tester.pumpWidget(_page(
      SizedBox(
        height: 100,
        child: WabPanes(panes: [
          WabPane(width: 100, child: Container(key: const Key('a'))),
          WabPane(child: Container(key: const Key('b'))),
          WabPane(flex: 2, child: Container(key: const Key('c'))),
        ]),
      ),
      width: 400,
    ));
    final rule = WabRuleFrame.ruleWidth(WabRuleKind.thin);
    final rest = 400 - 100 - 2 * rule;
    expect(tester.getSize(find.byKey(const Key('a'))).width, 100);
    expect(tester.getSize(find.byKey(const Key('b'))).width,
        moreOrLessEquals(rest / 3));
    expect(tester.getSize(find.byKey(const Key('c'))).width,
        moreOrLessEquals(rest * 2 / 3));
    expect(tester.getSize(find.byKey(const Key('a'))).height, 100);
  });

  testWidgets('a screen reader reads one pane to its end, then the next', (
    tester,
  ) async {
    Widget rows(String pane) => Column(children: [
          for (var i = 1; i <= 3; i++)
            SizedBox(height: 40, child: Text('$pane$i')),
        ]);
    await tester.pumpWidget(_page(
      SizedBox(
        height: 200,
        child: WabPanes(panes: [
          WabPane(width: 100, child: rows('a')),
          WabPane(child: rows('b')),
        ]),
      ),
      width: 400,
    ));
    expect(
      tester.semantics
          .simulatedAccessibilityTraversal()
          .map((node) => node.label)
          .where((label) => label.isNotEmpty),
      ['a1', 'a2', 'a3', 'b1', 'b2', 'b3'],
    );
  });

  testWidgets('a row with no trailing note can be sized by its content', (
    tester,
  ) async {
    await tester.pumpWidget(MaterialApp(
      theme: WabTheme.materialTheme(),
      home: Scaffold(
        body: Center(
          child: IntrinsicWidth(
            child: WabListRow(title: const Text('In a dialog'), onTap: () {}),
          ),
        ),
      ),
    ));
    expect(tester.takeException(), isNull);
  });
}
