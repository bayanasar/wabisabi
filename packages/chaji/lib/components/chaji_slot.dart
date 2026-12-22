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

  /// How many marks hold to the character they follow, at most: the page's
  /// `HELD_MARKS`. Real text needs a few closing marks, a stop and a pair or
  /// two, or six stops for a long pause; a run of marks has no such limit,
  /// and one held at any length would overrun its column by as much.
  static const int heldMarks = 8;

  /// Whether this is a no-break space, the author's word that no column
  /// breaks on either side of it.
  bool get isNoBreakSpace =>
      slot.kind == SlotKind.space && _noBreakSpaces.contains(slot.text);

  /// Releases the measurement. A [TextPainter] holds a paragraph built in the
  /// engine, and Flutter asks whoever holds one to let it go rather than wait
  /// for a finalizer; the box is the holder. A box is not used again after
  /// this.
  void dispose() => painter?.dispose();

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

  /// Whether the box at [index] may not open a column (CLReq 6.1.1).
  ///
  /// The pause and stop marks, the closing brackets and quotes, a connector
  /// mark, and a pair of marks set in one cell all hold to what came before
  /// them: a column that began with one would read as though the sentence had
  /// started there. The page keeps them off a line's head two ways at once —
  /// a no-break group around the slot for the marks [_mayNotStartALine] names,
  /// and the browser's own line breaking for those it does not — and chaji,
  /// which breaks its columns itself, has to do both. So this answers for
  /// every mark the page's `may_not_start_a_line` and `joins` answer for, by
  /// the slot's text and not by its kind: vertext reports a lone `？` as
  /// `neutral`, not as a mark, and a rule written against the kinds let it
  /// open a column.
  ///
  /// chaji carries the previous slot over with the mark rather than wrapping
  /// the two in a group, which comes to the same place.
  ///
  /// A space in prose holds as well, whatever came before it: it closes that
  /// column rather than open the next, as on the page. So a mark with a space
  /// before it still finds the character it belongs to, on the far side of
  /// the space. That is more than the page does, where Chrome breaks between
  /// the two and lets the mark open the line; CLReq makes no exception for a
  /// space, and UAX #14 holds these marks "even after spaces" (LB13). In
  /// [code] a space is indentation, and a column may open on it.
  static bool holdsToWhatCameBefore(
    List<ChajiSlotBox> boxes,
    int index, {
    bool code = false,
  }) {
    final box = boxes[index];
    if (!code && box.slot.kind == SlotKind.space) return true;
    // In the page's order: a connector first, whatever slot carries it — the
    // katakana middle dot is an upright slot and still joins — then the pair
    // in one cell, then the tables, which are written against the marks.
    if (_joins(boxes, index)) return true;
    if (box.slot.kind == SlotKind.combine) return true;
    if (_marks.contains(box.slot.kind) &&
        _mayNotStartALine.contains(box.slot.text)) {
      return true;
    }
    // A dash and an ellipsis are each two slots, and the page leaves holding
    // them together to the browser, which will not break inside either, nor
    // inside a longer run of one (UAX #14 classes B2 and IN). Nothing breaks
    // a column for chaji, so it keeps them whole here, up to the bound of
    // the connectors.
    final text = box.slot.text;
    if (_runs.contains(box.slot.kind) || !_dashes.contains(text)) return false;
    var first = index;
    while (first > 0 && boxes[first - 1].slot.text == text) {
      first--;
      if (index - first == heldMarks) return false;
    }
    return first < index;
  }

  /// Whether the box at [index] may not close a column (CLReq 6.1.1): an
  /// opening bracket or quotation mark, which belongs with what follows it.
  /// The page's `may_not_end_a_line`, by the slot's text.
  ///
  /// In prose a space after such a mark does not free it: the column would
  /// still end on the mark, with a blank below it. That is more than the page
  /// does, too, and is UAX #14's LB14, "even after spaces". A no-break space
  /// holds to what follows it, whatever that is (LB12).
  static bool holdsToWhatComesAfter(
    List<ChajiSlotBox> boxes,
    int index, {
    bool code = false,
  }) {
    var at = index;
    if (!code) {
      if (boxes[at].isNoBreakSpace) return true;
      while (at > 0 && boxes[at].slot.kind == SlotKind.space) {
        at--;
      }
    }
    final box = boxes[at];
    if (!_marks.contains(box.slot.kind)) return false;
    return _mayNotEndALine.contains(box.slot.text);
  }

  /// The page's `joins` and the group it opens: a connector mark, an
  /// interpunct or a solidus holds to the slot before it, and so does a run
  /// of them, `好～～～` or `好～·～·`, up to [heldMarks]. What is past the
  /// bound breaks where it falls.
  ///
  /// One after a dash, `甲——～乙`, holds to the dash. The page opens no group
  /// there and leaves the marks to the browser, which keeps a solidus off a
  /// line's head and lets the others begin one; CLReq 6.1.1 lets none.
  static bool _joins(List<ChajiSlotBox> boxes, int index) {
    if (!_connects(boxes, index)) return false;
    var first = index;
    while (first > 0 && _connects(boxes, first - 1)) {
      first--;
      if (index - first == heldMarks) return false;
    }
    // The slot before the run is what holds it, so a run that begins the
    // text is held by nothing. Nor does a space hold one: the page's
    // `keep_together` declines to open a group there, and the browser breaks
    // after it. A connector set off by spaces, `甲 / 乙`, belongs to neither
    // side.
    return first > 0 && boxes[first - 1].slot.kind != SlotKind.space;
  }

  /// The page's `connects`: whether the box at [index] is a connector mark, an
  /// interpunct or a solidus. A lone `—` is a connector; two are a dash, which
  /// may open a column.
  static bool _connects(List<ChajiSlotBox> boxes, int index) {
    final slot = boxes[index].slot;
    if (_runs.contains(slot.kind) || !_joiners.contains(slot.text)) {
      return false;
    }
    return slot.text != '—' ||
        index + 1 == boxes.length ||
        boxes[index + 1].slot.text != '—';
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
        // column, and what was its top faces the column's right. Centred
        // along the column like an upright slot, because what runs down the
        // column is now the painter's width: a fullwidth bracket fills its
        // cell and shows nothing, but `(` or `:` or an arrow is narrower than
        // a cell and would otherwise sit against its head. A bichig run,
        // whose extent is its own width, is centred in nothing and unmoved.
        canvas.save();
        canvas.translate(
          centre + painter.height / 2,
          offset + (extent - painter.width) / 2,
        );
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

/// The slot kinds that are a run of text and never a mark, whatever text they
/// carry: the page's `LatinWord`, `MongolianRun` and `Space`, which its
/// `joins` and `is_joiner` rule out by name.
const Set<SlotKind> _runs = <SlotKind>{
  SlotKind.latin,
  SlotKind.mongolian,
  SlotKind.space,
};

/// The slot kinds the page's tables are written against: its vertical
/// punctuation, its corner punctuation and its neutral slots. A Latin word, a
/// bichig run and a space are never a mark, whatever text they carry, and
/// `combine` is answered before these tables are read.
const Set<SlotKind> _marks = <SlotKind>{
  SlotKind.vform,
  SlotKind.quote,
  SlotKind.corner,
  SlotKind.neutral,
};

/// The marks that may not begin a line, character for character as
/// `may_not_start_a_line` lists them in the vertext commit this package is
/// pinned to: CLReq 6.1.1's closing brackets and quotation marks, and its
/// pause and stop marks. Half-width and fullwidth forms both, because vertext
/// passes through whichever was written. The half-width `･` is here and not
/// among the connectors, as it is on the page.
///
/// Matched against the slot's whole text. vertext classes a lone `？` or `！`
/// as `neutral` and a `:` as `vform`, so a rule written against the kinds
/// would let either open a column.
const Set<String> _mayNotStartALine = <String>{
  // Brackets and quotation marks.
  '）', '］', '｝', '〕', '〉', '》', '」', '』', '】', '〙', '〗', '〛', '｠',
  '｣', '〞', '〟', ')', ']', '}', '’', '”',
  // Pause and stop marks.
  '、', '，', '。', '．', '；', '：', '！', '？', '､', '｡', '･',
  ',', '.', ';', ':', '!', '?',
};

/// The marks that may not end a line, as `may_not_end_a_line` lists them:
/// CLReq 6.1.1's opening brackets and quotation marks.
const Set<String> _mayNotEndALine = <String>{
  // Brackets and quotation marks.
  '（', '［', '｛', '〔', '〈', '《', '「', '『', '【', '〘', '〖', '〚', '｟',
  '｢', '〝', '(', '[', '{', '‘', '“',
};

/// The spaces of UAX #14's class GL, which break on neither side (LB12): the
/// no-break space, the figure space and the narrow no-break space. The last
/// is a slot of its own only outside a bichig word; inside one it is the
/// joint of a case ending, and vertext keeps it in the run.
const Set<String> _noBreakSpaces = <String>{'\u00A0', '\u2007', '\u202F'};

/// The connector marks, interpuncts and solidi of `is_joiner`, none of which
/// may begin a line.
const Set<String> _joiners = <String>{
  '～',
  '〜',
  '~',
  '-',
  '–',
  '—',
  '－',
  '·',
  '・',
  '‧',
  '/',
  '／',
};

/// The marks a dash and an ellipsis are made of, two slots each, which may not
/// be broken between them.
const Set<String> _dashes = <String>{'—', '…', '‥'};
