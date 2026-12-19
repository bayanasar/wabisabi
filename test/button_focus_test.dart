import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wabisabi/wabisabi.dart';

/// A field, then the button: Tab from the field has to land on the button.
Widget _form({required VoidCallback? onPressed}) => MaterialApp(
      theme: WabTheme.materialTheme(),
      home: Scaffold(
        body: Column(
          children: [
            const TextField(),
            WabButton(onPressed: onPressed, child: const Text('下一步')),
          ],
        ),
      ),
    );

Finder _ring() => find.descendant(
      of: find.byType(WabButton),
      matching: find.byWidgetPredicate(
        (w) =>
            w is DecoratedBox &&
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration).border != null,
      ),
    );

void main() {
  testWidgets('Tab reaches the button, Enter and Space press it',
      (tester) async {
    var presses = 0;
    await tester.pumpWidget(_form(onPressed: () => presses++));
    await tester.tap(find.byType(TextField));
    await tester.pump();

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(presses, 1);

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(presses, 2);
  });

  testWidgets('Enter presses it on the web shortcut map too', (tester) async {
    var presses = 0;
    // The app's whole map replaced by the web's two keys, so Enter cannot
    // fall through to the ActivateIntent the other platforms give it.
    await tester.pumpWidget(MaterialApp(
      theme: WabTheme.materialTheme(),
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.tab): NextFocusIntent(),
        SingleActivator(LogicalKeyboardKey.enter): ButtonActivateIntent(),
      },
      home: Scaffold(
        body: Column(
          children: [
            const TextField(),
            WabButton(
              onPressed: () => presses++,
              child: const Text('下一步'),
            ),
          ],
        ),
      ),
    ));
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(presses, 1);
  });

  testWidgets('a touch that starts with the focus shown still presses',
      (tester) async {
    var presses = 0;
    await tester.pumpWidget(_form(onPressed: () => presses++));
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(_ring(), findsOneWidget);
    // The innermost of the button's own widgets: rebuilt if anything around it
    // is.
    final region = tester.element(find
        .descendant(
          of: find.byType(WabButton),
          matching: find.byType(AnimatedContainer),
        )
        .last);

    // The touch turns the focus highlight off mid-press.
    final touch = await tester.startGesture(
      tester.getCenter(find.byType(WabButton)),
      kind: PointerDeviceKind.touch,
    );
    await tester.pump();
    await touch.up();
    await tester.pumpAndSettle();
    expect(presses, 1);
    expect(
      tester.element(find
          .descendant(
            of: find.byType(WabButton),
            matching: find.byType(AnimatedContainer),
          )
          .last),
      same(region),
      reason: 'showing or hiding the focus must not rebuild the button',
    );
  });

  testWidgets('a stretched button keeps its size when focused', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: WabTheme.materialTheme(),
      home: Scaffold(
        body: Column(
          children: [
            const TextField(),
            SizedBox(
              width: 240,
              height: 56,
              child: WabButton(
                kind: WabMaterialKind.wood,
                onPressed: () {},
                child: const Text('確認'),
              ),
            ),
          ],
        ),
      ),
    ));
    Size surface() => tester.getSize(find.descendant(
          of: find.byType(WabButton),
          matching: find.byType(AnimatedContainer),
        ));
    expect(surface(), const Size(240, 56));
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(_ring(), findsOneWidget);
    expect(surface(), const Size(240, 56));
  });

  testWidgets('a disabled button takes no focus and no key', (tester) async {
    await tester.pumpWidget(_form(onPressed: null));
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(_ring(), findsNothing);
    final focused = FocusManager.instance.primaryFocus?.context;
    expect(
      focused == null ||
          find
              .ancestor(
                  of: find.byElementPredicate((e) => e == focused),
                  matching: find.byType(WabButton))
              .evaluate()
              .isEmpty,
      isTrue,
    );
  });

  testWidgets('the focus shown is ruled round; a pointer alone is not',
      (tester) async {
    await tester.pumpWidget(_form(onPressed: () {}));
    await tester.tap(find.byType(WabButton));
    await tester.pumpAndSettle();
    expect(_ring(), findsNothing);

    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(_ring(), findsOneWidget);
  });

  testWidgets('a screen reader hears a button, named, enabled or not',
      (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_form(onPressed: () {}));
    expect(
      tester.getSemantics(find.byType(WabButton)),
      matchesSemantics(
        label: '下一步',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        hasTapAction: true,
        hasFocusAction: true,
      ),
    );

    // A fresh tree: toggling a live one leaves the framework's focus action
    // behind, on Material's own ElevatedButton too.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_form(onPressed: null));
    expect(
      tester.getSemantics(find.byType(WabButton)),
      matchesSemantics(
        label: '下一步',
        isButton: true,
        hasEnabledState: true,
        isEnabled: false,
      ),
    );
    handle.dispose();
  });
}
