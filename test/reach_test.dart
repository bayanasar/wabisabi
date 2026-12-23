import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wabisabi/wabisabi.dart';

/// A field, then [child]: Tab from the field has to land in it.
Future<void> _show(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(MaterialApp(
    theme: WabTheme.materialTheme(),
    home: Scaffold(
      body: Column(children: [const TextField(), child]),
    ),
  ));
  await tester.tap(find.byType(TextField).first);
  await tester.pump();
}

Future<void> _key(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pump();
}

/// What a screen reader has by [name], which has to be one thing.
SemanticsNode _node(Pattern name) =>
    find.semantics.byLabel(name).evaluate().single;

void main() {
  /// Each control with nothing but a press to it, by the name it is to have.
  final pressed = <String, Widget Function(VoidCallback? onPressed)>{
    '設定': (press) => WabTextButton(text: const Text('設定'), callback: press),
    '新增': (press) => WabFloatingActionButton(
          FloatingActionButton(
            onPressed: press,
            tooltip: '新增',
            child: const Icon(Icons.add),
          ),
        ),
    '收起': (press) =>
        WabNotice(title: '通知', dismissLabel: '收起', onDismiss: press),
  };

  for (final MapEntry(key: name, value: build) in pressed.entries) {
    testWidgets('$name: keys press it, and it is a button by name',
        (tester) async {
      var presses = 0;
      await _show(tester, build(() => presses++));
      expect(
        _node(name),
        isSemantics(isButton: true, isEnabled: true, hasTapAction: true),
      );
      await _key(tester, LogicalKeyboardKey.tab);
      await _key(tester, LogicalKeyboardKey.enter);
      await _key(tester, LogicalKeyboardKey.space);
      expect(presses, 2);
    });
  }

  testWidgets('a notice says how it is closed without being told',
      (tester) async {
    await _show(tester, WabNotice(title: '通知', onDismiss: () {}));
    expect(_node('Close'), isSemantics(isButton: true));
  });

  testWidgets('and has a name where the app has no Material localizations',
      (tester) async {
    await tester.pumpWidget(CupertinoApp(
      home: WabNotice(title: '通知', onDismiss: () {}),
    ));
    expect(_node('Close'), isSemantics(isButton: true));
  });

  testWidgets('a text button with nothing to do takes no focus',
      (tester) async {
    await _show(tester, const WabTextButton(text: Text('設定')));
    expect(
      _node('設定'),
      isSemantics(isButton: true, isEnabled: false, hasTapAction: false),
    );
    await _key(tester, LogicalKeyboardKey.tab);
    expect(
      Focus.of(tester.element(find.text('設定'))).hasPrimaryFocus,
      isFalse,
    );
  });

  testWidgets('a switch is one, by name, and keys turn it', (tester) async {
    var on = false;
    await _show(
      tester,
      StatefulBuilder(
        builder: (context, setState) => WabSwitch(
          value: on,
          label: '夜間',
          onChanged: (v) => setState(() => on = v),
        ),
      ),
    );
    Matcher turned(bool value) => isSemantics(
          hasToggledState: true,
          isToggled: value,
          isEnabled: true,
          hasTapAction: true,
        );
    expect(_node('夜間'), turned(false));
    await _key(tester, LogicalKeyboardKey.tab);
    await _key(tester, LogicalKeyboardKey.space);
    expect(on, isTrue);
    expect(_node('夜間'), turned(true));
    await tester.tap(find.text('夜間'));
    await tester.pump();
    expect(on, isFalse, reason: 'its label is part of it');
  });

  testWidgets('a checkbox and a radio button have their labels for names',
      (tester) async {
    bool? checked;
    int? chosen;
    await _show(
      tester,
      Column(
        children: [
          WabCheckbox(value: false, label: '複選', onChanged: (v) => checked = v),
          WabRadio<int>(
            value: 1,
            groupValue: 0,
            label: '單選',
            onChanged: (v) => chosen = v,
          ),
        ],
      ),
    );
    expect(
      _node('複選'),
      isSemantics(hasCheckedState: true, hasTapAction: true),
    );
    expect(
      _node('單選'),
      isSemantics(hasCheckedState: true, hasTapAction: true),
    );
    await tester.tap(find.text('複選'));
    await tester.tap(find.text('單選'));
    expect((checked, chosen), (true, 1));
  });

  testWidgets('a label longer than the room for it goes on below',
      (tester) async {
    const long = '收發郵件：替它的 agent 寫信、寄信、標記、移動和刪除';
    await _show(
      tester,
      SizedBox(
        width: 160,
        child: Column(
          children: [
            WabCheckbox(value: false, label: long, onChanged: (_) {}),
            WabSwitch(value: false, label: '短', onChanged: (_) {}),
          ],
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.text(long)).height,
      greaterThan(tester.getSize(find.text('短')).height * 2),
    );
  });

  testWidgets('a slider is moved by the arrows and says where it is',
      (tester) async {
    var value = 50.0;
    await _show(
      tester,
      StatefulBuilder(
        builder: (context, setState) => WabSlider(
          value: value,
          max: 200,
          label: '音量',
          onChanged: (v) => setState(() => value = v),
        ),
      ),
    );
    expect(
      _node('音量'),
      isSemantics(
        isSlider: true,
        value: '25%',
        increasedValue: '30%',
        decreasedValue: '20%',
        hasIncreaseAction: true,
        hasDecreaseAction: true,
      ),
    );
    await _key(tester, LogicalKeyboardKey.tab);
    await _key(tester, LogicalKeyboardKey.arrowRight);
    expect(value, 60);
    await _key(tester, LogicalKeyboardKey.arrowLeft);
    await _key(tester, LogicalKeyboardKey.arrowLeft);
    expect(value, 40);
    for (var i = 0; i < 6; i++) {
      await _key(tester, LogicalKeyboardKey.arrowLeft);
    }
    expect(value, 0, reason: 'and no further');
  });

  testWidgets('a search field keeps its name when something is written',
      (tester) async {
    await _show(
      tester,
      Builder(
        builder: const WabSearchField(hintText: '搜尋書名').createMaterialWidget,
      ),
    );
    final field = find.byType(EditableText).last;
    expect(tester.getSemantics(field), isSemantics(label: '搜尋書名'));
    final hint = tester.widget<Text>(find.text('搜尋書名'));
    final theme = Theme.of(tester.element(field));
    expect(hint.style?.fontSize, theme.textTheme.bodyLarge!.fontSize);
    expect(
      hint.style?.color,
      WabTheme.of(tester.element(field)).mutedColor,
    );
    await tester.enterText(field, '茶');
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(field),
      isSemantics(label: '搜尋書名', value: '茶', isTextField: true),
    );
  });

  testWidgets('a search field goes by the name it is given', (tester) async {
    await _show(
      tester,
      Builder(
        builder: const WabSearchField(hintText: '書名或作者', labelText: '搜尋')
            .createMaterialWidget,
      ),
    );
    final field = find.byType(EditableText).last;
    expect(tester.getSemantics(field), isSemantics(label: '搜尋'));
    await tester.enterText(field, '茶');
    await tester.pumpAndSettle();
    expect(tester.getSemantics(field), isSemantics(label: '搜尋', value: '茶'));
  });

  testWidgets('a label stands clear of its switch, whichever way it is read',
      (tester) async {
    for (final direction in TextDirection.values) {
      await _show(
        tester,
        Directionality(
          textDirection: direction,
          child: WabSwitch(value: true, label: '夜', onChanged: (_) {}),
        ),
      );
      final whole = tester.getRect(find.byType(WabSwitch));
      final label = tester.getRect(find.text('夜'));
      // The gap is on the side of the switch, and none is at the far end.
      expect(
        direction == TextDirection.ltr
            ? whole.right - label.right
            : label.left - whole.left,
        moreOrLessEquals(0),
        reason: '$direction',
      );
    }
  });

  testWidgets('a dropdown has a name, and says what is chosen', (tester) async {
    await _show(
      tester,
      WabDropdown<int>(
        value: 1,
        labelText: '茶',
        items: const {1: '煎茶', 2: '抹茶'},
        onChanged: (_) {},
      ),
    );
    expect(find.text('茶'), findsOneWidget);
    expect(
      _node(RegExp('茶\n煎茶')),
      isSemantics(isButton: true, hasTapAction: true),
    );
  });
}
