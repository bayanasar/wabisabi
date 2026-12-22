import 'dart:ui' show SemanticsValidationResult;

import 'package:flutter/widgets.dart';

import '../theme/type_scale.dart';
import '../theme/typography.dart';
import '../theme/wab_theme.dart';

// How the kit's fields say what is wrong with them. Its own, not exported.

/// An error is a sentence for a person, not a code: never cut short.
const wabErrorLines = 4;

TextStyle wabErrorStyle(BuildContext context) => TextStyle(
      color: WabTheme.of(context).sealInkColor,
      fontSize: WabType.label,
      fontFamilyFallback: WabFonts.of(context).kaiFallback,
    );

/// Marks [child], a field, invalid to a screen reader while it is. Material
/// shows an error and reads it out, but does not mark the field itself; on the
/// web that is aria-invalid on the input.
///
/// valid, not none, without an error: an annotated Semantics always, so the
/// field keeps one node as the error comes and goes. With none the node
/// changed hands each time, and on the web the focused input was rebuilt empty
/// under the person typing.
Widget wabMarked({required bool invalid, required Widget child}) => Semantics(
      validationResult: invalid
          ? SemanticsValidationResult.invalid
          : SemanticsValidationResult.valid,
      child: child,
    );
