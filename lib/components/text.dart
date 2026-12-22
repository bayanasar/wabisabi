import 'dart:ui' show SemanticsValidationResult;

import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import 'form.dart';
import 'wab_utils.dart';
import 'wab_widget.dart';
import '../materials/rule_frame.dart';
import '../theme/typography.dart';
import '../theme/wab_colors.dart';
import '../theme/wab_theme.dart';
import '../theme/type_scale.dart';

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
        style: TextStyle(
          color: WabTheme.of(context).sealInkColor,
          fontSize: WabType.label,
          fontFamilyFallback: WabFonts.of(context).kaiFallback,
        ),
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
/// as its name; [errorText] and [suffix] are drawn
/// on the Material form only, as the Cupertino row has no slot for them.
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
      CupertinoTextFormFieldRow(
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
                style: TextStyle(color: WabTheme.of(context).mutedColor),
              ),
        padding: EdgeInsets.all(padding),
        style: TextStyle(color: WabTheme.of(context).textColor),
        decoration:
            _cupertinoFieldDecoration(WabTheme.of(context), WabRuleKind.thin),
      );

  @override
  Widget createMaterialWidget(BuildContext context) {
    final wab = WabTheme.of(context);
    // Material shows [errorText] and reads it out, but does not mark the field
    // itself invalid; on the web that is aria-invalid on the input.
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
        // An error is a sentence for a person, not a code: never cut short.
        errorMaxLines: 4,
        errorStyle: TextStyle(
          color: wab.sealInkColor,
          fontSize: WabType.label,
          fontFamilyFallback: WabFonts.of(context).kaiFallback,
        ),
        errorBorder: _ruled(wab.sealColor),
        focusedErrorBorder: _ruled(wab.sealColor),
        suffixIcon: suffix,
        contentPadding: EdgeInsets.symmetric(horizontal: padding, vertical: 12),
      ),
    );
    return Semantics(
      // valid, not none, without an error: an annotated Semantics always,
      // so the field keeps one node as the error comes and goes. With none
      // the node changed hands each time, and on the web the focused input
      // was rebuilt empty under the person typing.
      validationResult: errorText == null
          ? SemanticsValidationResult.valid
          : SemanticsValidationResult.invalid,
      child: field,
    );
  }

  static OutlineInputBorder _ruled(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(
          color: color,
          width: WabRuleFrame.ruleWidth(WabRuleKind.thin),
        ),
      );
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
