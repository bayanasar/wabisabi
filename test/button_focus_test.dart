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
    await tester.pumpWidget(
      Shortcuts(
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.enter): ButtonActivateIntent(),
        },
        child: _form(onPressed: () => presses++),
      ),
    );
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(presses, 1);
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
