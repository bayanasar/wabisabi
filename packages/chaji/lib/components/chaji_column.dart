import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:wabisabi/wabisabi.dart';

import '../theme/chaji_theme.dart';
import 'chaji_slot.dart';

/// One column of a vertical text, drawn from the slots vertext cut for it.
///
/// A column is as wide as one pitch — a cell and its gap — unless a slot asks
/// for more, which a long Latin word does. [length] is how far it runs; a
/// column that was handed more slots than fit draws them all and overruns,
/// because the alternative is dropping an author's word.
class ChajiColumn extends StatelessWidget {
  const ChajiColumn({
    required this.boxes,
    required this.length,
    this.pitch,
    this.code = false,
    super.key,
  });

  final List<ChajiSlotBox> boxes;

  /// How far the column was given to run. A column holding a run longer than
  /// this is as long as the run: the page accepts such a column overrunning
  /// its neighbours rather than cutting a word, and a box that said it were
  /// shorter would have the run painted outside it.
  final double length;

  /// The least a column is wide, scaled as the slots in it are. The theme's
  /// own pitch when this is null.
  final double? pitch;

  /// Code keeps its indentation visible: a space is drawn as a faint rule
  /// rather than by substituting a middle dot, so what a reader copies is
  /// what the writer wrote.
  final bool code;

  double get _across =>
      boxes.fold<double>(0, (widest, box) => math.max(widest, box.across));

  /// How far the slots run. A space at the end of a column of prose hangs
  /// past it and takes none of its length, as on the page.
  double get _filled {
    var end = boxes.length;
    while (!code &&
        end > 0 &&
        boxes[end - 1].placement == ChajiPlacement.blank) {
      end--;
    }
    return boxes.take(end).fold<double>(0, (sum, box) => sum + box.extent);
  }

  @override
  Widget build(BuildContext context) {
    final theme = ChajiTheme.of(context);
    final width = math.max(pitch ?? theme.columnPitch, _across);
    return CustomPaint(
      size: Size(width, math.max(length, _filled)),
      isComplex: boxes.length > 8,
      painter: _ChajiColumnPainter(
        boxes: boxes,
        code: code,
        rule: WabTheme.of(context).mutedColor.withValues(alpha: 0.12),
      ),
    );
  }
}

class _ChajiColumnPainter extends CustomPainter {
  _ChajiColumnPainter({
    required this.boxes,
    required this.code,
    required this.rule,
  });

  final List<ChajiSlotBox> boxes;
  final bool code;
  final Color rule;

  @override
  void paint(Canvas canvas, Size size) {
    var offset = 0.0;
    for (final box in boxes) {
      if (code && box.placement == ChajiPlacement.blank) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(0, offset, size.width, box.extent),
            const Radius.circular(1),
          ),
          Paint()..color = rule,
        );
      }
      box.paint(canvas, size.width, offset);
      offset += box.extent;
    }
  }

  @override
  bool shouldRepaint(_ChajiColumnPainter old) =>
      !identical(old.boxes, boxes) || old.code != code || old.rule != rule;
}
