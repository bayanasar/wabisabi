import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'wab_theme.dart';

/// The tiers [WabFontLoader] registers.
enum WabFontTier {
  /// The common cuts: the hanzi in common use, with CJK punctuation and
  /// kana. Registered on the web only.
  common,

  /// The full faces.
  full,
}

/// A face the loader registers: a family the chains name, such as
/// `packages/wabisabi/WabZhengKai`, and the asset key that holds it.
typedef _Face = ({String family, String asset});

/// Registers the kit's Chinese faces, which the manifest does not declare.
///
/// The web downloads every face in the font manifest before it draws its
/// first frame, so the manifest holds only the small ones: 文楷's Latin and
/// the monospace face. The Chinese faces are assets, in tiers that the
/// chains list full face first ([kWabKaiFallback] and the rest), and this
/// loader registers them:
///
/// - On the web, the common cuts first, the chain's own before the other,
///   then the full faces, 文楷 Medium last.
/// - Elsewhere, the full faces straight from the bundle.
///
/// Each family is registered as it arrives, and text already on screen is
/// laid out again in it. Call [load] once from `main`:
///
/// ```dart
/// Future<void> main() async {
///   WidgetsFlutterBinding.ensureInitialized();
///   WabFontLoader.load();
///   // Read from the bundle: wait, so the first frame has them.
///   if (!kIsWeb) await WabFontLoader.loaded(WabFontTier.full);
///   runApp(const App());
/// }
/// ```
abstract final class WabFontLoader {
  static const _fonts = 'packages/wabisabi/assets/fonts';
  static const _zhengKai = 'packages/wabisabi/WabZhengKai';
  static const _wenKai = 'packages/wabisabi/WabKai';

  static bool _started = false;
  static var _common = Completer<bool>();
  static var _full = Completer<bool>();
  static final _registered = ValueNotifier<Set<String>>(const {});

  /// Whether [load] has been called.
  static bool get started => _started;

  /// The families registered so far.
  static ValueListenable<Set<String>> get registered => _registered;

  /// Completes once every face of [tier] is in, or has failed: true if all
  /// were registered. It never completes with an error.
  ///
  /// Off the web there are no common cuts, so [WabFontTier.common]
  /// completes with [WabFontTier.full]. A tier [load] was told to skip
  /// completes with false.
  static Future<bool> loaded(WabFontTier tier) => switch (tier) {
        WabFontTier.common => _common.future,
        WabFontTier.full => _full.future,
      };

  /// Starts registering the kit's Chinese faces. Calling it again does
  /// nothing. It never throws: a face that fails to load is reported
  /// through [FlutterError.reportError], and the next one loads.
  ///
  /// - [simplified] puts 文楷's tiers before 正楷's, for an app whose text is
  ///   Simplified.
  /// - [full] is whether the web goes on to the full faces after the common
  ///   cuts. Off the web the full faces are all there is.
  /// - [display] is whether 文楷 Medium is registered, for display weights.
  static void load({
    bool simplified = false,
    bool full = true,
    bool display = true,
    AssetBundle? bundle,
  }) {
    if (_started) {
      return;
    }
    _started = true;
    unawaited(
      _run(
        plan(
          web: kIsWeb,
          simplified: simplified,
          full: full,
          display: display,
        ),
        bundle ?? rootBundle,
      ),
    );
  }

  /// The faces [load] registers, by tier, in order: each a family the
  /// chains name and the asset that holds it.
  @visibleForTesting
  static Map<WabFontTier, List<({String family, String asset})>> plan({
    required bool web,
    bool simplified = false,
    bool full = true,
    bool display = true,
  }) {
    _Face face(String family, String file) =>
        (family: family, asset: '$_fonts/$file');
    final zhengKai = [face(_zhengKai, 'WabZhengKai-Regular.ttf')];
    final wenKai = [face(_wenKai, 'WabKai-Regular.ttf')];
    final zhengKaiCommon = [
      face('${_zhengKai}Common', 'WabZhengKaiCommon-Regular.ttf'),
    ];
    final wenKaiCommon = [
      face('${_wenKai}Common', 'WabKaiCommon-Regular.ttf'),
      if (display) face('${_wenKai}Common', 'WabKaiCommon-Medium.ttf'),
    ];
    final medium = [
      if (display) face(_wenKai, 'WabKai-Medium.ttf'),
    ];
    return {
      WabFontTier.common: [
        if (web)
          ...simplified
              ? [...wenKaiCommon, ...zhengKaiCommon]
              : [...zhengKaiCommon, ...wenKaiCommon],
      ],
      WabFontTier.full: [
        if (!web || full)
          ...simplified
              ? [...wenKai, ...zhengKai, ...medium]
              : [...zhengKai, ...wenKai, ...medium],
      ],
    };
  }

  static Future<void> _run(
    Map<WabFontTier, List<_Face>> plan,
    AssetBundle bundle,
  ) async {
    final common = plan[WabFontTier.common]!;
    final full = plan[WabFontTier.full]!;
    final commonOk = await _loadAll(common, bundle);
    if (common.isNotEmpty) {
      _common.complete(commonOk);
    }
    if (full.isEmpty) {
      _full.complete(false);
      return;
    }
    final fullOk = await _loadAll(full, bundle);
    if (!_common.isCompleted) {
      _common.complete(fullOk);
    }
    _full.complete(fullOk);
  }

  static Future<bool> _loadAll(
    List<_Face> faces,
    AssetBundle bundle,
  ) async {
    var ok = true;
    for (final face in faces) {
      try {
        await (FontLoader(face.family)..addFont(bundle.load(face.asset)))
            .load();
        _registered.value = {..._registered.value, face.family};
      } catch (error, stack) {
        ok = false;
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stack,
            library: 'wabisabi',
            context: ErrorDescription(
              'while registering ${face.family} from ${face.asset}',
            ),
          ),
        );
      }
    }
    return ok;
  }

  /// Forgets that [load] was called, for a test that calls it again. The
  /// engine keeps the families already registered.
  @visibleForTesting
  static void debugReset() {
    _started = false;
    _common = Completer<bool>();
    _full = Completer<bool>();
    _registered.value = const {};
  }
}
