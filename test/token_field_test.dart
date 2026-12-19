import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wabisabi/wabisabi.dart';

/// A field that keeps what it is given, as a caller would.
class _Host extends StatefulWidget {
  const _Host({this.suggestions = const [], this.tone});

  final List<WabTokenSuggestion> suggestions;
  final WabTokenTone Function(String entry)? tone;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  final entries = <String>[];
  final typed = <String>[];

  @override
  Widget build(BuildContext context) => MaterialApp(
        theme: WabTheme.materialTheme(),
        home: Scaffold(
          body: Column(
            children: [
              WabTokenField(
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
                suggestions: widget.suggestions,
                removeLabel: (label) => 'Remove $label',
                onChanged: typed.add,
                onAdd: (e) => setState(() => entries.add(e)),
                onRemove: (i) => setState(() => entries.removeAt(i)),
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
}
