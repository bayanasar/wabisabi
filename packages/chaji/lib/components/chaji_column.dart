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
    this.code = false,
    super.key,
  });

  final List<ChajiSlotBox> boxes;
  final double length;

  /// Code keeps its indentation visible: a space is drawn as a faint rule
  /// rather than by substituting a middle dot, so what a reader copies is
  /// what the writer wrote.
  final bool code;

  double get _across =>
      boxes.fold<double>(0, (widest, box) => math.max(widest, box.across));

  @override
  Widget build(BuildContext context) {
    final theme = ChajiTheme.of(context);
    final width = math.max(theme.columnPitch, _across);
    return CustomPaint(
      size: Size(width, length),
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
