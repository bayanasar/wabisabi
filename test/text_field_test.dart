import 'dart:ui' show SemanticsValidationResult;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wabisabi/wabisabi.dart';

Widget _app(Widget child) => MaterialApp(
      theme: WabTheme.materialTheme(),
      home: Scaffold(body: AutofillGroup(child: child)),
    );

void main() {
  testWidgets('autofill hints, keyboard and action reach the editable text',
      (tester) async {
    await tester.pumpWidget(_app(const WabTextFormField(
      autofillHints: [AutofillHints.username],
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
      autocorrect: false,
      enableSuggestions: false,
    )));
    final editable = tester.widget<EditableText>(find.byType(EditableText));
    expect(editable.autofillHints, [AutofillHints.username]);
    expect(editable.keyboardType, TextInputType.emailAddress);
    expect(editable.textInputAction, TextInputAction.next);
    expect(editable.autocorrect, isFalse);
    expect(editable.enableSuggestions, isFalse);
  });

  testWidgets('the controller holds the text, Enter submits it',
      (tester) async {
    final controller = TextEditingController(text: 'wangfang@acme.com');
    addTearDown(controller.dispose);
    String? submitted;
    await tester.pumpWidget(_app(WabTextFormField(
      controller: controller,
      textInputAction: TextInputAction.done,
      onFieldSubmitted: (v) => submitted = v,
    )));
    expect(find.text('wangfang@acme.com'), findsOneWidget);
    await tester.showKeyboard(find.byType(EditableText));
    await tester.testTextInput.receiveAction(TextInputAction.done);
    expect(submitted, 'wangfang@acme.com');
  });

  testWidgets('the focus node is the one given', (tester) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    await tester.pumpWidget(_app(WabTextFormField(focusNode: node)));
    node.requestFocus();
    await tester.pump();
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).focusNode,
      same(node),
    );
    expect(node.hasFocus, isTrue);
  });

  // The Material form: on macOS the kit draws the Cupertino one, which has no
  // error or suffix slot.
  final material = wabIsIos() ? 'the Cupertino form has no such slot' : null;

  testWidgets('label and error are drawn, in seal red, and read out',
      skip: material != null, (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_app(const WabTextFormField(
      labelText: '賬號',
      errorText: '賬號或密碼不對',
    )));
    final error = tester.widget<Text>(find.text('賬號或密碼不對'));
    final context = tester.element(find.byType(WabTextFormField));
    expect(error.style?.color, WabTheme.of(context).sealColor);

    final node = tester.getSemantics(find.byType(EditableText));
    expect(node.label, contains('賬號'));
    expect(
      tester.semantics.find(find.text('賬號或密碼不對')).label,
      '賬號或密碼不對',
    );
    handle.dispose();
  });

  testWidgets('a suffix sits inside the field', skip: material != null,
      (tester) async {
    await tester.pumpWidget(_app(const WabTextFormField(
      obscureText: true,
      suffix: Text('顯示'),
    )));
    final field = tester.getRect(find.byType(TextField));
    final suffix = tester.getRect(find.text('顯示'));
    expect(field.contains(suffix.center), isTrue);
  });

  testWidgets('on the Cupertino form the label names the field',
      (tester) async {
    final handle = tester.ensureSemantics();
    // Drawn on any host: the form the kit picks on iOS and macOS.
    await tester.pumpWidget(_app(Builder(
      builder: (context) => const WabTextFormField(labelText: '賬號')
          .createCupertinoWidget(context),
    )));
    expect(find.text('賬號'), findsOneWidget);
    expect(
        tester.getSemantics(find.byType(EditableText)).label, contains('賬號'));
    handle.dispose();
  });

  testWidgets('a long error wraps under a narrow field, not cut short',
      (tester) async {
    const error = '賬號應寫成 名字@域名，例如 someone@example.com，'
        '不要有空格，也不要寫成網址';
    await tester.pumpWidget(_app(const SizedBox(
      width: 200,
      child: WabTextFormField(labelText: '賬號', errorText: error),
    )));
    expect(tester.getSize(find.text(error)).height,
        greaterThan(2 * WabType.label));
  }, skip: wabIsIos());

  testWidgets('a field with an error is marked invalid to a screen reader',
      (tester) async {
    final handle = tester.ensureSemantics();
    SemanticsValidationResult result() => tester
        .getSemantics(find.byType(EditableText))
        .getSemanticsData()
        .validationResult;
    int id() => tester.getSemantics(find.byType(EditableText)).id;
    await tester.pumpWidget(_app(const WabTextFormField(labelText: '密碼')));
    expect(result(), isNot(SemanticsValidationResult.invalid));
    final node = id();
    await tester.pumpWidget(
      _app(const WabTextFormField(labelText: '密碼', errorText: '不對')),
    );
    expect(result(), SemanticsValidationResult.invalid);
    expect(id(), node, reason: 'the same node, not a new one');
    await tester.pumpWidget(_app(const WabTextFormField(labelText: '密碼')));
    expect(result(), isNot(SemanticsValidationResult.invalid));
    expect(id(), node);
    handle.dispose();
  }, skip: wabIsIos());

  testWidgets('a multiline field takes a controller, a name, and grows', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final text = TextEditingController(text: '一行');
    addTearDown(text.dispose);
    await tester.pumpWidget(MaterialApp(
      theme: WabTheme.materialTheme(),
      home: Scaffold(
        body: WabMultilineField(
          controller: text,
          labelText: '正文',
          minLines: 1,
          maxLines: null,
        ),
      ),
    ));
    expect(find.text('一行'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('正文')), findsOneWidget);
    final short = tester.getSize(find.byType(WabMultilineField)).height;
    text.text = List.filled(8, '一行').join('\n');
    await tester.pump();
    expect(
      tester.getSize(find.byType(WabMultilineField)).height,
      greaterThan(short * 2),
    );
    semantics.dispose();
  });

  testWidgets('a multiline field takes the focus node it is given', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(MaterialApp(
      theme: WabTheme.materialTheme(),
      home: Scaffold(body: WabMultilineField(focusNode: focus)),
    ));
    focus.requestFocus();
    await tester.pump();
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).focusNode,
      same(focus),
    );
    expect(focus.hasFocus, isTrue);
  });
}
