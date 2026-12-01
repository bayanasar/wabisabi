import 'package:flutter/material.dart';

import 'wab_theme.dart';

/// Registered package family names. Use these as the primary family; fallback
/// lists are only a last resort. This keeps CJK glyphs from switching between
/// platform fonts when the system default already covers the character.
///
/// [kWabKaiFamily] is the default: 全字庫正楷體 (`WabZhengKai`), which draws
/// Traditional Chinese and leaves Latin and Simplified forms to its chain,
/// [kWabKaiFallback]. For Simplified Chinese use [kWabHansKaiFamily] with
/// [kWabHansKaiFallback], or a [WabTypographyScope] with `simplified: true`.
const String kWabKaiFamily = 'packages/wabisabi/WabZhengKai';
const String kWabHansKaiFamily = 'packages/wabisabi/WabKai';
const String kWabDisplayFamily = 'packages/wabisabi/WabKai';
const String kWabMonoFamily = 'packages/wabisabi/WabMono';

/// Enforces the bundled Wabisabi face across a subtree, including Material
/// controls that take their text style from ThemeData.
///
/// With [simplified], the Simplified chain ([kWabHansKaiFallback]) instead of
/// the default one, so a Simplified line is drawn in one face. A style below
/// that names only its family, or none, takes the scope's fallback chain.
class WabTypographyScope extends StatelessWidget {
  const WabTypographyScope({
    super.key,
    this.simplified = false,
    required this.child,
  });

  /// Whether the subtree's Chinese is Simplified.
  final bool simplified;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final family = simplified ? kWabHansKaiFamily : kWabKaiFamily;
    final fallback = simplified ? kWabHansKaiFallback : kWabKaiFallback;
    final theme = Theme.of(context);
    final textTheme = theme.textTheme.apply(
      fontFamily: family,
      fontFamilyFallback: fallback,
    );
    return Theme(
      data: theme.copyWith(textTheme: textTheme),
      child: DefaultTextStyle.merge(
        style: TextStyle(fontFamily: family, fontFamilyFallback: fallback),
        child: child,
      ),
    );
  }
}
