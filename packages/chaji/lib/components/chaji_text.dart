import 'package:flutter/widgets.dart';
import 'package:vertext/vertext.dart';
import 'package:wabisabi/wabisabi.dart';

import '../theme/chaji_theme.dart';
import 'chaji_column.dart';
import 'chaji_slot.dart';

/// Text set in vertical columns, the way vertext's page sets it.
///
/// Read-only: it draws, it does not edit. A caret and a selection want
/// vertext's source map, which the binding does not carry yet.
///
/// What this widget does and does not decide:
///
/// * **vertext decides every slot.** Which characters go upright, which turn,
///   which Latin word is one unit, where a bichig run begins and ends, and
///   which way the columns advance all come out of [layout]. chaji measures
///   and draws them.
/// * **The face decides a mark's form.** A pause mark's place in its frame is
///   regional, and a CJK face carries it in its vertical forms. chaji asks for
///   the form and moves nothing.
/// * **Nothing is substituted.** The characters drawn are the author's. No
///   presentation form (U+FE10–U+FE4F) is written in their place, so a copy
///   of a column is the text that went into it.
/// * **A run is never broken.** A bichig word turns as one slot: if what is
///   left of a column cannot hold it, it begins the next one, and if no
///   column can hold it, it overruns rather than being cut.
/// * **Horizontal text is reported, not forced.** Where vertext answers
///   [Horizontal] — the text's Latin outweighs its vertical script — this
///   draws ordinary horizontal text, because that is what vertext said the
///   text is.
class ChajiText extends StatelessWidget {
  const ChajiText(
    this.text, {
    this.code = false,
    this.progression = Progression.rightToLeft,
    this.style,
    this.scrollable = false,
    this.horizontalBuilder,
    super.key,
  });

  /// The text, as the author wrote it.
  final String text;

  /// Lay it out as code: spaces kept as indentation, longer Latin slots.
  final bool code;

  /// Which way successive columns advance. Data, not a constant: Han columns
  /// advance right to left and bichig left to right, and the script this text
  /// is in is the app's to know. What comes back from [layout] is what places
  /// the columns.
  final Progression progression;

  /// Colour and nothing else is taken from here; a column's sizes come from
  /// [ChajiTheme], because a column's proportions are the theme's.
  final TextStyle? style;

  /// Let the reader scroll along the progression when the columns outrun the
  /// width. Off by default: a column of text inside a page that already
  /// scrolls should not scroll twice.
  final bool scrollable;

  /// What to draw where vertext answers [Horizontal]. A plain [Text] by
  /// default.
  final Widget Function(BuildContext context, String text)? horizontalBuilder;

  /// Breaks one of vertext's columns into the columns that fit [length].
  ///
  /// vertext breaks a column where the author did, and nowhere else: what
  /// fits a window is the host's to decide, and this is that decision. Two
  /// rules hold it:
  ///
  /// * a slot is never cut — a bichig run turns as one, and one longer than
  ///   the whole column overruns rather than being divided;
  /// * a mark that holds to its neighbour goes where the neighbour goes
  ///   (CLReq 6.1.1), so a column neither ends on an opening bracket nor
  ///   begins with a pause mark or a closing one.
  static List<List<ChajiSlotBox>> _pack(
    List<ChajiSlotBox> boxes,
    double length,
  ) {
    final columns = <List<ChajiSlotBox>>[];
    var run = <ChajiSlotBox>[];
    var filled = 0.0;
    for (final box in boxes) {
      if (run.isNotEmpty && filled + box.extent > length) {
        // The mark that may not open a column takes the slot before it down
        // with it; the one that may not close a column goes over itself. One
        // slot each way, as the page's no-break group is one.
        final carried = <ChajiSlotBox>[];
        if (box.holdsToWhatCameBefore && run.length > 1) {
          carried.add(run.removeLast());
        }
        if (run.length > 1 && run.last.holdsToWhatComesAfter) {
          carried.insert(0, run.removeLast());
        }
        columns.add(run);
        run = carried;
        filled = carried.fold<double>(0, (sum, each) => sum + each.extent);
      }
      run.add(box);
      filled += box.extent;
    }
    columns.add(run);
    return columns;
  }

  @override
  Widget build(BuildContext context) {
    final result = layout(text, code: code, progression: progression);
    if (result is Horizontal) {
      final builder = horizontalBuilder;
      if (builder != null) return builder(context, text);
      return Text(text, style: style);
    }
    final vertical = result as Vertical;

    final theme = ChajiTheme.of(context);
    final fonts = WabFonts.of(context);
    final color =
        style?.color ??
        DefaultTextStyle.of(context).style.color ??
        WabTheme.of(context).textColor;
    final scale =
        MediaQuery.textScalerOf(context).scale(theme.cell) / theme.cell;

    return LayoutBuilder(
      builder: (context, constraints) {
        final length = constraints.hasBoundedHeight
            ? constraints.maxHeight
            : theme.columnLength * scale;

        final columns = <Widget>[];
        for (final slots in vertical.columns) {
          final boxes = [
            for (final slot in slots)
              ChajiSlotBox.measure(
                slot,
                theme: theme,
                fonts: fonts,
                color: color,
                textScale: scale,
                code: code,
              ),
          ];
          for (final run in _pack(boxes, length)) {
            columns.add(ChajiColumn(boxes: run, length: length, code: code));
          }
        }

        final advance = vertical.progression == Progression.rightToLeft
            ? TextDirection.rtl
            : TextDirection.ltr;
        final strip = Row(
          textDirection: advance,
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: columns,
        );
        if (!scrollable) return strip;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          reverse: advance == TextDirection.rtl,
          child: strip,
        );
      },
    );
  }
}
