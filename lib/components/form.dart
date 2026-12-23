import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../materials/rule_frame.dart';
import '../theme/typography.dart';
import '../theme/wab_colors.dart';
import '../theme/wab_theme.dart';
import '../tokens/spacing.dart';
import 'invalid.dart';
import 'press.dart';

OutlineInputBorder _wabRuleBorder(
  WabColors wab,
  WabRuleKind kind, {
  bool focused = false,
}) {
  final color = focused
      ? wab.textColor.withValues(alpha: .72)
      : wab.lineColor.withValues(alpha: .82);
  return OutlineInputBorder(
    borderRadius: BorderRadius.zero,
    borderSide: BorderSide(
      color: color,
      width: WabRuleFrame.ruleWidth(kind),
    ),
  );
}

/// Ruled input decoration in the kit's 界行 language.
///
/// Takes a [BuildContext] so it reads the ambient theme rather than whichever
/// theme was built last.
InputDecoration wabInputDecoration(
  BuildContext context, {
  String? hintText,
  Widget? prefixIcon,
  WabRuleKind kind = WabRuleKind.thin,
}) {
  final wab = WabTheme.of(context);
  return InputDecoration(
    hintText: hintText,
    hintStyle: TextStyle(color: wab.mutedColor),
    prefixIcon: prefixIcon,
    filled: true,
    fillColor: wab.scratchColor.withValues(alpha: .58),
    contentPadding: WAB_PADDING_ALL,
    enabledBorder: _wabRuleBorder(wab, kind),
    focusedBorder: _wabRuleBorder(wab, kind, focused: true),
    border: _wabRuleBorder(wab, kind),
  );
}

OutlineInputBorder _wabErrorBorder(WabColors wab, WabRuleKind kind) =>
    OutlineInputBorder(
      borderRadius: BorderRadius.zero,
      borderSide: BorderSide(
        color: wab.sealColor,
        width: WabRuleFrame.ruleWidth(kind),
      ),
    );

/// Multi-line field uses the stronger single book rule.
///
/// Give it a [controller] to read and set its text, as a formatting
/// toolbar does, and a [labelText] for its name, shown and said to a
/// screen reader. A null [maxLines] lets it grow with its text. [errorText] is
/// shown under it and marks it invalid, as on a `WabTextFormField`.
class WabMultilineField extends StatelessWidget {
  const WabMultilineField({
    super.key,
    this.hintText,
    this.onChanged,
    this.minLines = 3,
    this.maxLines = 5,
    this.controller,
    this.focusNode,
    this.autofocus = false,
    this.labelText,
    this.errorText,
  });

  final String? hintText;
  final ValueChanged<String>? onChanged;
  final int minLines;
  final int? maxLines;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final bool autofocus;
  final String? labelText;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final wab = WabTheme.of(context);
    return wabMarked(
      invalid: errorText != null,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        autofocus: autofocus,
        minLines: minLines,
        maxLines: maxLines,
        onChanged: onChanged,
        keyboardType: TextInputType.multiline,
        style: TextStyle(
          color: wab.textColor,
          fontFamilyFallback: WabFonts.of(context).kaiFallback,
        ),
        decoration: wabInputDecoration(
          context,
          hintText: hintText,
          kind: WabRuleKind.single,
        ).copyWith(
          labelText: labelText,
          labelStyle: TextStyle(color: wab.mutedColor),
          floatingLabelStyle: TextStyle(color: wab.textColor),
          alignLabelWithHint: true,
          errorText: errorText,
          errorMaxLines: wabErrorLines,
          errorStyle: wabErrorStyle(context),
          errorBorder: _wabErrorBorder(wab, WabRuleKind.single),
          focusedErrorBorder: _wabErrorBorder(wab, WabRuleKind.single),
        ),
      ),
    );
  }
}

/// [control] with its [label]: one thing to a screen reader, named by the
/// label, and a press on either does the same.
Widget _labelled(
  BuildContext context, {
  required Widget control,
  required String? label,
  required VoidCallback? onPressed,
  double gap = 0,
}) {
  final row = Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      control,
      if (label != null)
        // The control is what a screen reader and the keys press.
        Flexible(
          child: GestureDetector(
            excludeFromSemantics: true,
            behavior: HitTestBehavior.opaque,
            onTap: onPressed,
            child: Padding(
              padding: EdgeInsetsDirectional.only(start: gap),
              child: Text(
                label,
                style: TextStyle(color: WabTheme.of(context).textColor),
              ),
            ),
          ),
        ),
    ],
  );
  return label == null ? row : MergeSemantics(child: row);
}

/// A box to tick. A press on its [label] ticks it too.
class WabCheckbox extends StatelessWidget {
  const WabCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
  });

  final bool value;
  final ValueChanged<bool?>? onChanged;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final wab = WabTheme.of(context);
    return _labelled(
      context,
      label: label,
      onPressed: onChanged == null ? null : () => onChanged!(!value),
      control: Checkbox(
        value: value,
        onChanged: onChanged,
        activeColor: wab.textColor,
        checkColor: wab.paperWhite,
        visualDensity: VisualDensity.compact,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(.8)),
        side: BorderSide(color: wab.textColor, width: 1.8),
      ),
    );
  }
}

/// One of several, of which one is chosen. A press on its [label] chooses it
/// too.
class WabRadio<T> extends StatelessWidget {
  const WabRadio({
    super.key,
    required this.value,
    required this.groupValue,
    required this.onChanged,
    this.label,
  });

  final T value;
  final T? groupValue;
  final ValueChanged<T?>? onChanged;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final wab = WabTheme.of(context);
    return _labelled(
      context,
      label: label,
      // As a press on the button itself: nothing when it is chosen already.
      onPressed: onChanged == null || value == groupValue
          ? null
          : () => onChanged!(value),
      // Each control is its own group of one, which is what the old
      // per-radio groupValue/onChanged pair meant. Selection is still
      // value == groupValue, so the public API is unchanged.
      control: RadioGroup<T>(
        groupValue: groupValue,
        onChanged: onChanged ?? (_) {},
        child: Radio<T>(
          value: value,
          enabled: onChanged != null,
          activeColor: wab.textColor,
          visualDensity: VisualDensity.compact,
          side: BorderSide(color: wab.textColor, width: 1.8),
        ),
      ),
    );
  }
}

/// Inset from each end of a fish-tail track to the marker's travel limit.
/// Shared so the hit test and the painter agree on where the ends are.
const double _kTrackInset = 9.0;

/// Horizontal switch using a rotated 古籍魚尾 / black-corner marker rather than
/// a modern pill thumb. The marker moves between the two ends of a fine rule.
///
/// Tab reaches it, Enter or Space turns it, and the focus is ruled round as on
/// a button. A screen reader hears a switch, on or off, by its [label]; a
/// press on the label turns it too.
class WabSwitch extends StatefulWidget {
  const WabSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? label;

  @override
  State<WabSwitch> createState() => _WabSwitchState();
}

class _WabSwitchState extends State<WabSwitch> {
  bool _focusShown = false;

  @override
  Widget build(BuildContext context) {
    final wab = WabTheme.of(context);
    final enabled = widget.onChanged != null;
    final turn = enabled ? () => widget.onChanged!(!widget.value) : null;
    return _labelled(
      context,
      label: widget.label,
      gap: 5,
      onPressed: turn,
      control: Semantics(
        container: true,
        toggled: widget.value,
        enabled: enabled,
        child: FocusableActionDetector(
          enabled: enabled,
          mouseCursor:
              enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
          onShowFocusHighlight: (v) {
            if (_focusShown != v) setState(() => _focusShown = v);
          },
          actions: wabPressActions(turn),
          child: wabFocusRing(
            wab,
            shown: _focusShown && enabled,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: turn,
              child: SizedBox(
                width: 58,
                height: 25,
                child: CustomPaint(
                  painter: _FishTailTrackPainter(
                    value: widget.value ? 1.0 : 0.0,
                    enabled: enabled,
                    binary: true,
                    ink: wab.textColor,
                    line: wab.lineColor,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Of a slider's whole way, what one press of an arrow moves it.
const double _kSliderStep = .05;

class _MoveIntent extends Intent {
  const _MoveIntent(this.steps);
  final int steps;
}

/// Slider/progress language derived from a horizontalized book-page 魚尾.
///
/// Tab reaches it and the arrows move it, a twentieth of the way at a time. A
/// screen reader hears a slider by its [label], which is not drawn, and how
/// far along it is.
class WabSlider extends StatefulWidget {
  const WabSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 1,
    this.label,
  });

  final double value;
  final ValueChanged<double>? onChanged;
  final double min;
  final double max;
  final String? label;

  @override
  State<WabSlider> createState() => _WabSliderState();
}

class _WabSliderState extends State<WabSlider> {
  bool _focusShown = false;

  double get _span => widget.max - widget.min;

  /// How far along it is, from 0 to 1.
  double get _along => _span == 0
      ? 0
      : ((widget.value - widget.min) / _span).clamp(0.0, 1.0).toDouble();

  double _moved(int steps) =>
      (_along + steps * _kSliderStep).clamp(0.0, 1.0).toDouble();

  void _to(double along) => widget.onChanged?.call(widget.min + _span * along);

  void _toDx(double dx, double width) {
    final span = width - _kTrackInset * 2;
    _to(span <= 0 ? 0 : ((dx - _kTrackInset) / span).clamp(0.0, 1.0));
  }

  static String _said(double along) => '${(along * 100).round()}%';

  @override
  Widget build(BuildContext context) {
    final wab = WabTheme.of(context);
    final enabled = widget.onChanged != null;
    return Semantics(
      container: true,
      slider: true,
      enabled: enabled,
      label: widget.label,
      value: _said(_along),
      increasedValue: _said(_moved(1)),
      decreasedValue: _said(_moved(-1)),
      onIncrease: enabled ? () => _to(_moved(1)) : null,
      onDecrease: enabled ? () => _to(_moved(-1)) : null,
      child: FocusableActionDetector(
        enabled: enabled,
        onShowFocusHighlight: (v) {
          if (_focusShown != v) setState(() => _focusShown = v);
        },
        // The track runs from left to right in every script.
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.arrowRight): _MoveIntent(1),
          SingleActivator(LogicalKeyboardKey.arrowUp): _MoveIntent(1),
          SingleActivator(LogicalKeyboardKey.arrowLeft): _MoveIntent(-1),
          SingleActivator(LogicalKeyboardKey.arrowDown): _MoveIntent(-1),
        },
        actions: {
          _MoveIntent: CallbackAction<_MoveIntent>(
            onInvoke: (move) {
              _to(_moved(move.steps));
              return null;
            },
          ),
        },
        child: wabFocusRing(
          wab,
          shown: _focusShown && enabled,
          child: SizedBox(
            height: 27,
            child: LayoutBuilder(
              builder: (context, constraints) => GestureDetector(
                excludeFromSemantics: true,
                behavior: HitTestBehavior.opaque,
                onTapDown: enabled
                    ? (d) => _toDx(d.localPosition.dx, constraints.maxWidth)
                    : null,
                onHorizontalDragUpdate: enabled
                    ? (d) => _toDx(d.localPosition.dx, constraints.maxWidth)
                    : null,
                child: CustomPaint(
                  painter: _FishTailTrackPainter(
                    value: _along,
                    enabled: enabled,
                    binary: false,
                    ink: wab.textColor,
                    line: wab.lineColor,
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FishTailTrackPainter extends CustomPainter {
  const _FishTailTrackPainter({
    required this.value,
    required this.enabled,
    required this.binary,
    required this.ink,
    required this.line,
  });

  final double value;
  final bool enabled;
  final bool binary;
  final Color ink;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final ink = this.ink.withValues(alpha: enabled ? .82 : .30);
    final line = this.line.withValues(alpha: enabled ? .78 : .36);
    final y = size.height / 2;
    const left = _kTrackInset;
    final right = size.width - _kTrackInset;
    final t = value.clamp(0.0, 1.0).toDouble();
    final x = left + (right - left) * t;

    canvas.drawLine(
      Offset(left, y),
      Offset(right, y),
      Paint()
        ..color = line
        ..strokeWidth = .8,
    );
    if (!binary) {
      canvas.drawLine(
        Offset(left, y),
        Offset(x, y),
        Paint()
          ..color = ink.withValues(alpha: .48)
          ..strokeWidth = 1.25,
      );
    }

    final top = Path()
      ..moveTo(x - 6.5, y - 8)
      ..lineTo(x + 6.5, y - 8)
      ..lineTo(x, y - .9)
      ..close();
    final bottom = Path()
      ..moveTo(x - 6.5, y + 8)
      ..lineTo(x + 6.5, y + 8)
      ..lineTo(x, y + .9)
      ..close();
    canvas.drawPath(top, Paint()..color = ink);
    canvas.drawPath(bottom, Paint()..color = ink);

    if (binary) {
      final tickPaint = Paint()
        ..color = line
        ..strokeWidth = .8;
      canvas.drawLine(Offset(left, y - 4), Offset(left, y + 4), tickPaint);
      canvas.drawLine(Offset(right, y - 4), Offset(right, y + 4), tickPaint);
    }
  }

  @override
  bool shouldRepaint(_FishTailTrackPainter old) =>
      old.value != value ||
      old.enabled != enabled ||
      old.binary != binary ||
      old.ink != ink ||
      old.line != line;
}

/// One of [items], chosen from a list that opens under it. [labelText] is its
/// name, shown and said to a screen reader.
class WabDropdown<T> extends StatelessWidget {
  const WabDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.hintText,
    this.labelText,
  });

  final T? value;
  final Map<T, String> items;
  final ValueChanged<T?>? onChanged;
  final String? hintText;
  final String? labelText;

  @override
  Widget build(BuildContext context) {
    final wab = WabTheme.of(context);
    return DropdownButtonFormField<T>(
      initialValue: value,
      items: items.entries
          .map((e) => DropdownMenuItem<T>(value: e.key, child: Text(e.value)))
          .toList(),
      onChanged: onChanged,
      dropdownColor: wab.surfaceColor,
      style: TextStyle(
        color: wab.textColor,
        fontFamilyFallback: WabFonts.of(context).kaiFallback,
      ),
      decoration: wabInputDecoration(context, hintText: hintText).copyWith(
        labelText: labelText,
        labelStyle: TextStyle(color: wab.mutedColor),
        floatingLabelStyle: TextStyle(color: wab.textColor),
      ),
    );
  }
}
