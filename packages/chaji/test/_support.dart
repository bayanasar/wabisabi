import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:chaji/chaji.dart';
import 'package:wabisabi/wabisabi.dart';

/// Loads the faces a column is measured in: the kit's, from the kit beside
/// this package, and this package's bichig face.
///
/// A test that leaves them out draws the test harness's own blank face, in
/// which every glyph is a box of one width — which is to say it would pass
/// whatever the layout did.
Future<void> loadFaces() async {
  Future<void> load(String family, String path) async {
    final bytes = File(path).readAsBytesSync();
    await (FontLoader(
      family,
    )..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)))).load();
  }

  // 正楷 draws the Han; 文楷 behind it draws what the cut leaves out and the
  // Latin, which 正楷 has none of. Both under the names the kit asks for,
  // and with every tier its chains name: a family the test engine does not
  // know is not skipped but drawn in the harness's boxes.
  await load(kWabKaiFamily, '../../assets/fonts/WabZhengKai-Regular.ttf');
  await load(kWabHansKaiFamily, '../../assets/fonts/WabKai-Regular.ttf');
  for (final tier in const [
    'WabZhengKaiCommon',
    'WabKaiCommon',
    'WabKaiLatin',
  ]) {
    await load(
      'packages/wabisabi/$tier',
      '../../assets/fonts/$tier-Regular.ttf',
    );
  }
  await load(
    ChajiTheme.bundledBichigFamily,
    'assets/fonts/ChajiBichig-Regular.ttf',
  );
}

/// The widget under a Material app with the theme chaji expects.
Widget framed(Widget child, {Size size = const Size(400, 320)}) => MaterialApp(
  theme: ChajiTheme.materialTheme(),
  home: Scaffold(
    body: Center(
      child: SizedBox(width: size.width, height: size.height, child: child),
    ),
  ),
);

/// Paints [widget] and returns its pixels, so a test can say what landed
/// where rather than that a build did not throw.
Future<Uint8List> pixelsOf(WidgetTester tester, Widget widget) async {
  await tester.pumpWidget(
    RepaintBoundary(key: const ValueKey('chaji'), child: widget),
  );
  // One frame, not pumpAndSettle: there is nothing here to settle, and a
  // kit material that keeps a lamp alight would never let it finish.
  await tester.pump();
  final boundary =
      tester.renderObject(find.byKey(const ValueKey('chaji')))
          as RenderRepaintBoundary;
  // Through runAsync: rasterizing is the engine's work, and the test's own
  // clock does not drive it. Without this the first image comes back and the
  // second never does.
  final png = await tester.runAsync(() async {
    final image = await boundary.toImage();
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data!.buffer.asUint8List();
  });
  return png!;
}

/// Writes [png] where a person can look at it, when `CHAJI_DUMP` names a
/// directory. A test never depends on this.
void dump(String name, Uint8List png) {
  final dir = Platform.environment['CHAJI_DUMP'];
  if (dir == null) return;
  Directory(dir).createSync(recursive: true);
  File('$dir/$name.png').writeAsBytesSync(png);
}
