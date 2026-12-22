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
class ChajiText extends StatefulWidget {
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

  /// Colour and nothing else is taken from here when the text is set in
  /// columns: a column's sizes come from [ChajiTheme], because a column's
  /// proportions are the theme's.
  ///
  /// A run vertext reports as [Horizontal] is not a column, and the whole
  /// style goes to the [Text] that draws it: there are no column proportions
  /// there for a size to break, and dropping the caller's would leave the one
  /// paragraph in a passage unstyled.
  final TextStyle? style;

  /// Let the reader scroll along the progression when the columns outrun the
  /// width. Off by default: a column of text inside a page that already
  /// scrolls should not scroll twice.
  final bool scrollable;

  /// What to draw where vertext answers [Horizontal]. A plain [Text] by
  /// default.
  final Widget Function(BuildContext context, String text)? horizontalBuilder;

  /// How many slots a no-break group may drag into the next column. The
  /// page's own group is a box and the one mark on each side of it, up to
  /// four marks; past that, holding the group together would empty a column.
  static const int _groupLimit = 4;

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
    // Walked by index, because whether a mark holds to its neighbour is a
    // question about the whole run and not about one slot: a `—` is a
    // connector alone and half a dash beside another.
    for (var at = 0; at < boxes.length; at++) {
      final box = boxes[at];
      if (run.isNotEmpty && filled + box.extent > length) {
        // The mark that may not open a column takes the slot before it down
        // with it — and if that slot is itself such a mark, the one before
        // that, until something that can open a column is at the head. Then
        // a mark that may not close a column goes over too. The page bounds
        // its no-break group at a box and four marks, and so does this.
        var hold = 0;
        while (ChajiSlotBox.holdsToWhatCameBefore(boxes, at - hold) &&
            hold < run.length &&
            hold < _groupLimit) {
          hold++;
        }
        while (hold < run.length &&
            hold < _groupLimit &&
            ChajiSlotBox.holdsToWhatComesAfter(boxes, at - 1 - hold)) {
          hold++;
        }
        // Read by index: a column of marks longer than the bound asks this
        // of every slot after it, and copying the run each time would make
        // setting one quadratic. The lists are cut once, if it breaks.
        var group = box.extent;
        for (var i = 0; i < hold; i++) {
          group += run[run.length - 1 - i].extent;
        }
        // The break is taken when what stays behind is still a column and
        // what goes over may open one. Nothing moving (a run simply longer
        // than what is left) always breaks: the run begins the next column,
        // and overruns it if it is longer than a whole one.
        //
        // Otherwise a group that would empty this column, that no column
        // could hold, or that the bound cut in the middle — leaving a mark
        // that may not open a column at its head, or one that may not close
        // a column at the foot of what stays — is set where it falls and
        // overruns the column's end. Breaking there would leave an empty
        // column, or one ending or opening on the very mark the rule is
        // about.
        final breaks =
            hold < run.length &&
            (hold == 0 ||
                (group <= length &&
                    !ChajiSlotBox.holdsToWhatCameBefore(boxes, at - hold) &&
                    !ChajiSlotBox.holdsToWhatComesAfter(boxes, at - hold - 1)));
        if (breaks) {
          final carried = run.sublist(run.length - hold);
          columns.add(run.sublist(0, run.length - hold));
          run = carried;
          filled = group - box.extent;
        }
      }
      run.add(box);
      filled += box.extent;
    }
    columns.add(run);
    return columns;
  }

  @override
  State<ChajiText> createState() => _ChajiTextState();
}

/// What vertext was asked to lay out: all a [layout] depends on. Asking is a
/// call into the native library that reads the whole passage and writes back
/// every slot of it, so a rebuild that changes none of these asks nothing.
typedef _Asked = ({String text, bool code, Progression progression});

/// What the slots were measured against: the layout that cut them, by
/// identity, and what they are drawn in. A window being dragged rebuilds the
/// [LayoutBuilder] on every frame, and measuring every slot again each time
/// would build a paragraph per slot per frame and drop the last lot on the
/// floor. The length a column is cut to is not in here: it decides where the
/// columns break, not how wide a slot is.
typedef _Measured = ({
  Vertical layout,
  ChajiTheme theme,
  WabFonts fonts,
  Color color,
  double scale,
});

class _ChajiTextState extends State<ChajiText> {
  _Asked? _asked;
  Layout? _layout;
  _Measured? _measured;
  List<List<ChajiSlotBox>> _boxes = const <List<ChajiSlotBox>>[];

  @override
  void dispose() {
    _release();
    super.dispose();
  }

  void _release() {
    for (final column in _boxes) {
      for (final box in column) {
        box.dispose();
      }
    }
    _boxes = const <List<ChajiSlotBox>>[];
    _measured = null;
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.text;
    final code = widget.code;
    final asked = (text: text, code: code, progression: widget.progression);
    if (_asked != asked) {
      _layout = layout(text, code: code, progression: widget.progression);
      _asked = asked;
    }
    final result = _layout!;
    if (result is Horizontal) {
      _release();
      final builder = widget.horizontalBuilder;
      if (builder != null) return builder(context, text);
      return Text(text, style: widget.style);
    }
    final vertical = result as Vertical;

    final theme = ChajiTheme.of(context);
    final fonts = WabFonts.of(context);
    final color =
        widget.style?.color ??
        DefaultTextStyle.of(context).style.color ??
        WabTheme.of(context).textColor;
    final scale =
        MediaQuery.textScalerOf(context).scale(theme.cell) / theme.cell;

    final against = (
      layout: vertical,
      theme: theme,
      fonts: fonts,
      color: color,
      scale: scale,
    );
    if (_measured != against) {
      _release();
      _boxes = [
        for (final slots in vertical.columns)
          [
            for (final slot in slots)
              ChajiSlotBox.measure(
                slot,
                theme: theme,
                fonts: fonts,
                color: color,
                textScale: scale,
                code: code,
              ),
          ],
      ];
      _measured = against;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final length = constraints.hasBoundedHeight
            ? constraints.maxHeight
            : theme.columnLength * scale;

        final columns = <Widget>[];
        for (final boxes in _boxes) {
          for (final run in ChajiText._pack(boxes, length)) {
            columns.add(
              ChajiColumn(
                boxes: run,
                length: length,
                pitch: theme.columnPitch * scale,
                code: code,
              ),
            );
          }
        }

        final advance = vertical.progression == Progression.rightToLeft
            ? TextDirection.rtl
            : TextDirection.ltr;
        // The columns are painted, so nothing in them reaches a screen
        // reader. The passage is given once, as the author wrote it.
        final strip = Semantics(
          label: text,
          child: ExcludeSemantics(
            child: Row(
              textDirection: advance,
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: columns,
            ),
          ),
        );
        if (!widget.scrollable) return strip;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          // A horizontal viewport already starts at the side the ambient
          // direction begins on. Reversed only where the progression
          // disagrees with it, so the reader opens on the first column
          // either way.
          reverse: advance != Directionality.of(context),
          child: strip,
        );
      },
    );
  }
}
