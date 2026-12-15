import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show listEquals;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:wabisabi/wabisabi.dart';

import '../tokens/metrics.dart';

/// The vertical-text theme, carried on [ThemeData] beside the kit's own.
///
/// It holds what a column needs that a horizontal theme has no word for: the
/// cell, the gap between columns, and the face a bichig run is handed to.
/// Colours, faces for Han and Latin, and everything else come from
/// [WabTheme] — chaji is a theme *for* the kit, not a second one.
@immutable
class ChajiTheme extends ThemeExtension<ChajiTheme> {
  const ChajiTheme({
    this.cell = ChajiMetrics.cell,
    this.lineGap = ChajiMetrics.lineGap,
    this.columnCells = ChajiMetrics.columnCells,
    this.bichigStemShift = ChajiMetrics.bichigStemShift,
    this.bichigFamily = bundledBichigFamily,
    this.bichigFallback = const <String>[
      'Noto Sans Mongolian',
      'Mongolian Baiti',
    ],
  });

  /// The bichig face this package ships: Noto Sans Mongolian, under the SIL
  /// Open Font License, the face every bichig measurement here was taken in.
  ///
  /// The family name is the package's own — `packages/chaji/` in front of it,
  /// as Flutter addresses a package's font — so what loads under it is the
  /// shipped file and never an installed face that happens to share the usual
  /// name. [bichigFallback] follows it for a host that wants its own.
  static const String bundledBichigFamily = 'packages/chaji/ChajiBichig';

  /// 字身框 — see [ChajiMetrics.cell].
  final double cell;

  /// The gap between columns, as a fraction of [cell].
  final double lineGap;

  /// A column's length in cells where nothing constrains it.
  final int columnCells;

  /// The bichig stem's shift across its column, as a fraction of its own em.
  final double bichigStemShift;

  /// The face a bichig run is set in, and the chain after it.
  final String bichigFamily;
  final List<String> bichigFallback;

  /// The distance between two columns' centres: a cell and its gap.
  double get columnPitch => cell * (1 + lineGap);

  /// A column's length where nothing constrains it.
  double get columnLength => cell * columnCells;

  /// The theme in force at [context], or the defaults where an app has set
  /// none.
  ///
  /// A Cupertino app has no [ThemeData] to carry an extension, so there the
  /// defaults are what a widget sees unless a [ChajiThemeScope] is put above
  /// it. That is why this reads a scope first.
  static ChajiTheme of(BuildContext context) {
    final scoped = context
        .dependOnInheritedWidgetOfExactType<ChajiThemeScope>()
        ?.theme;
    if (scoped != null) return scoped;
    return Theme.of(context).extension<ChajiTheme>() ?? const ChajiTheme();
  }

  /// The kit's Material theme with this one on it.
  ///
  /// Takes the same arguments as [WabTheme.materialTheme] and passes them
  /// through: an app that already calls that calls this instead.
  static ThemeData materialTheme({
    Color? primaryColor,
    Color? secondaryColor,
    bool lightTheme = true,
    ChajiTheme chaji = const ChajiTheme(),
  }) {
    final base = WabTheme.materialTheme(
      primaryColor: primaryColor,
      secondaryColor: secondaryColor,
      lightTheme: lightTheme,
    );
    return base.copyWith(extensions: [...base.extensions.values, chaji]);
  }

  /// The kit's Cupertino theme, unchanged.
  ///
  /// [CupertinoThemeData] has no extensions, so this returns
  /// [WabTheme.cupertinoTheme] as it is and the column metrics travel in a
  /// [ChajiThemeScope] instead. Both are given here so an app pairs them the
  /// way it pairs the kit's two:
  ///
  /// ```dart
  /// CupertinoApp(
  ///   theme: ChajiTheme.cupertinoTheme(),
  ///   builder: (context, child) =>
  ///       ChajiThemeScope(theme: const ChajiTheme(), child: child!),
  /// )
  /// ```
  static CupertinoThemeData cupertinoTheme({
    Color? primaryColor,
    Color? secondaryColor,
    bool lightTheme = true,
  }) => WabTheme.cupertinoTheme(
    primaryColor: primaryColor,
    secondaryColor: secondaryColor,
    lightTheme: lightTheme,
  );

  @override
  ChajiTheme copyWith({
    double? cell,
    double? lineGap,
    int? columnCells,
    double? bichigStemShift,
    String? bichigFamily,
    List<String>? bichigFallback,
  }) => ChajiTheme(
    cell: cell ?? this.cell,
    lineGap: lineGap ?? this.lineGap,
    columnCells: columnCells ?? this.columnCells,
    bichigStemShift: bichigStemShift ?? this.bichigStemShift,
    bichigFamily: bichigFamily ?? this.bichigFamily,
    bichigFallback: bichigFallback ?? this.bichigFallback,
  );

  @override
  ChajiTheme lerp(ChajiTheme? other, double t) {
    if (other == null) return this;
    return ChajiTheme(
      cell: ui.lerpDouble(cell, other.cell, t)!,
      lineGap: ui.lerpDouble(lineGap, other.lineGap, t)!,
      // A column's length in cells and the face are not continuous: they
      // change at the halfway point rather than passing through values
      // neither theme holds.
      columnCells: t < 0.5 ? columnCells : other.columnCells,
      bichigStemShift: ui.lerpDouble(
        bichigStemShift,
        other.bichigStemShift,
        t,
      )!,
      bichigFamily: t < 0.5 ? bichigFamily : other.bichigFamily,
      bichigFallback: t < 0.5 ? bichigFallback : other.bichigFallback,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChajiTheme &&
          other.cell == cell &&
          other.lineGap == lineGap &&
          other.columnCells == columnCells &&
          other.bichigStemShift == bichigStemShift &&
          other.bichigFamily == bichigFamily &&
          listEquals(other.bichigFallback, bichigFallback);

  @override
  int get hashCode => Object.hash(
    cell,
    lineGap,
    columnCells,
    bichigStemShift,
    bichigFamily,
    Object.hashAll(bichigFallback),
  );
}

/// Carries a [ChajiTheme] to the widgets below it.
///
/// A Material app does not need this — [ChajiTheme.materialTheme] puts the
/// theme on [ThemeData], where a theme animation can reach it. A Cupertino
/// app has nowhere to put it, so it puts it here.
class ChajiThemeScope extends InheritedWidget {
  const ChajiThemeScope({required this.theme, required super.child, super.key});

  final ChajiTheme theme;

  @override
  bool updateShouldNotify(ChajiThemeScope oldWidget) =>
      theme != oldWidget.theme;
}
