// A page of vertical text, so that what chaji draws can be looked at on a
// desktop and on a phone rather than only measured in a test.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:chaji/chaji.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:wabisabi/wabisabi.dart';

/// Where to write what the first frame drew, and stop.
///
/// `flutter run --dart-define=CHAJI_SHOT=page.png`. A relative name lands in
/// the system's temporary directory, which on Android is the application's
/// own cache — `adb shell run-as <package> cat` reaches it for a debug
/// build. It is here because the machines this is run on have no screenshot
/// tool, and a phone has no screen anyone here can see.
const _shot = String.fromEnvironment('CHAJI_SHOT');

final _page = GlobalKey();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  WabFontLoader.load();
  runApp(const ChajiExample());
  if (_shot.isNotEmpty) _writeFirstFrame();
}

Future<void> _writeFirstFrame() async {
  final binding = WidgetsBinding.instance;
  binding.addPostFrameCallback((_) async {
    // One more frame, so a face that loaded during the first one is drawn.
    await Future<void>.delayed(const Duration(seconds: 2));
    final boundary =
        _page.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    // The window's own ratio, so a phone's frame comes back at the phone's
    // resolution. Not a number of our own: asking the Linux embedder for
    // two where the window's is one drew the page twice, side by side —
    // the capture lying about the layout rather than the layout being
    // wrong.
    final ratio = View.of(_page.currentContext!).devicePixelRatio;
    final image = await boundary.toImage(pixelRatio: ratio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final file = File(
      _shot.startsWith('/') ? _shot : '${Directory.systemTemp.path}/$_shot',
    )..writeAsBytesSync(data!.buffer.asUint8List());
    debugPrint('CHAJI_SHOT ${file.absolute.path} ${file.lengthSync()} bytes');
    exit(0);
  });
}

/// 《千字文》and a line of bichig: Han upright, a Latin word on its side of
/// the column, marks where the face puts them.
const _han =
    '天地玄黃，宇宙洪荒。\n'
    '日月盈昃，辰宿列張。\n'
    '「寒來暑往」，秋收冬藏（閏餘成歲）——律呂調陽？！';
const _bichig = 'ᠮᠣᠩᠭᠣᠯ ᠬᠡᠯᠡ ᠪᠢᠴᠢᠭ';
const _mixed = '山川异域，风月同天，寄诸 Flutter 佛子，共结来缘。';

class ChajiExample extends StatelessWidget {
  const ChajiExample({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'chaji',
    theme: ChajiTheme.materialTheme(),
    darkTheme: ChajiTheme.materialTheme(lightTheme: false),
    home: RepaintBoundary(key: _page, child: const _Page()),
  );
}

class _Page extends StatelessWidget {
  const _Page();

  @override
  Widget build(BuildContext context) {
    final colors = WabTheme.of(context);
    return Scaffold(
      backgroundColor: colors.backgroundColor,
      appBar: AppBar(
        backgroundColor: colors.backgroundColor,
        title: Text('茶几 — ${nativeVersion()}'),
      ),
      body: WabPaperSheet(
        child: SafeArea(
          child: Padding(
            padding: WAB_PADDING_ALL,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      // Han: columns advance right to left.
                      Expanded(child: ChajiText(_han, scrollable: true)),
                      // Bichig: left to right, which chaji reads back from
                      // the layout rather than assuming.
                      ChajiText(_bichig, progression: Progression.leftToRight),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // The width as well as the height: a column that only asks
                // for the room it needs is put at the start of the page by
                // the Column above, and a passage that runs right to left
                // belongs at the other end.
                const SizedBox(
                  height: 180,
                  width: double.infinity,
                  child: ChajiText(_mixed, scrollable: true),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
