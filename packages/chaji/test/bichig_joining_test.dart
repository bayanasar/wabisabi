import 'dart:ui' as ui;

import 'package:chaji/chaji.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '_support.dart';

/// ᠮᠣᠩᠭᠣᠯ ᠬᠡᠯᠡ — one word, then another: six letters and four, each of which
/// takes a different shape at a word's head, in its middle and at its end.
const _run = 'ᠮᠣᠩᠭᠣᠯ';

/// The features that join bichig. Switched off, the face still draws real
/// letters — in their isolated forms, with the grammar of the script cut out.
const _severed = <ui.FontFeature>[
  ui.FontFeature('init', 0),
  ui.FontFeature('medi', 0),
  ui.FontFeature('fina', 0),
];

void main() {
  setUpAll(loadFaces);

  /// A painter for [_run] in the theme's bichig face, as [ChajiSlotBox]
  /// measures one, with [features] on top of it.
  TextPainter bichig(ChajiTheme theme, List<ui.FontFeature> features) =>
      TextPainter(
        text: TextSpan(
          text: _run,
          style: TextStyle(
            fontSize: theme.cell * ChajiMetrics.bichigScale,
            fontFamily: theme.bichigFamily,
            fontFamilyFallback: theme.bichigFallback,
            fontFeatures: features,
            color: const Color(0xFF24231F),
            height: 1,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();

  testWidgets('a bichig run is joined, and is not the same run unjoined', (
    tester,
  ) async {
    const theme = ChajiTheme(cell: 48);

    // What chaji draws: the run through its own path, from the slot vertext
    // cut for it to the pixels.
    final drawn = await pixelsOf(
      tester,
      framed(
        Theme(
          data: ChajiTheme.materialTheme(chaji: theme),
          child: const ChajiText(_run),
        ),
        size: const Size(200, 400),
      ),
    );
    dump('bichig-joined', drawn);

    // The same run, in the same face at the same size, drawn by the same
    // column, with the joining switched off and nothing else changed.
    final cut = bichig(theme, _severed);
    final severed = await pixelsOf(
      tester,
      framed(
        Theme(
          data: ChajiTheme.materialTheme(chaji: theme),
          child: ChajiColumn(
            length: 400,
            boxes: [
              ChajiSlotBox(
                slot: const Slot(
                  kind: SlotKind.mongolian,
                  text: _run,
                  start: 0,
                  end: _run.length,
                  graphemes: 6,
                  hyphen: false,
                ),
                placement: ChajiPlacement.turned,
                painter: cut,
                extent: cut.width,
                across: cut.height,
                crossShift:
                    theme.cell *
                    ChajiMetrics.bichigScale *
                    theme.bichigStemShift,
              ),
            ],
          ),
        ),
        size: const Size(200, 400),
      ),
    );
    dump('bichig-severed', severed);

    expect(
      drawn,
      isNot(severed),
      reason:
          'the run drew the same with the joining features off, which '
          'means nothing was joining it: real letters in the right places '
          'with the grammar of the script cut out',
    );
  });

  testWidgets('the joined run is shorter than the letters standing apart', (
    tester,
  ) async {
    const theme = ChajiTheme(cell: 48);
    final joined = bichig(theme, const <ui.FontFeature>[]);
    final cut = bichig(theme, _severed);
    expect(
      joined.width,
      lessThan(cut.width),
      reason: 'joined letters share their strokes; isolated ones do not',
    );
  });
}
