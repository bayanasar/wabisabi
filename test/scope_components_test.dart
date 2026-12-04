import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wabisabi/wabisabi.dart';

/// Every component that sets a face of its own, each with Chinese in it.
List<Widget> _components() => [
      const WabStatusBadge('事'),
      const WabBanner(title: '事', subtitle: '事'),
      for (final kind in WabMaterialKind.values)
        WabButton(kind: kind, onPressed: () {}, child: const Text('事')),
      const WabTextButton(text: Text('事')),
      const WabCollectionCard(
        icon: Icon(Icons.add),
        title: '事',
        description: '事',
      ),
      const WabEditorialBanner(
        brand: '事',
        kitLabel: '事',
        title: '事',
        subtitle: '事',
        motto: '事',
      ),
      const WabMultilineField(hintText: '事'),
      WabDropdown<int>(value: 1, items: const {1: '事'}, onChanged: (_) {}),
      const WabNotice(title: '事', message: '事'),
      const WabPanel(title: '事', child: Text('事')),
      const WabProfileHeader(name: '事', subtitle: '事'),
      const WabNavItem(label: '事'),
      const WabVerticalTag(text: '事'),
      const WabWarningText(text: '事'),
      const WabSealText('事'),
    ];

/// Every family the drawn text names, first or as a fallback.
Set<String> _facesNamed(WidgetTester tester) {
  final faces = <String>{};
  void add(TextStyle? style) {
    if (style == null) return;
    if (style.fontFamily case final family?) faces.add(family);
    faces.addAll(style.fontFamilyFallback ?? const []);
  }

  for (final rich in tester.widgetList<RichText>(find.byType(RichText))) {
    rich.text.visitChildren((span) {
      add(span.style);
      return true;
    });
  }
  for (final field in tester.widgetList<EditableText>(
    find.byType(EditableText),
  )) {
    add(field.style);
  }
  return faces;
}

Future<void> _pump(WidgetTester tester, {required bool simplified}) async {
  await tester.binding.setSurfaceSize(const Size(800, 4000));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: WabTheme.materialTheme(),
      home: WabTypographyScope(
        simplified: simplified,
        child: Material(
          child: SingleChildScrollView(
            child: Column(children: _components()),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  const zhengKai = 'packages/wabisabi/WabZhengKai';

  testWidgets('the components draw Simplified text in one face', (
    tester,
  ) async {
    await _pump(tester, simplified: true);

    expect(
        WabFonts.of(tester.element(find.text('事').first)), WabFonts.simplified);
    expect(_facesNamed(tester), isNot(contains(zhengKai)));
  });

  testWidgets('and Traditional text in 正楷 first, as before', (tester) async {
    await _pump(tester, simplified: false);

    expect(
        WabFonts.of(tester.element(find.text('事').first)), WabFonts.standard);
    expect(_facesNamed(tester), contains(zhengKai));
  });
}
