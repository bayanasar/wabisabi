import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wabisabi/wabisabi.dart';

Widget _app(VoidCallback? onPressed) => MaterialApp(
      theme: WabTheme.materialTheme(),
      home: Scaffold(
        body: Column(
          children: [
            const TextField(),
            WabTextLink(label: '換一個', onPressed: onPressed),
          ],
        ),
      ),
    );

TextStyle _style(WidgetTester tester) =>
    tester.widget<Text>(find.text('換一個')).style!;

void main() {
  testWidgets('a tap, Enter and Space press it', (tester) async {
    var presses = 0;
    await tester.pumpWidget(_app(() => presses++));
    await tester.tap(find.text('換一個'));
    expect(presses, 1);
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    expect(presses, 3);
  });

  testWidgets('focus turns the underline to ink and rules it round',
      (tester) async {
    await tester.pumpWidget(_app(() {}));
    final wab = WabTheme.of(tester.element(find.byType(WabTextLink)));
    expect(_style(tester).decoration, TextDecoration.underline);
    expect(_style(tester).decorationColor, wab.lineColor);
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(_style(tester).decorationColor, wab.textColor);
    expect(
      find.descendant(
        of: find.byType(WabTextLink),
        matching: find.byType(DecoratedBox),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a screen reader hears a button; disabled it is muted',
      (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_app(() {}));
    expect(
      tester.getSemantics(find.byType(WabTextLink)),
      matchesSemantics(
        label: '換一個',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        hasTapAction: true,
        hasFocusAction: true,
      ),
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_app(null));
    final wab = WabTheme.of(tester.element(find.byType(WabTextLink)));
    expect(_style(tester).color, wab.mutedColor);
    expect(_style(tester).decoration, TextDecoration.none);
    expect(
      tester.getSemantics(find.byType(WabTextLink)),
      matchesSemantics(
        label: '換一個',
        isButton: true,
        hasEnabledState: true,
        isEnabled: false,
      ),
    );
    handle.dispose();
  });

  testWidgets('a theme style sizes the link but keeps its underline and mute',
      (tester) async {
    Future<TextStyle> styled(VoidCallback? onPressed) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(MaterialApp(
        theme: WabTheme.materialTheme(),
        home: Builder(
          builder: (context) => WabTextLink(
            label: '換一個',
            // A theme style carries decoration none and a colour.
            style: Theme.of(context).textTheme.bodySmall,
            onPressed: onPressed,
          ),
        ),
      ));
      return _style(tester);
    }

    final enabled = await styled(() {});
    final context = tester.element(find.byType(WabTextLink));
    expect(enabled.decoration, TextDecoration.underline);
    expect(enabled.fontSize, Theme.of(context).textTheme.bodySmall!.fontSize);
    final disabled = await styled(null);
    expect(
      disabled.color,
      WabTheme.of(tester.element(find.byType(WabTextLink))).mutedColor,
    );
  });

  testWidgets('a face the caller names is kept; kai only by default',
      (tester) async {
    Future<TextStyle> styled(TextStyle? style) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(MaterialApp(
        theme: WabTheme.materialTheme(),
        home: WabTextLink(label: '換一個', style: style, onPressed: () {}),
      ));
      return _style(tester);
    }

    const mono = ['Mono A', 'Mono B'];
    expect(
      (await styled(const TextStyle(fontFamilyFallback: mono)))
          .fontFamilyFallback,
      mono,
    );
    // A style that does not inherit is not merged: kai is still its default.
    expect(
      (await styled(const TextStyle(inherit: false, fontSize: 20)))
          .fontFamilyFallback,
      WabFonts.of(tester.element(find.byType(WabTextLink))).kaiFallback,
    );
    final plain = await styled(null);
    expect(
      plain.fontFamilyFallback,
      WabFonts.of(tester.element(find.byType(WabTextLink))).kaiFallback,
    );
  });

  testWidgets('a packaged style keeps no broken chain, as drawn in a page',
      (tester) async {
    // What is drawn: the theme's text style merged in, as on any page.
    Future<List<String>?> drawn(TextStyle style) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(MaterialApp(
        theme: WabTheme.materialTheme(),
        home: Scaffold(
          body: WabTextLink(label: '換一個', style: style, onPressed: () {}),
        ),
      ));
      final text = tester.widget<RichText>(find.descendant(
        of: find.byType(WabTextLink),
        matching: find.byType(RichText),
      ));
      return text.text.style!.fontFamilyFallback;
    }

    final packaged = await drawn(
      const TextStyle(fontFamily: 'Brand', package: 'brand_kit'),
    );
    expect(
      packaged ?? const <String>[],
      isNot(contains(startsWith('packages/brand_kit/'))),
    );
    // The kit's own families are named whole, not made with package:.
    final kai =
        WabFonts.of(tester.element(find.byType(WabTextLink))).kaiFallback;
    expect(await drawn(const TextStyle(fontFamily: kWabMonoFamily)), kai);
  });
}
