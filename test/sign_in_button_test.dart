import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wabisabi/wabisabi.dart';

Widget _app(Widget child, {bool dark = false}) => MaterialApp(
      theme: WabTheme.materialTheme(lightTheme: !dark),
      home: Scaffold(body: Center(child: child)),
    );

const _mark = SizedBox.square(dimension: 10, key: Key('mark'));

void main() {
  testWidgets('a press reaches onPressed', (tester) async {
    var presses = 0;
    await tester.pumpWidget(_app(
      WabSignInButton(label: '用 X 登錄', onPressed: () => presses++),
    ));
    await tester.tap(find.byType(WabSignInButton));
    expect(presses, 1);
  });

  testWidgets('loading ignores presses, keeps its width, and says so',
      (tester) async {
    final handle = tester.ensureSemantics();
    var presses = 0;
    Widget button(bool loading) => _app(WabSignInButton(
          label: '用 X 登錄',
          mark: _mark,
          loading: loading,
          loadingLabel: '登錄中',
          onPressed: () => presses++,
        ));
    await tester.pumpWidget(button(false));
    final idle = tester.getSize(find.byType(WabSignInButton));

    await tester.pumpWidget(button(true));
    expect(tester.getSize(find.byType(WabSignInButton)), idle);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byKey(const Key('mark')), findsNothing);

    await tester.tap(find.byType(WabSignInButton));
    expect(presses, 0);
    // On the button's own node, where a screen reader is.
    expect(
      tester.getSemantics(find.byType(WabButton)),
      matchesSemantics(
        label: '用 X 登錄',
        value: '登錄中',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        isLiveRegion: true,
        hasTapAction: true,
        hasFocusAction: true,
      ),
    );
    // Busy, not unavailable: not faded as a disabled button is.
    final opacity = tester.widget<AnimatedOpacity>(find.descendant(
      of: find.byType(WabSignInButton),
      matching: find.byType(AnimatedOpacity),
    ));
    expect(opacity.opacity, 1.0);
    handle.dispose();
  });

  testWidgets('expanded, the label is centred in the whole button',
      (tester) async {
    for (final mark in [null, _mark]) {
      await tester.pumpWidget(_app(SizedBox(
        width: 360,
        child: WabSignInButton(
          label: '用 X 登錄',
          mark: mark,
          expand: true,
          onPressed: () {},
        ),
      )));
      final button = tester.getRect(find.byType(WabSignInButton));
      expect(button.width, 360);
      final label = tester.getCenter(find.text('用 X 登錄'));
      expect((label.dx - button.center.dx).abs(), lessThan(0.5),
          reason: '$mark');
    }
  });

  testWidgets('starting to load keeps the focus on the button', (tester) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    Widget button(bool loading) => _app(Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const TextField(),
            WabSignInButton(
              label: '用 X 登錄',
              focusNode: node,
              loading: loading,
              loadingLabel: '登錄中',
              onPressed: () {},
            ),
          ],
        ));
    await tester.pumpWidget(button(false));
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(node.hasFocus, isTrue);
    final state = tester.state(find.byType(WabButton));

    await tester.pumpWidget(button(true));
    expect(node.hasFocus, isTrue);
    expect(tester.state(find.byType(WabButton)), same(state));
    await tester.pumpWidget(button(false));
    expect(tester.state(find.byType(WabButton)), same(state));
  });

  testWidgets('a pointer that leaves while loading does not leave it lifted',
      (tester) async {
    var loading = false;
    late StateSetter set;
    await tester.pumpWidget(_app(StatefulBuilder(builder: (context, setState) {
      set = setState;
      return WabSignInButton(
        label: '用 X 登錄',
        loading: loading,
        onPressed: () => setState(() => loading = true),
      );
    })));
    Matrix4 transform() => tester
        .widget<AnimatedContainer>(find.descendant(
          of: find.byType(WabSignInButton),
          matching: find.byType(AnimatedContainer),
        ))
        .transform!;
    final resting = transform();

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.byType(WabSignInButton)));
    await tester.pump();
    expect(transform(), isNot(resting), reason: 'hover lifts it');
    await mouse.down(tester.getCenter(find.byType(WabSignInButton)));
    await mouse.up();
    await tester.pump();
    expect(loading, isTrue);

    await mouse.moveTo(Offset.zero);
    await tester.pump();
    set(() => loading = false);
    await tester.pump();
    expect(transform(), resting);
  });

  testWidgets('loading with no onPressed is busy, not faded', (tester) async {
    await tester.pumpWidget(_app(const WabSignInButton(
      label: '用 X 登錄',
      loading: true,
    )));
    final opacity = tester.widget<AnimatedOpacity>(find.descendant(
      of: find.byType(WabSignInButton),
      matching: find.byType(AnimatedOpacity),
    ));
    expect(opacity.opacity, 1.0);
  });

  testWidgets('the label is centred, mark or no mark', (tester) async {
    for (final mark in [null, _mark]) {
      await tester.pumpWidget(_app(
        WabSignInButton(label: '用 X 登錄', mark: mark, onPressed: () {}),
      ));
      final button = tester.getCenter(find.byType(WabSignInButton));
      final label = tester.getCenter(find.text('用 X 登錄'));
      expect((label.dx - button.dx).abs(), lessThan(0.5), reason: '$mark');
    }
  });

  testWidgets('each size is one rung larger, and the slot follows it',
      (tester) async {
    final heights = <double>[];
    for (final size in WabSignInSize.values) {
      await tester.pumpWidget(_app(WabSignInButton(
        label: '用 X 登錄',
        size: size,
        mark: _mark,
        onPressed: () {},
      )));
      heights.add(tester.getSize(find.byType(WabSignInButton)).height);
      final markBox = tester.getSize(find
          .ancestor(
            of: find.byKey(const Key('mark')),
            matching: find.byType(SizedBox),
          )
          .first);
      expect(markBox.width, closeTo(WabSignInButton.slotSize(size), 0.01));
      expect(
        tester.widget<Text>(find.text('用 X 登錄')).style?.fontSize,
        WabSignInButton.typeSize(size),
      );
    }
    expect(heights[0], lessThan(heights[1]));
    expect(heights[1], lessThan(heights[2]));
  });

  testWidgets('disabled, it is a disabled button to a screen reader',
      (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_app(const WabSignInButton(label: '用 X 登錄')));
    expect(
      tester.getSemantics(find.byType(WabSignInButton)),
      matchesSemantics(
        label: '用 X 登錄',
        isButton: true,
        hasEnabledState: true,
        isEnabled: false,
      ),
    );
    handle.dispose();
  });

  testWidgets('it draws in the dark theme as in the light', (tester) async {
    for (final dark in [false, true]) {
      await tester.pumpWidget(_app(
        WabSignInButton(label: '用 X 登錄', mark: _mark, onPressed: () {}),
        dark: dark,
      ));
      expect(tester.takeException(), isNull);
      final text = tester.widget<DefaultTextStyle>(find
          .ancestor(
            of: find.text('用 X 登錄'),
            matching: find.byType(DefaultTextStyle),
          )
          .first);
      final context = tester.element(find.byType(WabSignInButton));
      expect(text.style.color, WabTheme.of(context).textColor);
    }
  });
}
