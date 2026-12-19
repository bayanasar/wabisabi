import 'package:flutter/material.dart';

import '../materials/rule_frame.dart';
import '../theme/wab_theme.dart';

/// How wide the window is, in the three steps the kit's layouts share:
/// one view at a time below [mediumFrom], a rail and a view up to
/// [expandedFrom], and every panel side by side from there.
enum WabWidth {
  compact,
  medium,
  expanded;

  static const double mediumFrom = 600;
  static const double expandedFrom = 1200;

  static WabWidth forWidth(double width) => width >= expandedFrom
      ? expanded
      : width >= mediumFrom
          ? medium
          : compact;

  /// The step of the window [context] is drawn in.
  static WabWidth of(BuildContext context) =>
      forWidth(MediaQuery.sizeOf(context).width);
}

/// One panel of [WabPanes]: [width] wide when given, else a share of what
/// is left by [flex].
class WabPane {
  const WabPane({required this.child, this.width, this.flex = 1})
      : assert(width == null || width > 0),
        assert(flex > 0);

  final Widget child;
  final double? width;
  final int flex;
}

/// Panels side by side, each the full height, divided by the page's fine
/// rule: a folder list, a list, what is open.
class WabPanes extends StatelessWidget {
  const WabPanes({super.key, required this.panes});

  final List<WabPane> panes;

  @override
  Widget build(BuildContext context) {
    final rule = ColoredBox(
      color: WabTheme.of(context).lineColor,
      child: SizedBox(width: WabRuleFrame.ruleWidth(WabRuleKind.thin)),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, pane) in panes.indexed) ...[
          if (i > 0) rule,
          if (pane.width case final width?)
            SizedBox(width: width, child: pane.child)
          else
            Expanded(flex: pane.flex, child: pane.child),
        ],
      ],
    );
  }
}
