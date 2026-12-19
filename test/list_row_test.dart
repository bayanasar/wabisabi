import 'package:flutter/material.dart';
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
      matchesSemantics(
        label: '茶已盡',
        hasEnabledState: true,
        hasSelectedState: true,
      ),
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

  group('WabWidth', () {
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
}
