import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import 'form.dart';
import 'invalid.dart';
import 'wab_utils.dart';
import 'wab_widget.dart';
import '../materials/rule_frame.dart';
import '../theme/typography.dart';
import '../theme/wab_colors.dart';
import '../theme/wab_theme.dart';

BoxDecoration _cupertinoFieldDecoration(WabColors wab, WabRuleKind kind) =>
    BoxDecoration(
      color: wab.scratchColor.withValues(alpha: .58),
      border: Border.all(
        color: wab.lineColor.withValues(alpha: .82),
        width: WabRuleFrame.ruleWidth(kind),
      ),
    );

/// Inline validation message.
///
/// The ink is the kit's 朱砂 seal red rather than Material's `Colors.red`,
/// which never belonged in this palette, and it follows the theme.
class WabWarningText extends StatelessWidget {
  const WabWarningText({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: wabErrorStyle(context),
      );
}

/// Single-line text field uses the thin book rule (the inner rule of a double
/// frame). Multi-line fields use [WabRuleKind.single] in `form.dart`.
///
/// Everything a sign-in form needs reaches the field underneath: a
/// [controller] and [focusNode], [autofillHints] for password managers (wrap
/// the form in an [AutofillGroup]), the keyboard's [keyboardType] and
/// [textInputAction], [onFieldSubmitted] for Enter. [labelText] names the
/// field to a screen reader as well as on screen, and [errorText] is shown
/// under it in the theme's seal red and read out with it. On the Cupertino
/// form [labelText] is the row's prefix, which the field's semantics take in
/// as its name.
class WabTextFormField extends WabWidget {
  const WabTextFormField({
    super.key,
    this.validator,
    this.callback,
    this.hint,
    this.hintText,
    this.obscureText = false,
    this.borderRadius = 0.0,
    this.padding = 15.0,
    this.controller,
    this.focusNode,
    this.autofocus = false,
    this.enabled,
    this.readOnly = false,
    this.labelText,
    this.errorText,
    this.suffix,
    this.keyboardType,
    this.textInputAction,
    this.onFieldSubmitted,
    this.autofillHints,
    this.autocorrect = true,
    this.enableSuggestions = true,
  });

  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? callback;
  final String? hint;
  final String? hintText;
  final bool obscureText;
  final double borderRadius;
  final double padding;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final bool autofocus;
  final bool? enabled;
  final bool readOnly;
  final String? labelText;
  final String? errorText;
  final Widget? suffix;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onFieldSubmitted;
  final Iterable<String>? autofillHints;
  final bool autocorrect;
  final bool enableSuggestions;

  @override
  CupertinoTextFormFieldRow createCupertinoWidget(BuildContext context) =>
      _CupertinoRow(
        errorText: errorText,
        suffix: suffix,
        controller: controller,
        focusNode: focusNode,
        autofocus: autofocus,
        enabled: enabled ?? true,
        readOnly: readOnly,
        obscureText: obscureText,
        validator: validator,
        onChanged: callback,
        onFieldSubmitted: onFieldSubmitted,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        autofillHints: autofillHints,
        autocorrect: autocorrect,
        enableSuggestions: enableSuggestions,
        placeholder: hint ?? hintText,
        prefix: labelText == null
            ? null
            : Text(
                labelText!,
                style: TextStyle(
                  color: WabTheme.of(context).mutedColor,
                  fontFamilyFallback: WabFonts.of(context).kaiFallback,
                ),
              ),
        padding: EdgeInsets.all(padding),
        style: TextStyle(
          color: WabTheme.of(context).textColor,
          fontFamilyFallback: WabFonts.of(context).kaiFallback,
        ),
        box: _cupertinoFieldDecoration(WabTheme.of(context), WabRuleKind.thin),
      );

  @override
  Widget createMaterialWidget(BuildContext context) {
    final wab = WabTheme.of(context);
    final field = TextFormField(
      controller: controller,
      focusNode: focusNode,
      autofocus: autofocus,
      enabled: enabled,
      readOnly: readOnly,
      obscureText: obscureText,
      validator: validator,
      onChanged: callback,
      onFieldSubmitted: onFieldSubmitted,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      autofillHints: autofillHints,
      autocorrect: autocorrect,
      enableSuggestions: enableSuggestions,
      style: TextStyle(color: wab.textColor),
      decoration: wabInputDecoration(
        context,
        hintText: hint ?? hintText,
        kind: WabRuleKind.thin,
      ).copyWith(
        labelText: labelText,
        labelStyle: TextStyle(color: wab.mutedColor),
        floatingLabelStyle: TextStyle(color: wab.textColor),
        errorText: errorText,
        errorMaxLines: wabErrorLines,
        errorStyle: wabErrorStyle(context),
        errorBorder: _ruled(wab.sealColor),
        focusedErrorBorder: _ruled(wab.sealColor),
        // The slot is at least 48 high; what is lower goes to its middle.
        suffixIcon: suffix == null
            ? null
            : Align(widthFactor: 1, heightFactor: 1, child: suffix),
        contentPadding: EdgeInsets.symmetric(horizontal: padding, vertical: 12),
      ),
    );
    return wabMarked(invalid: errorText != null, child: field);
  }

  static OutlineInputBorder _ruled(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(
          color: color,
          width: WabRuleFrame.ruleWidth(WabRuleKind.thin),
        ),
      );
}

/// Flutter's row, with what its constructor has no place for: an error the
/// caller knows of, in the row's own slot under the field, and a suffix.
///
/// It takes apart what Flutter's builder returns, which no signature promises
/// to be a [CupertinoFormRow]. Should a Flutter upgrade change that, the cast
/// throws on iOS and macOS and nothing fails to compile; the tests "on the
/// Cupertino form" draw it on any host, and fail first.
class _CupertinoRow extends CupertinoTextFormFieldRow {
  _CupertinoRow({
    required this.errorText,
    required this.suffix,
    required this.box,
    super.controller,
    super.focusNode,
    super.autofocus,
    super.enabled,
    super.readOnly,
    super.obscureText,
    super.validator,
    super.onChanged,
    super.onFieldSubmitted,
    super.keyboardType,
    super.textInputAction,
    super.autofillHints,
    super.autocorrect,
    super.enableSuggestions,
    super.placeholder,
    super.prefix,
    super.padding,
    super.style,
    // Drawn here, round the field and its suffix.
  }) : super(decoration: null);

  final String? errorText;
  final Widget? suffix;
  final BoxDecoration box;

  @override
  FormFieldBuilder<String> get builder => (field) {
        final row = super.builder(field) as CupertinoFormRow;
        return CupertinoFormRow(
          prefix: row.prefix,
          padding: row.padding,
          // The validator's first, as on the Material form. The caller's is
          // no forceErrorText: a form would never be valid while it stands.
          error: switch (field.errorText ?? errorText) {
            final error? => WabWarningText(text: error),
            null => null,
          },
          child: DecoratedBox(
            decoration: box,
            child: Row(
              children: [
                Expanded(
                  child: wabMarked(
                    invalid: errorText != null,
                    child: row.child,
                  ),
                ),
                if (suffix case final suffix?)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 6),
                    child: suffix,
                  ),
              ],
            ),
          ),
        );
      };
}

/// Owns its [TextEditingController] so the field keeps its text and caret
/// across rebuilds, and disposes it. A null [value] is an empty field, not the
/// string "null".
class WabNumberFormField extends StatefulWidget {
  const WabNumberFormField({
    super.key,
    this.value,
    this.callback,
    this.maxLength,
    this.labelText,
  });

  final int? value;
  final ValueChanged<String>? callback;
  final int? maxLength;
  final String? labelText;

  @override
  State<WabNumberFormField> createState() => _WabNumberFormFieldState();
}

class _WabNumberFormFieldState extends State<WabNumberFormField> {
  late final TextEditingController _controller =
      TextEditingController(text: _textFor(widget.value));

  static String _textFor(int? value) => value?.toString() ?? '';

  List<TextInputFormatter> get _formatters => [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(widget.maxLength),
      ];

  @override
  void didUpdateWidget(WabNumberFormField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value == oldWidget.value) return;
    final text = _textFor(widget.value);
    if (_controller.text != text) _controller.text = text;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      wabIsIos() ? _buildCupertino(context) : _buildMaterial(context);

  Widget _buildCupertino(BuildContext context) => CupertinoTextField(
        controller: _controller,
        onSubmitted: widget.callback,
        placeholder: widget.labelText,
        keyboardType: TextInputType.number,
        style: TextStyle(color: WabTheme.of(context).textColor),
        decoration:
            _cupertinoFieldDecoration(WabTheme.of(context), WabRuleKind.thin),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        inputFormatters: _formatters,
      );

  Widget _buildMaterial(BuildContext context) {
    final wab = WabTheme.of(context);
    return TextField(
      controller: _controller,
      onSubmitted: widget.callback,
      style: TextStyle(color: wab.textColor),
      decoration: wabInputDecoration(
        context,
        hintText: widget.labelText,
        kind: WabRuleKind.thin,
      ).copyWith(
        labelText: widget.labelText,
        labelStyle: TextStyle(color: wab.textColor.withValues(alpha: 0.7)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
      keyboardType: TextInputType.number,
      inputFormatters: _formatters,
    );
  }
}

/// A field to search with, named to a screen reader by its hint, or by
/// [labelText] where that says more.
class WabSearchField extends WabWidget {
  const WabSearchField({
    super.key,
    this.onChanged,
    this.onSubmitted,
    this.controller,
    this.hintText = 'Search',
    this.labelText,
  });

  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextEditingController? controller;
  final String hintText;

  /// Its name to a screen reader, not drawn, on the Material form. When null,
  /// it is [hintText], which is gone from the field once something is written.
  final String? labelText;

  @override
  CupertinoSearchTextField createCupertinoWidget(BuildContext context) {
    final wab = WabTheme.of(context);
    return CupertinoSearchTextField(
      controller: controller,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      placeholder: hintText,
      backgroundColor: wab.scratchColor.withValues(alpha: .58),
      style: TextStyle(color: wab.textColor),
      placeholderStyle: TextStyle(color: wab.textColor.withValues(alpha: 0.5)),
      borderRadius: BorderRadius.zero,
      padding: const EdgeInsets.symmetric(vertical: 12),
    );
  }

  @override
  Widget createMaterialWidget(BuildContext context) {
    final wab = WabTheme.of(context);
    return MergeSemantics(
      child: Semantics(
        label: labelText ?? hintText,
        child: TextField(
          controller: controller,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          style: TextStyle(color: wab.textColor),
          cursorColor: wab.textColor,
          decoration: wabInputDecoration(
            context,
            prefixIcon: Icon(Icons.search, color: wab.textColor),
            kind: WabRuleKind.thin,
          ).copyWith(
            // Not said twice while it is there.
            hint: ExcludeSemantics(
              child: Text(
                hintText,
                // As the field would have drawn it.
                style: Theme.of(context)
                    .textTheme
                    .bodyLarge
                    ?.copyWith(color: wab.mutedColor),
              ),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),
      ),
    );
  }
}
