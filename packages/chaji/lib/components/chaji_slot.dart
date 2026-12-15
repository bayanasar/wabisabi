import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:vertext/vertext.dart';
import 'package:wabisabi/wabisabi.dart';

import '../theme/chaji_theme.dart';
import '../tokens/metrics.dart';

/// How a slot meets its column.
///
/// Appearance is all that is decided here. The character a slot holds is the
/// one the author typed: nothing in chaji substitutes a presentation form
/// (U+FE10–U+FE4F), so what a reader copies out of a column is the text that
/// went in. What a face draws for that character under its `vert` feature is
/// the face's business, and that is where the regional placement of a pause
/// mark comes from.
enum ChajiPlacement {
  /// Drawn as it is, centred in the cell: Han, kana, hangul, and every mark
  /// the face has a vertical form for.
  upright,

  /// Turned a quarter clockwise: the marks with no vertical form in the face
  /// — the ASCII set, the dashes, the arrows — and a bichig run, which is
  /// shaped along its own axis and stood into the column whole.
  turned,

  /// Left reading horizontally inside the vertical flow: a Latin word.
  horizontal,

  /// Two marks squeezed into one cell, side by side.
  combined,

  /// Nothing is drawn: a space.
  blank,
}

/// One of vertext's slots, measured against a column.
///
/// [extent] is how far it carries the column along; [across] how much of the
/// column's width it asks for. A column is as wide as its widest slot, never
/// narrower than one pitch.
@immutable
class ChajiSlotBox {
  const ChajiSlotBox({
    required this.slot,
    required this.placement,
    required this.painter,
    required this.extent,
    required this.across,
    required this.crossShift,
  });

  final Slot slot;
  final ChajiPlacement placement;

  /// Null only for [ChajiPlacement.blank].
  final TextPainter? painter;

  final double extent;
  final double across;

  /// How far the slot moves across the column from its centre, in pixels.
  /// Only a bichig run asks for this: its stem, not its box, is what lines up
  /// with the Han above it.
  final double crossShift;

  /// Measures [slot] for a column of [theme], in the faces of [fonts].
  factory ChajiSlotBox.measure(
    Slot slot, {
    required ChajiTheme theme,
    required WabFonts fonts,
    required Color color,
    required double textScale,
    required bool code,
  }) {
    final cell = theme.cell * textScale;

    TextPainter paint(
      String text, {
      required double fontSize,
      required String family,
      required List<String> fallback,
      List<ui.FontFeature> features = const <ui.FontFeature>[],
      double? height,
    }) {
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontSize: fontSize,
            fontFamily: family,
            fontFamilyFallback: fallback,
            fontFeatures: features,
            color: color,
            height: height,
          ),
        ),
        textDirection: TextDirection.ltr,
        // The slot is one run and vertext has already decided where it ends.
        maxLines: 1,
      )..layout();
      return painter;
    }

    TextPainter han(String text, {List<ui.FontFeature> features = const []}) =>
        paint(
          text,
          fontSize: cell,
          family: fonts.kaiFamily,
          fallback: fonts.kaiFallback,
          features: features,
          // The cell is the advance, so the face's own line height is not
          // what spaces a column: 1.0 keeps the painter's box the glyph's.
          height: 1,
        );

    switch (slot.kind) {
      case SlotKind.space:
        return ChajiSlotBox(
          slot: slot,
          placement: ChajiPlacement.blank,
          painter: null,
          // Code keeps its indentation: a space there is a whole cell, and
          // the column draws a faint rule in it. In prose a space is half a
          // cell, the usual measure for a word space.
          extent: code ? cell : cell * ChajiMetrics.spaceAdvance,
          across: 0,
          crossShift: 0,
        );

      case SlotKind.upright:
      case SlotKind.neutral:
        final painter = han(slot.text);
        return ChajiSlotBox(
          slot: slot,
          placement: ChajiPlacement.upright,
          painter: painter,
          extent: cell,
          across: math.max(painter.width, cell),
          crossShift: 0,
        );

      // A pause mark and a quotation mark never turn: the face's vertical
      // form puts them where the region puts them — a Mainland face in the
      // corner of the frame, a Taiwan or Hong Kong face in its centre. chaji
      // asks for the form and moves nothing.
      case SlotKind.corner:
      case SlotKind.quote:
        final painter = han(
          slot.text,
          features: const [ui.FontFeature.enable('vert')],
        );
        return ChajiSlotBox(
          slot: slot,
          placement: ChajiPlacement.upright,
          painter: painter,
          extent: cell,
          across: math.max(painter.width, cell),
          crossShift: 0,
        );

      // The brackets, the dashes and the ellipses: the marks that turn a
      // quarter in a column, which is what vertext's `vform` means. The page
      // leaves the turn to the browser, which gives a mark with a vertical
      // form in the face that form and turns the rest; measured, the two come
      // out in the same place, and here the turn is the one thing a face
      // cannot refuse. Asking for the form instead was tried: the kit's
      // default face registers `vert` where the shaper does not reach it, and
      // every bracket stood upright in its column.
      case SlotKind.vform:
        final painter = han(slot.text);
        return ChajiSlotBox(
          slot: slot,
          placement: ChajiPlacement.turned,
          painter: painter,
          extent: cell,
          across: math.max(painter.height, cell),
          crossShift: 0,
        );

      // Two marks in one cell (CLReq 5.1.1.3). The pair is drawn at the cell's
      // size and squeezed across to one cell, which is what the page's
      // `text-combine-upright: all` does.
      case SlotKind.combine:
        final painter = han(slot.text);
        return ChajiSlotBox(
          slot: slot,
          placement: ChajiPlacement.combined,
          painter: painter,
          extent: cell,
          across: cell,
          crossShift: 0,
        );

      // A Latin word reads horizontally inside the vertical flow, sized
      // against the cell so Latin, bichig and Han stay in proportion.
      case SlotKind.latin:
        final painter = paint(
          slot.text,
          fontSize: cell * ChajiMetrics.latinScale,
          family: fonts.kaiFamily,
          fallback: fonts.kaiFallback,
          height: 1,
        );
        return ChajiSlotBox(
          slot: slot,
          placement: ChajiPlacement.horizontal,
          painter: painter,
          extent: painter.height,
          across: painter.width,
          crossShift: 0,
        );

      // A bichig run is one joined word and is handed to the face whole:
      // vertext keeps the run in a single slot for exactly this reason, and
      // chaji never breaks it, whatever is left of the column.
      case SlotKind.mongolian:
        final painter = paint(
          slot.text,
          fontSize: cell * ChajiMetrics.bichigScale,
          family: theme.bichigFamily,
          fallback: theme.bichigFallback,
          height: 1,
        );
        return ChajiSlotBox(
          slot: slot,
          placement: ChajiPlacement.turned,
          painter: painter,
          extent: painter.width,
          across: painter.height,
          crossShift: cell * ChajiMetrics.bichigScale * theme.bichigStemShift,
        );
    }
  }

  /// A mark that may not open a column (CLReq 6.1.1).
  ///
  /// The pause and stop marks, the closing brackets and quotes, and a pair of
  /// marks set in one cell all hold to what came before them: a column that
  /// began with one would read as though the sentence had started there. The
  /// page keeps them off a line's head with a no-break group around the slot
  /// and the one mark on each side of it; chaji carries the previous slot
  /// over with the mark instead, which comes to the same place.
  bool get holdsToWhatCameBefore {
    if (slot.kind == SlotKind.corner || slot.kind == SlotKind.combine) {
      return true;
    }
    if (slot.kind != SlotKind.vform && slot.kind != SlotKind.quote) {
      return false;
    }
    return _closing.contains(slot.text.runes.first);
  }

  /// A mark that may not close a column (CLReq 6.1.1): an opening bracket or
  /// quotation mark, which belongs with what follows it.
  bool get holdsToWhatComesAfter {
    if (slot.kind != SlotKind.vform && slot.kind != SlotKind.quote) {
      return false;
    }
    return _opening.contains(slot.text.runes.first);
  }

  /// Draws the slot into a column [across] wide, with the slot's leading edge
  /// at [offset] down the column.
  void paint(Canvas canvas, double columnWidth, double offset) {
    final painter = this.painter;
    if (painter == null) return;
    final centre = columnWidth / 2 + crossShift;
    switch (placement) {
      case ChajiPlacement.blank:
        return;
      case ChajiPlacement.upright:
      case ChajiPlacement.horizontal:
        painter.paint(
          canvas,
          Offset(
            centre - painter.width / 2,
            offset + (extent - painter.height) / 2,
          ),
        );
      case ChajiPlacement.turned:
        // A quarter clockwise: what was the run's advance runs down the
        // column, and what was its top faces the column's right.
        canvas.save();
        canvas.translate(centre + painter.height / 2, offset);
        canvas.rotate(math.pi / 2);
        painter.paint(canvas, Offset.zero);
        canvas.restore();
      case ChajiPlacement.combined:
        canvas.save();
        canvas.translate(centre - across / 2, offset);
        if (painter.width > 0) canvas.scale(across / painter.width, 1);
        painter.paint(canvas, Offset(0, (extent - painter.height) / 2));
        canvas.restore();
    }
  }
}

/// The opening and closing marks of CLReq 6.1.1, by the character the author
/// typed. Half-width and fullwidth forms both, because vertext passes through
/// whichever was written.
const Set<int> _opening = <int>{
  0x2018, 0x201C, // ‘ “
  // 〈《「『【〔〖〘〚
  0x3008, 0x300A, 0x300C, 0x300E, 0x3010, 0x3014, 0x3016, 0x3018, 0x301A,
  0xFF08, 0xFF3B, 0xFF5B, 0xFF5F, 0xFF62, // （［｛｟｢
  0x0028, 0x005B, 0x007B, // ( [ {
};
const Set<int> _closing = <int>{
  0x2019, 0x201D, // ’ ”
  // 〉》」』】〕〗〙〛
  0x3009, 0x300B, 0x300D, 0x300F, 0x3011, 0x3015, 0x3017, 0x3019, 0x301B,
  0xFF09, 0xFF3D, 0xFF5D, 0xFF60, 0xFF63, // ）］｝｠｣
  0x0029, 0x005D, 0x007D, // ) ] }
};
