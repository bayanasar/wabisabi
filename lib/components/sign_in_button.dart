import 'package:flutter/material.dart';

import '../materials/rule_frame.dart';
import '../theme/type_scale.dart';
import '../theme/wab_theme.dart';
import 'button.dart';

/// The three sizes of [WabSignInButton], one rung of [WabType] apart.
enum WabSignInSize {
  /// [WabType.body]: in a toolbar or beside other controls.
  compact,

  /// [WabType.label]: a sign-in page's own button.
  regular,

  /// [WabType.title]: the one thing on an otherwise empty page.
  large,
}

/// "Sign in with …": the button another service puts on its sign-in page to
/// send the person to an identity provider.
///
/// A paper [WabButton] with a square [mark] slot before the [label] and an
/// equal blank after it, so the label sits in the middle whether or not there
/// is a mark, and the button keeps its width when [loading] puts a spinner in
/// the slot. Without a [mark] the slot is empty: room left for a provider
/// that has no mark yet.
///
/// Light or dark follows the theme. [onPressed] null disables it. While
/// [loading] it stays pressed into the sheet, ignores presses, and a screen
/// reader hears [loadingLabel] after the label.
///
/// Every size is derived from its rung: the slot is the type size times φ, the
/// padding the type size across and the type size over φ up and down.
class WabSignInButton extends StatelessWidget {
  const WabSignInButton({
    super.key,
    required this.label,
    this.mark,
    this.onPressed,
    this.loading = false,
    this.loadingLabel,
    this.size = WabSignInSize.regular,
    this.expand = false,
    this.focusNode,
    this.autofocus = false,
  });

  /// The whole sentence, provider included: 「用 X 登錄」, "Sign in with X".
  final String label;

  /// The provider's mark, drawn in the slot at its size.
  final Widget? mark;

  final VoidCallback? onPressed;
  final bool loading;
  final String? loadingLabel;
  final WabSignInSize size;
  final bool expand;
  final FocusNode? focusNode;
  final bool autofocus;

  /// The golden section, three rungs of the type ladder.
  static const double _phi = WabType.step * WabType.step * WabType.step;

  /// The type size of [size].
  static double typeSize(WabSignInSize size) => switch (size) {
        WabSignInSize.compact => WabType.body,
        WabSignInSize.regular => WabType.label,
        WabSignInSize.large => WabType.title,
      };

  /// The side of the mark slot at [size].
  static double slotSize(WabSignInSize size) => typeSize(size) * _phi;

  @override
  Widget build(BuildContext context) {
    final wab = WabTheme.of(context);
    final type = typeSize(size);
    final slot = slotSize(size);

    final Widget? inSlot = loading
        ? Padding(
            padding: EdgeInsets.all(slot / (_phi * _phi * _phi)),
            child: CircularProgressIndicator(
              strokeWidth: WabRuleFrame.ruleWidth(WabRuleKind.single),
              color: wab.textColor,
            ),
          )
        : mark;

    final row = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      children: [
        SizedBox.square(
          dimension: slot,
          child: inSlot == null
              ? null
              : ExcludeSemantics(
                  child: FittedBox(fit: BoxFit.contain, child: inSlot),
                ),
        ),
        SizedBox(width: type / _phi),
        Flexible(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: type),
          ),
        ),
        SizedBox(width: type / _phi),
        SizedBox.square(dimension: slot),
      ],
    );

    final button = WabButton(
      kind: WabMaterialKind.paper,
      // Pressed into the sheet while working, and deaf to further presses, but
      // not faded: it is busy, not unavailable.
      onPressed: onPressed == null ? null : (loading ? _ignore : onPressed),
      state: loading && onPressed != null ? WabButtonVisualState.pressed : null,
      padding: EdgeInsets.symmetric(horizontal: type, vertical: type / _phi),
      expand: expand,
      focusNode: focusNode,
      autofocus: autofocus,
      child: row,
    );

    if (!loading || loadingLabel == null) return button;
    return Semantics(value: loadingLabel, liveRegion: true, child: button);
  }

  static void _ignore() {}
}
