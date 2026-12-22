import 'package:flutter/material.dart';

import '../materials/rule_frame.dart';
import '../theme/wab_colors.dart';
import '../theme/wab_theme.dart';
import '../tokens/material.dart';

// How the kit's controls are reached by the keyboard and named to a screen
// reader. Its own, not exported.

/// The focus shown on a control: the outer rule of a double frame, square, in
/// ink, a rule's gap clear of it.
///
/// Always the same [Stack] around [child], with the rule in it or not, so
/// showing the focus never rebuilds the control: a tap begun under it still
/// ends, and its animations carry on. [StackFit.passthrough] hands [child] the
/// constraints it would have had without the ring.
Widget wabFocusRing(WabColors wab,
    {required bool shown, required Widget child}) {
  const outside = -(WAB_RULE_GAP + WAB_RULE_OUTER_WIDTH);
  return Stack(
    clipBehavior: Clip.none,
    fit: StackFit.passthrough,
    children: [
      child,
      if (shown)
        Positioned(
          left: outside,
          top: outside,
          right: outside,
          bottom: outside,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(
                  color: wab.textColor,
                  width: WabRuleFrame.ruleWidth(WabRuleKind.double),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

/// Enter is ButtonActivateIntent on the web and Space ActivateIntent
/// everywhere, so both, as Material's InkWell does.
Map<Type, Action<Intent>> wabPressActions(VoidCallback? onPressed) =>
    <Type, Action<Intent>>{
      ActivateIntent: CallbackAction<ActivateIntent>(
        onInvoke: (_) {
          onPressed?.call();
          return null;
        },
      ),
      ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
        onInvoke: (_) {
          onPressed?.call();
          return null;
        },
      ),
    };

/// What makes [child] a button that keys and a screen reader reach: Tab, then
/// Enter or Space, with the focus ruled round. With no [onPressed] it is a
/// disabled one, and takes no focus.
class WabPress extends StatefulWidget {
  const WabPress({
    super.key,
    required this.onPressed,
    required this.child,
    this.label,
    this.focusNode,
    this.autofocus = false,
    this.onShowFocus,
  });

  final VoidCallback? onPressed;
  final Widget child;

  /// Its name, where [child] has no words of its own.
  final String? label;
  final FocusNode? focusNode;
  final bool autofocus;

  /// Whoever is told draws the focus: round more than [child].
  final ValueChanged<bool>? onShowFocus;

  @override
  State<WabPress> createState() => _WabPressState();
}

class _WabPressState extends State<WabPress> {
  bool _focusShown = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      label: widget.label,
      child: FocusableActionDetector(
        enabled: enabled,
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        mouseCursor:
            enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onShowFocusHighlight: (v) {
          if (_focusShown == v) return;
          setState(() => _focusShown = v);
          widget.onShowFocus?.call(v);
        },
        actions: wabPressActions(widget.onPressed),
        child: wabFocusRing(
          WabTheme.of(context),
          shown: _focusShown && enabled && widget.onShowFocus == null,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onPressed,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
