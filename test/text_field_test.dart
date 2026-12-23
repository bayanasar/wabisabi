import 'dart:ui' show SemanticsValidationResult;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show SemanticsNode;
import 'package:flutter_test/flutter_test.dart';
import 'package:wabisabi/wabisabi.dart';

Widget _app(Widget child) => MaterialApp(
      theme: WabTheme.materialTheme(),
      home: Scaffold(body: AutofillGroup(child: child)),
    );

void main() {
  testWidgets('autofill hints, keyboard and action reach the editable text',
      (tester) async {
    // The Cupertino form tells the platform of its hints by itself.
    await tester.pumpWidget(_app(Builder(
      builder: const WabTextFormField(
        autofillHints: [AutofillHints.username],
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.next,
        autocorrect: false,
        enableSuggestions: false,
      ).createMaterialWidget,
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

  // On macOS the kit draws the Cupertino form, which has tests of its own.
  final material = wabIsIos() ? 'these are of the Material form' : null;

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

  testWidgets('a field that a form finds wrong is marked invalid too',
      (tester) async {
    final form = GlobalKey<FormState>();
    await tester.pumpWidget(_app(Form(
      key: form,
      child: WabTextFormField(
        labelText: '名字',
        validator: (v) => (v ?? '').isEmpty ? '要填' : null,
      ),
    )));
    SemanticsValidationResult result() => tester
        .getSemantics(find.byType(EditableText))
        .getSemanticsData()
        .validationResult;
    expect(result(), isNot(SemanticsValidationResult.invalid));
    expect(form.currentState!.validate(), isFalse);
    await tester.pump();
    expect(find.text('要填'), findsOneWidget);
    expect(result(), SemanticsValidationResult.invalid);
    form.currentState!.reset();
    await tester.pump();
    expect(result(), isNot(SemanticsValidationResult.invalid));
  });

  testWidgets('a suffix stands at the middle of the field', (tester) async {
    await tester.pumpWidget(_app(Builder(
      builder: WabTextFormField(
        labelText: '密碼',
        suffix: WabTextLink(label: '顯示', onPressed: () {}),
      ).createMaterialWidget,
    )));
    final field = tester.getRect(find.byType(TextField));
    final link = tester.getRect(find.text('顯示'));
    // Not stretched to the slot, with its words at the top.
    expect(link.height, lessThan(field.height / 1.5));
    expect(link.center.dy, moreOrLessEquals(field.center.dy, epsilon: 1));
    expect(link.right, lessThanOrEqualTo(field.right));
    expect(link.left, greaterThan(field.center.dx));
  });

  group('on the Cupertino form', () {
    // Drawn on any host: the form the kit picks on iOS and macOS.
    Widget form(WabTextFormField field) =>
        _app(Builder(builder: field.createCupertinoWidget));

    testWidgets('an error is drawn in seal red, and marks the field',
        (tester) async {
      SemanticsNode node() => tester.getSemantics(find.byType(EditableText));
      SemanticsValidationResult result() =>
          node().getSemanticsData().validationResult;
      const said = '賬號或密碼不對，請再試一次，或者請管理員重設密碼';
      WabTextFormField field({String? error}) => WabTextFormField(
            labelText: '密碼',
            errorText: error,
            validator: (_) => '要填',
          );
      await tester.pumpWidget(form(field()));
      await tester.enterText(find.byType(EditableText), 'tea');
      final id = node().id;
      expect(result(), isNot(SemanticsValidationResult.invalid));

      await tester.pumpWidget(form(field(error: said)));
      await tester.pump();
      final error = tester.widget<Text>(find.text(said));
      final wab = WabTheme.of(tester.element(find.text(said)));
      expect(error.style?.color, wab.sealInkColor);
      expect(result(), SemanticsValidationResult.invalid);
      expect(node().id, id, reason: 'the same node, not a new one');
      expect(find.text('tea'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text(said)).dy,
        greaterThanOrEqualTo(
          tester.getBottomLeft(find.byType(EditableText)).dy,
        ),
      );

      await tester.pumpWidget(form(field()));
      await tester.pump();
      expect(find.text(said), findsNothing);
      expect(result(), isNot(SemanticsValidationResult.invalid));
      expect(node().id, id);
    });

    testWidgets('a field that a form finds wrong is marked invalid too',
        (tester) async {
      final key = GlobalKey<FormState>();
      await tester.pumpWidget(_app(Form(
        key: key,
        child: Builder(
          builder: WabTextFormField(
            labelText: '名字',
            validator: (v) => (v ?? '').isEmpty ? '要填' : null,
          ).createCupertinoWidget,
        ),
      )));
      SemanticsNode node() => tester.getSemantics(find.byType(EditableText));
      SemanticsValidationResult result() =>
          node().getSemanticsData().validationResult;
      final id = node().id;
      expect(result(), isNot(SemanticsValidationResult.invalid));
      expect(key.currentState!.validate(), isFalse);
      await tester.pump();
      expect(find.text('要填'), findsOneWidget);
      expect(result(), SemanticsValidationResult.invalid);
      expect(node().id, id, reason: 'the same node, not a new one');
      key.currentState!.reset();
      await tester.pump();
      expect(result(), isNot(SemanticsValidationResult.invalid));
    });

    testWidgets('its name, hint and text are in the kit\'s faces',
        (tester) async {
      await tester.pumpWidget(form(
        const WabTextFormField(labelText: '名字', hintText: '兩到十個字'),
      ));
      final kai =
          WabFonts.of(tester.element(find.byType(EditableText))).kaiFallback;
      for (final text in ['名字', '兩到十個字']) {
        expect(
          tester.widget<Text>(find.text(text)).style?.fontFamilyFallback,
          kai,
        );
      }
      expect(
        tester
            .widget<EditableText>(find.byType(EditableText))
            .style
            .fontFamilyFallback,
        kai,
      );
    });

    testWidgets('what the caller says is wrong holds up no form',
        (tester) async {
      final key = GlobalKey<FormState>();
      final field = WabTextFormField(
        labelText: '密碼',
        errorText: '密碼不對',
        validator: (v) => (v ?? '').isEmpty ? '要填' : null,
      );
      for (final draw in [
        field.createMaterialWidget,
        field.createCupertinoWidget,
      ]) {
        await tester.pumpWidget(_app(Form(
          key: key,
          child: Builder(key: UniqueKey(), builder: draw),
        )));
        expect(find.text('密碼不對'), findsOneWidget);
        expect(key.currentState!.validate(), isFalse);
        await tester.pumpAndSettle();
        expect(find.text('要填'), findsOneWidget);
        expect(find.text('密碼不對'), findsNothing);
        await tester.enterText(find.byType(EditableText), 'tea');
        expect(key.currentState!.validate(), isTrue);
        await tester.pumpAndSettle();
        expect(find.text('密碼不對'), findsOneWidget);
      }
    });

    testWidgets('a suffix sits inside the field, and can be pressed',
        (tester) async {
      var presses = 0;
      await tester.pumpWidget(form(WabTextFormField(
        labelText: '密碼',
        obscureText: true,
        suffix: WabTextLink(label: '顯示', onPressed: () => presses++),
      )));
      final wab = WabTheme.of(tester.element(find.text('顯示')));
      final box = find.byWidgetPredicate((w) =>
          w is DecoratedBox &&
          w.decoration is BoxDecoration &&
          (w.decoration as BoxDecoration).border != null &&
          (w.decoration as BoxDecoration).color ==
              wab.scratchColor.withValues(alpha: .58));
      final field = tester.getRect(box);
      expect(field.contains(tester.getCenter(find.text('顯示'))), isTrue);
      expect(
        field.contains(tester.getCenter(find.byType(EditableText))),
        isTrue,
      );
      await tester.tap(find.text('顯示'));
      expect(presses, 1);
    });
  });

  testWidgets('a multiline field says what is wrong with it', (tester) async {
    SemanticsNode node() => tester.getSemantics(find.byType(EditableText));
    await tester.pumpWidget(_app(
      const WabMultilineField(labelText: '正文', autofocus: true),
    ));
    await tester.pump();
    final id = node().id;
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus,
      isTrue,
    );
    await tester.pumpWidget(_app(
      const WabMultilineField(labelText: '正文', errorText: '太長'),
    ));
    await tester.pumpAndSettle();
    final wab = WabTheme.of(tester.element(find.text('太長')));
    expect(
      tester.widget<Text>(find.text('太長')).style?.color,
      wab.sealInkColor,
    );
    expect(
      node().getSemanticsData().validationResult,
      SemanticsValidationResult.invalid,
    );
    expect(node().id, id);
  });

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
