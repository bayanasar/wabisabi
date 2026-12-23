import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wabisabi/wabisabi.dart';

/// A field that keeps what it is given, as a caller would.
class _Host extends StatefulWidget {
  const _Host({
    super.key,
    this.suggestions = const [],
    this.tone,
    this.fresh = false,
    this.direction = TextDirection.ltr,
    this.splitOn = WabTokenField.separators,
    this.keyboardType,
  });

  final TextDirection direction;
  final Set<String> splitOn;
  final TextInputType? keyboardType;

  final List<WabTokenSuggestion> suggestions;

  /// Hands the field a new list of the same suggestions each build, as a
  /// caller filtering in build does.
  final bool fresh;
  final WabTokenTone Function(String entry)? tone;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  final entries = <String>[];
  final typed = <String>[];

  /// Builds again with nothing changed, as an unrelated change would.
  void rebuild() => setState(() {});

  @override
  Widget build(BuildContext context) => MaterialApp(
        theme: WabTheme.materialTheme(),
        home: Scaffold(
          body: Column(
            children: [
              Directionality(
                textDirection: widget.direction,
                child: WabTokenField(
                  splitOn: widget.splitOn,
                  keyboardType: widget.keyboardType,
                  labelText: 'To',
                  tokens: [
                    for (final e in entries)
                      WabToken(
                        e,
                        tone: widget.tone?.call(e) ?? WabTokenTone.plain,
                        note: widget.tone?.call(e) == WabTokenTone.error
                            ? 'outside'
                            : null,
                      ),
                  ],
                  suggestions: widget.fresh
                      ? [...widget.suggestions]
                      : widget.suggestions,
                  removeLabel: (label) => 'Remove $label',
                  onChanged: typed.add,
                  onAdd: (e) => setState(() => entries.add(e)),
                  onRemove: (i) => setState(() => entries.removeAt(i)),
                ),
              ),
              const TextField(key: Key('next')),
            ],
          ),
        ),
      );
}

_HostState _host(WidgetTester tester) =>
    tester.state<_HostState>(find.byType(_Host));

Finder get _input => find.descendant(
      of: find.byType(WabTokenField),
      matching: find.byType(EditableText),
    );

void main() {
  testWidgets('a separator, Enter and leaving the field each make a token',
      (tester) async {
    await tester.pumpWidget(const _Host());
    await tester.enterText(_input, 'a@x.com,');
    await tester.pump();
    expect(_host(tester).entries, ['a@x.com']);
    await tester.enterText(_input, 'b@x.com');
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();
    expect(_host(tester).entries, ['a@x.com', 'b@x.com']);
    await tester.enterText(_input, 'c@x.com');
    await tester.tap(find.byKey(const Key('next')));
    await tester.pump();
    expect(_host(tester).entries, ['a@x.com', 'b@x.com', 'c@x.com']);
    expect(tester.widget<EditableText>(_input).controller.text, isEmpty);
  });

  testWidgets('pasted text with separators makes several, keeps the rest',
      (tester) async {
    await tester.pumpWidget(const _Host());
    await tester.enterText(_input, '王芳；li@x.com、 ,,d@x');
    await tester.pump();
    expect(_host(tester).entries, ['王芳', 'li@x.com']);
    expect(tester.widget<EditableText>(_input).controller.text, 'd@x');
    expect(_host(tester).typed.last, 'd@x');
  });

  testWidgets('Backspace in an empty field takes out the last token',
      (tester) async {
    await tester.pumpWidget(const _Host());
    await tester.enterText(_input, 'a,b,');
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pump();
    expect(_host(tester).entries, ['a']);
  });

  testWidgets('Backspace held to clear what is typed takes no token',
      (tester) async {
    await tester.pumpWidget(const _Host());
    await tester.enterText(_input, 'a,b,');
    await tester.pump();
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.backspace);
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.backspace);
    await tester.pump();
    expect(_host(tester).entries, ['a', 'b']);
  });

  for (final (direction, back, on) in [
    (
      TextDirection.ltr,
      LogicalKeyboardKey.arrowLeft,
      LogicalKeyboardKey.arrowRight,
    ),
    (
      TextDirection.rtl,
      LogicalKeyboardKey.arrowRight,
      LogicalKeyboardKey.arrowLeft,
    ),
  ]) {
    testWidgets('${direction.name}: the arrows lead to each token\'s button',
        (tester) async {
      await tester.pumpWidget(_Host(direction: direction));
      await tester.enterText(_input, 'a,b,c,d,');
      await tester.pump();
      Future<void> press(LogicalKeyboardKey key) async {
        await tester.sendKeyEvent(key);
        await tester.pump();
        await tester.pump();
      }

      bool typing() => tester.widget<EditableText>(_input).focusNode.hasFocus;
      expect(typing(), isTrue);
      await press(back);
      expect(typing(), isFalse);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Remove d')),
        isSemantics(isButton: true, isFocused: true, hasTapAction: true),
      );
      await press(back);
      await press(back);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Remove b')),
        isSemantics(isFocused: true),
      );
      await press(LogicalKeyboardKey.enter);
      expect(_host(tester).entries, ['a', 'c', 'd']);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Remove c')),
        isSemantics(isFocused: true),
        reason: 'the next is in its place',
      );
      await press(on);
      await press(LogicalKeyboardKey.delete);
      expect(_host(tester).entries, ['a', 'c']);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Remove c')),
        isSemantics(isFocused: true),
        reason: 'there is none after it',
      );
      await press(on);
      expect(typing(), isTrue);
      await press(back);
      await press(LogicalKeyboardKey.escape);
      expect(typing(), isTrue);
      await press(back);
      await press(back);
      await press(back);
      await press(LogicalKeyboardKey.backspace);
      await press(LogicalKeyboardKey.space);
      expect(_host(tester).entries, isEmpty);
      expect(typing(), isTrue, reason: 'there is nothing else to be on');
    });
  }

  testWidgets('a key held on a token\'s button removes that one alone',
      (tester) async {
    for (final key in [
      LogicalKeyboardKey.enter,
      LogicalKeyboardKey.space,
      LogicalKeyboardKey.backspace,
      LogicalKeyboardKey.delete,
    ]) {
      await tester.pumpWidget(_Host(key: UniqueKey()));
      await tester.enterText(_input, 'a,b,c,');
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      await tester.sendKeyDownEvent(key);
      await tester.pump();
      await tester.sendKeyRepeatEvent(key);
      await tester.sendKeyRepeatEvent(key);
      await tester.sendKeyUpEvent(key);
      await tester.pump();
      expect(_host(tester).entries, ['a', 'b'], reason: key.keyLabel);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Remove b')),
        isSemantics(isFocused: true),
        reason: 'the one before, not the field it came from',
      );
    }
  });

  testWidgets('a press on a token\'s button leaves the person typing',
      (tester) async {
    await tester.pumpWidget(const _Host());
    await tester.enterText(_input, 'a,b,');
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Remove a'));
    await tester.pump();
    expect(_host(tester).entries, ['b']);
    expect(tester.widget<EditableText>(_input).focusNode.hasFocus, isTrue);
  });

  testWidgets('the arrows are the text\'s while there is some', (tester) async {
    await tester.pumpWidget(const _Host());
    await tester.enterText(_input, 'a,b');
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    expect(tester.widget<EditableText>(_input).focusNode.hasFocus, isTrue);
    expect(_host(tester).entries, ['a']);
  });

  testWidgets('Tab goes to the field and on, not to every token',
      (tester) async {
    await tester.pumpWidget(const _Host());
    await tester.enterText(_input, 'a,b,');
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    final next = find.descendant(
      of: find.byKey(const Key('next')),
      matching: find.byType(EditableText),
    );
    expect(tester.widget<EditableText>(next).focusNode.hasFocus, isTrue);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shift);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(tester.widget<EditableText>(_input).focusNode.hasFocus, isTrue);
    // The tokens are before the field: back from it there is nothing, so on
    // to the last again.
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shift);
    await tester.pump();
    expect(tester.widget<EditableText>(next).focusNode.hasFocus, isTrue);
  });

  testWidgets('the focus is ruled round the whole token, not over its words',
      (tester) async {
    await tester.pumpWidget(const _Host());
    await tester.enterText(_input, 'ada,b,');
    await tester.pump();
    final rules = find.descendant(
      of: find.byType(WabTokenField),
      matching: find.byWidgetPredicate((w) =>
          w is Positioned &&
          w.child is IgnorePointer &&
          (w.child as IgnorePointer).child is DecoratedBox),
    );
    expect(rules, findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    final ruled = tester.getRect(find.descendant(
      of: rules,
      matching: find.byType(DecoratedBox),
    ));
    final word = tester.getRect(find.text('ada'));
    expect(ruled.left, lessThan(word.left));
    expect(
      ruled.right,
      greaterThan(tester.getRect(find.byIcon(Icons.close).first).right),
    );
    expect(ruled.right, lessThan(tester.getRect(find.text('b')).left));
  });

  testWidgets('a separator may be any character', (tester) async {
    await tester.pumpWidget(const _Host(splitOn: {'\u{1F539}'}));
    await tester.enterText(_input, 'ada\u{1F539}bo\u{1F539}cy');
    await tester.pump();
    expect(_host(tester).entries, ['ada', 'bo']);
    expect(_host(tester).typed.last, 'cy');
  });

  testWidgets('a name keeps its spaces where they do not separate',
      (tester) async {
    await tester.pumpWidget(const _Host(
      splitOn: WabTokenField.separatorsButSpaces,
      keyboardType: TextInputType.name,
    ));
    await tester.enterText(_input, 'Ada Lovelace，盧\u3000仝, ');
    await tester.pump();
    expect(_host(tester).entries, ['Ada Lovelace', '盧\u3000仝']);
    await tester.enterText(_input, 'Mary Ann,Charles Bab');
    await tester.pump();
    expect(_host(tester).entries, ['Ada Lovelace', '盧\u3000仝', 'Mary Ann']);
    expect(
      tester.widget<EditableText>(_input).controller.text,
      'Charles Bab',
      reason: 'the name being typed is whole',
    );
    expect(
      tester.widget<EditableText>(_input).keyboardType,
      TextInputType.name,
    );
  });

  testWidgets('a token’s button removes it, and says so to a screen reader',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_Host(
      tone: (e) =>
          e.contains('gmail') ? WabTokenTone.error : WabTokenTone.plain,
    ));
    await tester.enterText(_input, 'a@x.com,b@gmail.com,');
    await tester.pump();
    expect(find.bySemanticsLabel('b@gmail.com, outside'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Remove a@x.com'));
    await tester.pump();
    expect(_host(tester).entries, ['b@gmail.com']);
    semantics.dispose();
  });

  testWidgets('a marked token is ruled in seal red; an error lies on it',
      (tester) async {
    await tester.pumpWidget(_Host(
      tone: (e) => switch (e) {
        'w' => WabTokenTone.warning,
        'e' => WabTokenTone.error,
        _ => WabTokenTone.plain,
      },
    ));
    await tester.enterText(_input, 'p,w,e,');
    await tester.pump();
    final wab = WabTheme.of(tester.element(find.byType(WabTokenField)));
    BoxDecoration chip(String label) => tester
        .widget<Container>(
          find
              .ancestor(of: find.text(label), matching: find.byType(Container))
              .first,
        )
        .decoration! as BoxDecoration;
    expect((chip('p').border! as Border).top.color, wab.lineColor);
    expect((chip('w').border! as Border).top.color, wab.sealColor);
    expect(chip('w').color, wab.surfaceColor);
    expect(chip('e').color, wab.sealColor);
  });

  testWidgets('suggestions: arrows move, Enter chooses, Escape leaves',
      (tester) async {
    const offered = [
      WabTokenSuggestion(label: '王芳', value: 'wangfang@acme.com'),
      WabTokenSuggestion(label: '李军', value: 'lijun@acme.com'),
    ];
    await tester.pumpWidget(const _Host(suggestions: offered));
    await tester.tap(_input);
    await tester.enterText(_input, 'a');
    await tester.pump();
    expect(find.text('李军'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    final rows =
        tester.widgetList<WabListRow>(find.byType(WabListRow)).toList();
    expect(rows.map((r) => r.selected), [true, false], reason: 'wraps round');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(_host(tester).entries, ['wangfang@acme.com']);
    expect(tester.widget<EditableText>(_input).focusNode.hasFocus, isTrue);
    await tester.enterText(_input, 'l');
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(find.text('李军'), findsNothing);
  });

  testWidgets('a tap on a suggestion chooses it', (tester) async {
    await tester.pumpWidget(const _Host(suggestions: [
      WabTokenSuggestion(label: '陈静', value: 'chenjing@acme.com', detail: '设计'),
    ]));
    await tester.tap(_input);
    await tester.enterText(_input, 'c');
    await tester.pump();
    await tester.tap(find.text('陈静'));
    await tester.pump();
    expect(_host(tester).entries, ['chenjing@acme.com']);
  });

  testWidgets('Enter with no suggestion chosen adds what is typed',
      (tester) async {
    await tester.pumpWidget(const _Host(suggestions: [
      WabTokenSuggestion(label: '陈静', value: 'chenjing@acme.com'),
    ]));
    await tester.tap(_input);
    await tester.enterText(_input, 'zz@acme.com');
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();
    expect(_host(tester).entries, ['zz@acme.com']);
  });

  testWidgets('a token longer than the field is cut short, not overflowed', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        theme: WabTheme.materialTheme(),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 200,
              child: WabTokenField(
                tokens: const [
                  WabToken('a-rather-long-address@example.org'),
                ],
                onAdd: (_) {},
                onRemove: (_) {},
                removeLabel: (l) => 'Remove $l',
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    // The remove button is still on screen, inside the field.
    final field = tester.getRect(find.byType(WabTokenField));
    final close = tester.getRect(find.byIcon(Icons.close));
    expect(field.contains(close.centerRight - const Offset(1, 0)), isTrue);
  });

  group('as reviewed', () {
    const people = [
      WabTokenSuggestion(label: '陈静', value: 'chenjing@x.com'),
      WabTokenSuggestion(label: '刘洋', value: 'liuyang@x.com'),
    ];

    testWidgets('a mouse choosing a suggestion adds only it', (tester) async {
      await tester.pumpWidget(const _Host(suggestions: people));
      await tester.tap(_input);
      await tester.enterText(_input, 'c');
      await tester.pump();
      await tester.tap(find.text('陈静'), kind: PointerDeviceKind.mouse);
      await tester.pump();
      expect(_host(tester).entries, ['chenjing@x.com']);
    });

    testWidgets('a mouse removing a token keeps what is being typed', (
      tester,
    ) async {
      await tester.pumpWidget(const _Host());
      await tester.enterText(_input, 'a@x.com,');
      await tester.pump();
      await tester.enterText(_input, 'b@x');
      await tester.pump();
      await tester.tap(find.byIcon(Icons.close), kind: PointerDeviceKind.mouse);
      await tester.pump();
      expect(_host(tester).entries, isEmpty);
      expect(tester.widget<EditableText>(_input).controller.text, 'b@x');
    });

    testWidgets('a screen reader can press a token\'s remove button', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(const _Host());
      await tester.enterText(_input, 'a@x.com,');
      await tester.pump();
      tester.semantics.tap(find.semantics.byLabel('Remove a@x.com'));
      await tester.pump();
      expect(_host(tester).entries, isEmpty);
      semantics.dispose();
    });

    testWidgets('the field is named to a screen reader where text goes', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(const _Host());
      expect(tester.getSemantics(_input).label, contains('To'));
      semantics.dispose();
    });

    testWidgets('a suggestion chosen by Enter is not chosen again', (
      tester,
    ) async {
      await tester.pumpWidget(const _Host(suggestions: people));
      await tester.tap(_input);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      await tester.enterText(_input, '蘇軾');
      // The key, then the action an input method sends with it.
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pump();
      expect(_host(tester).entries, ['chenjing@x.com', '蘇軾']);
    });

    testWidgets('after Escape, Enter adds what is typed', (tester) async {
      await tester.pumpWidget(const _Host(suggestions: people));
      await tester.tap(_input);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.enterText(_input, '蘇軾');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pump();
      expect(_host(tester).entries, ['蘇軾']);
    });

    testWidgets('Numpad Enter chooses as Enter does', (tester) async {
      await tester.pumpWidget(const _Host(suggestions: people));
      await tester.tap(_input);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.numpadEnter);
      await tester.pump();
      expect(_host(tester).entries, ['chenjing@x.com']);
    });

    testWidgets('suggestions shrunk in place are no crash', (tester) async {
      final offered = [...people];
      await tester.pumpWidget(_Host(suggestions: offered));
      await tester.tap(_input);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      offered.removeLast();
      _host(tester).rebuild();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('Escape holds while the same suggestions come again', (
      tester,
    ) async {
      await tester.pumpWidget(const _Host(suggestions: people, fresh: true));
      await tester.enterText(_input, 'a@x.com,');
      await tester.pump();
      expect(find.text('陈静'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(find.text('陈静'), findsNothing);
      _host(tester).rebuild();
      await tester.pump();
      expect(find.text('陈静'), findsNothing, reason: 'a new list, the same');
      // Left and come back to: offered again.
      await tester.tap(find.byKey(const Key('next')));
      await tester.pump();
      await tester.tap(_input);
      await tester.pump();
      expect(find.text('陈静'), findsOneWidget);
    });

    testWidgets('pinyin being composed is not split at its spaces', (
      tester,
    ) async {
      await tester.pumpWidget(const _Host());
      await tester.tap(_input);
      await tester.pump();
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'wang fang',
          selection: TextSelection.collapsed(offset: 9),
          composing: TextRange(start: 0, end: 9),
        ),
      );
      await tester.pump();
      expect(_host(tester).entries, isEmpty);
      expect(tester.widget<EditableText>(_input).controller.text, 'wang fang');
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: '王芳 ',
          selection: TextSelection.collapsed(offset: 3),
        ),
      );
      await tester.pump();
      expect(_host(tester).entries, ['王芳']);
    });

    testWidgets('an ideographic space and a Windows line break separate', (
      tester,
    ) async {
      await tester.pumpWidget(const _Host());
      await tester.enterText(_input, '王芳\u3000李軍\u3000');
      await tester.pump();
      await tester.enterText(_input, 'a@x.com\r\nb@x.com\r\n');
      await tester.pump();
      expect(_host(tester).entries, ['王芳', '李軍', 'a@x.com', 'b@x.com']);
    });

    testWidgets('emptied by Backspace, the field shows its hint again', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: WabTheme.materialTheme(),
          home: Scaffold(
            body: WabTokenField(
              tokens: const [],
              hintText: 'Add',
              onAdd: (_) {},
              onRemove: (_) {},
              removeLabel: (l) => 'Remove $l',
            ),
          ),
        ),
      );
      InputDecorator outer() => tester.widget<InputDecorator>(
            find
                .descendant(
                  of: find.byType(WabTokenField),
                  matching: find.byType(InputDecorator),
                )
                .first,
          );
      await tester.enterText(_input, 'a');
      await tester.pump();
      expect(outer().isEmpty, isFalse);
      await tester.enterText(_input, '');
      await tester.pump();
      expect(outer().isEmpty, isTrue);
    });
  });

  group('as reviewed again', () {
    const people = [
      WabTokenSuggestion(label: '陈静', value: 'chenjing@x.com'),
      WabTokenSuggestion(label: '刘洋', value: 'liuyang@x.com'),
    ];

    testWidgets('a pasted list, one entry a line, makes a token each', (
      tester,
    ) async {
      await tester.pumpWidget(const _Host());
      await tester.enterText(_input, 'a@x.com\nb@x.com\nc@x');
      await tester.pump();
      expect(_host(tester).entries, ['a@x.com', 'b@x.com']);
      expect(tester.widget<EditableText>(_input).controller.text, 'c@x');
    });

    testWidgets('Enter adds what is typed, and makes no line', (
      tester,
    ) async {
      await tester.pumpWidget(const _Host());
      await tester.tap(_input);
      await tester.enterText(_input, 'a@x.com');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(_host(tester).entries, ['a@x.com']);
      expect(tester.widget<EditableText>(_input).controller.text, isEmpty);
      expect(tester.binding.focusManager.primaryFocus,
          tester.widget<EditableText>(_input).focusNode);
    });

    testWidgets('Enter after choosing a suggestion chooses nothing more', (
      tester,
    ) async {
      await tester.pumpWidget(const _Host(suggestions: people));
      await tester.tap(_input);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(_host(tester).entries, ['chenjing@x.com']);
    });

    testWidgets('a highlight is gone once the field is left', (tester) async {
      await tester.pumpWidget(const _Host(suggestions: people));
      await tester.tap(_input);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      await tester.tap(find.byKey(const Key('next')));
      await tester.pump();
      await tester.tap(_input);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(_host(tester).entries, isEmpty);
    });

    testWidgets('a choice shows at once, though the caller does not build', (
      tester,
    ) async {
      final added = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: WabTheme.materialTheme(),
          home: Scaffold(
            body: WabTokenField(
              tokens: const [],
              suggestions: people,
              removeLabel: (l) => l,
              onAdd: added.add,
              onRemove: (_) {},
            ),
          ),
        ),
      );
      await tester.tap(_input);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      bool lit() => tester
          .widgetList<WabListRow>(find.byType(WabListRow))
          .any((r) => r.selected);
      expect(lit(), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(added, ['chenjing@x.com']);
      expect(lit(), isFalse);
    });

    testWidgets('what an input method leaves, composing ended, is split', (
      tester,
    ) async {
      await tester.pumpWidget(const _Host());
      await tester.showKeyboard(_input);
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'a@x.com,b',
          selection: TextSelection.collapsed(offset: 9),
          composing: TextRange(start: 0, end: 9),
        ),
      );
      await tester.pump();
      expect(_host(tester).entries, isEmpty, reason: 'still composing');
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'a@x.com,b',
          selection: TextSelection.collapsed(offset: 9),
        ),
      );
      await tester.pump();
      expect(_host(tester).entries, ['a@x.com']);
      expect(tester.widget<EditableText>(_input).controller.text, 'b');
    });

    testWidgets('the field\'s name is said once', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(const _Host());
      expect(find.bySemanticsLabel('To'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('Enter while an input method composes is left to it', (
      tester,
    ) async {
      var submitted = 0;
      final added = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: WabTheme.materialTheme(),
          home: Scaffold(
            body: CallbackShortcuts(
              // A dialog's Enter, around the field.
              bindings: {
                const SingleActivator(LogicalKeyboardKey.enter): () =>
                    submitted++,
              },
              child: WabTokenField(
                tokens: const [],
                removeLabel: (l) => l,
                onAdd: added.add,
                onRemove: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.showKeyboard(_input);
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'wang fang',
          selection: TextSelection.collapsed(offset: 9),
          composing: TextRange(start: 0, end: 9),
        ),
      );
      await tester.pump();
      // Not handled by Flutter: the input method has it.
      expect(await tester.sendKeyEvent(LogicalKeyboardKey.enter), isFalse);
      await tester.pump();
      expect(added, isEmpty);
      expect(submitted, 0, reason: 'nor the dialog\'s');
      expect(tester.widget<EditableText>(_input).controller.text, 'wang fang');
    });

    testWidgets('Control, Meta or Alt with Enter is the page\'s shortcut', (
      tester,
    ) async {
      var sent = 0;
      final added = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: WabTheme.materialTheme(),
          home: Scaffold(
            body: CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.enter, control: true):
                    () => sent++,
                const SingleActivator(LogicalKeyboardKey.enter, meta: true):
                    () => sent++,
                const SingleActivator(LogicalKeyboardKey.enter, alt: true):
                    () => sent++,
              },
              child: WabTokenField(
                tokens: const [],
                removeLabel: (l) => l,
                onAdd: added.add,
                onRemove: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.tap(_input);
      await tester.enterText(_input, 'a@x.com');
      for (final mod in [
        LogicalKeyboardKey.controlLeft,
        LogicalKeyboardKey.metaLeft,
        LogicalKeyboardKey.altLeft,
      ]) {
        await tester.sendKeyDownEvent(mod);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.sendKeyUpEvent(mod);
        await tester.pump();
      }
      expect(sent, 3);
      expect(added, isEmpty);
    });

    testWidgets(
        'the hint is back after Enter, though the caller does not '
        'build', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: WabTheme.materialTheme(),
          home: Scaffold(
            body: WabTokenField(
              tokens: const [],
              hintText: 'Add',
              removeLabel: (l) => l,
              // Refused, and nothing built again.
              onAdd: (_) {},
              onRemove: (_) {},
            ),
          ),
        ),
      );
      InputDecorator outer() => tester.widget<InputDecorator>(
            find
                .descendant(
                  of: find.byType(WabTokenField),
                  matching: find.byType(InputDecorator),
                )
                .first,
          );
      await tester.tap(_input);
      await tester.enterText(_input, 'nobody');
      await tester.pump();
      expect(outer().isEmpty, isFalse);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(outer().isEmpty, isTrue);
    });
  });
}
