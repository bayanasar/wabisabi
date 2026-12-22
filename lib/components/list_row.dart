import 'package:flutter/material.dart';

import '../materials/rule_frame.dart';
import '../theme/type_scale.dart';
import '../theme/typography.dart';
import '../theme/wab_theme.dart';

/// One row of a list a person moves through and opens things from: a
/// conversation, a file, a contact.
///
/// [title] over an optional [subtitle], with an optional [leading] mark and
/// [trailing] note. The texts are the caller's widgets; the row sets their
/// type: the title in ink at body size, the subtitle and trailing in muted
/// ink at gloss size, each to one line. [emphasised] sets the title heavier,
/// for a row not yet seen.
///
/// Under a pointer the row is washed with the page's rule; [selected] lays
/// a sheet under it and a seal-red edge at its start; with the focus shown,
/// it is ruled round inside its own bounds, so rows stacked edge to edge do
/// not draw over each other. Tab reaches it, Enter or Space presses it, and
/// a screen reader hears a button, selected or not, with the row's texts as
/// one label. Not pressable when [onTap] is null.
class WabListRow extends StatefulWidget {
  const WabListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.selected = false,
    this.emphasised = false,
    this.onTap,
    this.focusNode,
    this.autofocus = false,
  });

  final Widget title;
  final Widget? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final bool selected;
  final bool emphasised;
  final VoidCallback? onTap;
  final FocusNode? focusNode;
  final bool autofocus;

  @override
  State<WabListRow> createState() => _WabListRowState();
}

class _WabListRowState extends State<WabListRow> {
  bool _hot = false;
  bool _focusShown = false;

  void _press() => widget.onTap?.call();

  @override
  Widget build(BuildContext context) {
    final wab = WabTheme.of(context);
    final kai = WabFonts.of(context).kaiFallback;
    final enabled = widget.onTap != null;
    final edge = WabRuleFrame.ruleWidth(WabRuleKind.double);

    Widget line(Widget child, TextStyle style) => DefaultTextStyle.merge(
          style: style.copyWith(fontFamilyFallback: kai),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          child: child,
        );

    final texts = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        line(
          widget.title,
          TextStyle(
            color: wab.textColor,
            fontSize: WabType.body,
            fontWeight: widget.emphasised ? FontWeight.w700 : FontWeight.w400,
            height: 1.35,
          ),
        ),
        if (widget.subtitle case final subtitle?)
          line(
            subtitle,
            TextStyle(
              color: wab.mutedColor,
              fontSize: WabType.gloss,
              fontWeight: FontWeight.w400,
              height: 1.35,
            ),
          ),
      ],
    );

    Widget rowOf(double maxWidth) => Row(
          children: [
            if (widget.leading case final leading?) ...[
              leading,
              const SizedBox(width: 10),
            ],
            Expanded(child: texts),
            if (widget.trailing case final trailing?) ...[
              const SizedBox(width: 10),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth * .4),
                child: line(
                  trailing,
                  TextStyle(
                    color: wab.mutedColor,
                    fontSize: WabType.gloss,
                    fontWeight: FontWeight.w400,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ],
        );

    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      // The trailing note takes what it needs up to two fifths of the
      // row, and is cut short past that: the title keeps the rest. Only a
      // row with one measures its width first, as a row without one can
      // then still be sized by its content (a dialog, a menu).
      child: widget.trailing == null
          ? rowOf(double.infinity)
          : LayoutBuilder(
              builder: (context, constraints) => rowOf(constraints.maxWidth),
            ),
    );

    final decorated = DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: BorderDirectional(
          start: widget.selected
              ? BorderSide(color: wab.sealColor, width: edge * 2)
              : BorderSide.none,
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: widget.selected
              ? wab.surfaceColor
              : _hot && enabled
                  ? wab.lineColor.withValues(alpha: .22)
                  : null,
        ),
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            border: _focusShown && enabled
                ? Border.all(color: wab.textColor, width: edge)
                : null,
          ),
          child: row,
        ),
      ),
    );

    return MergeSemantics(
      child: Semantics(
        container: true,
        button: enabled,
        selected: widget.selected,
        // One that opens nothing is a line to read, not a button that is off.
        enabled: enabled ? true : null,
        child: FocusableActionDetector(
          enabled: enabled,
          focusNode: widget.focusNode,
          autofocus: widget.autofocus,
          mouseCursor:
              enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
          onShowHoverHighlight: (v) {
            if (_hot != v) setState(() => _hot = v);
          },
          onShowFocusHighlight: (v) {
            if (_focusShown != v) setState(() => _focusShown = v);
          },
          actions: <Type, Action<Intent>>{
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                _press();
                return null;
              },
            ),
            ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
              onInvoke: (_) {
                _press();
                return null;
              },
            ),
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: enabled ? _press : null,
            child: decorated,
          ),
        ),
      ),
    );
  }
}
