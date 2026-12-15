/// 茶几 — an optional vertical-text theme for wabisabi.
///
/// A separate package on purpose. The kit carries no third-party dependency,
/// and this one carries two: the kit itself and vertext, whose native library
/// does the slotting. An app that sets its text horizontally depends on the
/// kit and ships no native library at all; an app that wants columns adds
/// this package and gets one.
library;

// The slotting itself, so that a host which wants to know what vertext makes
// of a text before it builds a widget — whether it is vertical at all, which
// way its columns advance — does not need a second dependency to ask.
export 'package:vertext/vertext.dart'
    show
        Horizontal,
        Layout,
        Progression,
        Slot,
        SlotKind,
        Vertical,
        VersionMismatch,
        layout,
        nativeVersion;

export 'components/chaji_column.dart';
export 'components/chaji_slot.dart';
export 'components/chaji_text.dart';
export 'theme/chaji_theme.dart';
export 'tokens/metrics.dart';
