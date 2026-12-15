import 'package:wabisabi/wabisabi.dart';

/// The measures a vertical column is built from.
///
/// Every one of these but [cell] is a **ratio**, and that is deliberate: a
/// column's proportions come from CLReq and MLReq, which state them against
/// the character frame rather than in pixels, and from vertext, which counts
/// its column budget in cells. The absolute size is the app's to choose, so
/// only [cell] is a length, and it is a rung of the kit's own ladder.
///
/// vertext's Quarto page sets its cell to 18px, which sits between
/// [WabType.label] and [WabType.title]. The ratios below are the page's, so a
/// column set at either rung has the page's proportions at the app's size.
abstract final class ChajiMetrics {
  /// 字身框 — the square an upright glyph is set in, and the unit a column's
  /// length is counted in.
  ///
  /// One rung above body text: a glyph in a column stands alone, with no
  /// neighbouring line to be read along, and the kit's reading floor was
  /// measured for horizontal text.
  static const double cell = WabType.label;

  /// The gap between two columns, as a fraction of [cell].
  ///
  /// CLReq 7.1.1.5: a type area's line gap is commonly 50% to 100% of the
  /// character frame and does not exceed the font size. Half is the low end
  /// of that range — the tightest setting it still calls usual.
  static const double lineGap = 0.5;

  /// How many cells a column holds when nothing constrains its length.
  ///
  /// vertext's own column budget. A [ChajiText] given a height uses the
  /// height; this is what it falls back to.
  static const int columnCells = 34;

  /// A Latin word's size against [cell] (14/18 at vertext's own cell).
  ///
  /// MLReq 7.3.3 and 7.3.4: mixed scripts must stay in proportion, so Latin
  /// and bichig are sized against the cell rather than set independently.
  static const double latinScale = 14 / 18;

  /// A bichig run's size against [cell] (15/18 at vertext's own cell).
  static const double bichigScale = 15 / 18;

  /// How far a bichig run moves across its column so that its stem — the line
  /// every letter of a word hangs from — falls where the Han and Latin slots
  /// are centred (MLReq 7.3.2–7.3.4), as a fraction of the run's own em.
  ///
  /// Where the stem sits inside the face's content area is a matter of the
  /// face's design, not of a metric. Measured for the shipped face: see
  /// [ChajiTheme.bichigFamily].
  static const double bichigStemShift = 0.19;

  /// An inter-word space's advance down a column, as a fraction of [cell].
  ///
  /// Half an em is the usual measure for a word space. Fixing it here rather
  /// than taking the face's own advance keeps every space in a document
  /// identical: measured on the page, the same space was 15px in one Latin
  /// face, 12px in another and 9px in a CJK one.
  static const double spaceAdvance = 0.5;

  /// The widest a Latin word is set before vertext hyphenates it, in
  /// characters. Prose, and then code, which allows a longer identifier.
  ///
  /// vertext hyphenates to these caps itself; they are here so a column can
  /// be measured without laying out the text twice.
  static const int latinCapProse = 12;
  static const int latinCapCode = 24;
}
