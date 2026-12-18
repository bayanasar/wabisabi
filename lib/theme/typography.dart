import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import 'font_loader.dart';
import 'wab_theme.dart';

/// Registered package family names. Use these as the primary family; fallback
/// lists are only a last resort. This keeps CJK glyphs from switching between
/// platform fonts when the system default already covers the character.
///
/// [kWabKaiFamily] is the default: 全字庫正楷體 (`WabZhengKai`), which draws
/// every hanzi in the BMP and leaves Latin and the supplementary planes to
/// its chain, [kWabKaiFallback]. For Simplified Chinese in 文楷 use
/// [kWabHansKaiFamily] with [kWabHansKaiFallback], or a [WabTypographyScope]
/// with `simplified: true`.
const String kWabKaiFamily = 'packages/wabisabi/WabZhengKai';
const String kWabHansKaiFamily = 'packages/wabisabi/WabKai';
const String kWabDisplayFamily = 'packages/wabisabi/WabKai';
const String kWabMonoFamily = 'packages/wabisabi/WabMono';

/// The chains a subtree's text is drawn in: the default ones, or the
/// Simplified ones below a [WabTypographyScope] with `simplified: true`.
///
/// The kit's components take their faces from here, never from the constants
/// directly, so that in a Simplified subtree their Chinese is drawn in one
/// face too. A consumer's own styles can do the same.
@immutable
class WabFonts {
  const WabFonts._({
    required this.kaiFamily,
    required this.kaiFallback,
    required this.monoFallback,
    required this.displayFallback,
  });

  /// The default chains: 正楷 first for Traditional Chinese.
  static const WabFonts standard = WabFonts._(
    kaiFamily: kWabKaiFamily,
    kaiFallback: kWabKaiFallback,
    monoFallback: kWabMonoFallback,
    displayFallback: kWabDisplayFallback,
  );

  /// The Simplified chains: 文楷 first, which has every Simplified form.
  static const WabFonts simplified = WabFonts._(
    kaiFamily: kWabHansKaiFamily,
    kaiFallback: kWabHansKaiFallback,
    monoFallback: kWabHansMonoFallback,
    displayFallback: kWabHansDisplayFallback,
  );

  /// The Kai family, for body text.
  final String kaiFamily;

  /// The Kai fallback chain.
  final List<String> kaiFallback;

  /// The monospace fallback chain, after [kWabMonoFamily].
  final List<String> monoFallback;

  /// The display fallback chain, after [kWabDisplayFamily].
  final List<String> displayFallback;

  /// The chains in force at [context]: [simplified] below a
  /// `WabTypographyScope(simplified: true)`, otherwise [standard].
  static WabFonts of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_WabFontsScope>()?.fonts ??
      standard;
}

class _WabFontsScope extends InheritedWidget {
  const _WabFontsScope({required this.fonts, required super.child});

  final WabFonts fonts;

  @override
  bool updateShouldNotify(_WabFontsScope oldWidget) => fonts != oldWidget.fonts;
}

/// Enforces the bundled Wabisabi face across a subtree, including Material
/// controls that take their text style from ThemeData.
///
/// With [simplified], the Simplified chain ([kWabHansKaiFallback]) instead of
/// the default one, so a Simplified line is drawn in one face. A style below
/// that names only its family, or none, takes the scope's fallback chain.
/// The kit's components below it take their chains from [WabFonts.of], so
/// they follow it too.
class WabTypographyScope extends StatelessWidget {
  const WabTypographyScope({
    super.key,
    this.simplified = false,
    required this.child,
  });

  /// Whether the subtree's Chinese is Simplified.
  final bool simplified;

  final Widget child;

  static var _warned = false;

  @override
  Widget build(BuildContext context) {
    assert(() {
      // Off the web the manifest has the faces, so only the web can miss
      // the loader.
      if (kIsWeb && !WabFontLoader.started && !_warned) {
        _warned = true;
        debugPrint(
          'wabisabi: WabTypographyScope built before WabFontLoader.load() was '
          'called. On a web build deferred by defer_web_fonts, Chinese is '
          'then drawn in system fonts. Call WabFontLoader.load() once from '
          'main().',
        );
      }
      return true;
    }());
    final fonts = simplified ? WabFonts.simplified : WabFonts.standard;
    final family = fonts.kaiFamily;
    final fallback = fonts.kaiFallback;
    final theme = Theme.of(context);
    final textTheme = theme.textTheme.apply(
      fontFamily: family,
      fontFamilyFallback: fallback,
    );
    return _WabFontsScope(
      fonts: fonts,
      child: Theme(
        data: theme.copyWith(textTheme: textTheme),
        child: DefaultTextStyle.merge(
          style: TextStyle(fontFamily: family, fontFamilyFallback: fallback),
          child: child,
        ),
      ),
    );
  }
}
