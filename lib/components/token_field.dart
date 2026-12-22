import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../materials/rule_frame.dart';
import '../theme/type_scale.dart';
import '../theme/typography.dart';
import '../theme/wab_theme.dart';
import '../tokens/material.dart';
import 'form.dart';
import 'list_row.dart';

/// How a token of [WabTokenField] is marked.
enum WabTokenTone {
  /// As typed.
  plain,

  /// Taken, but something about it needs the person's eye: ruled in seal
  /// red.
  warning,

  /// Cannot be used as it is: laid on seal red.
  error,
}

/// One entry of a [WabTokenField]: [label] as shown, [tone] for its mark,
/// and [note], the reason for the mark, said with it to a screen reader.
class WabToken {
  const WabToken(this.label, {this.tone = WabTokenTone.plain, this.note});

  final String label;
  final WabTokenTone tone;
  final String? note;
}

/// A suggestion offered under a [WabTokenField] while it is typed in:
/// [label] as shown, [detail] beside it, [value] what choosing it adds.
class WabTokenSuggestion {
  const WabTokenSuggestion({
    required this.label,
    required this.value,
    this.detail,
  });

  final String label;
  final String value;
  final String? detail;
}

/// A field whose entries become tokens: addresses, tags, names.
///
/// What is typed becomes a token at a separator (comma, semicolon, space,
/// either width, or a line break), at Enter and when the field loses the
/// focus; pasted text with separators becomes several at once. Text an
/// input method is still composing is left whole: a pinyin syllable break
/// is no separator. The field does not keep the
/// tokens: it hands each entry to [onAdd], trimmed, and draws [tokens] as
/// given, so the caller decides what an entry is and how it is marked.
///
/// Backspace in an empty field removes the last token, and each token has
/// a remove button that a screen reader hears as [removeLabel]. While
/// [suggestions] are given they are listed under the field: up and down
/// move through them, Enter or a tap chooses one, Escape leaves them.
class WabTokenField extends StatefulWidget {
  const WabTokenField({
    super.key,
    required this.tokens,
    required this.onAdd,
    required this.onRemove,
    required this.removeLabel,
    this.labelText,
    this.hintText,
    this.onChanged,
    this.suggestions = const [],
    this.focusNode,
    this.autofocus = false,
  });

  final List<WabToken> tokens;

  /// An entry to add, trimmed and never empty.
  final ValueChanged<String> onAdd;

  /// The index into [tokens] of one to take out.
  final ValueChanged<int> onRemove;

  /// What a screen reader hears for a token's remove button.
  final String Function(String label) removeLabel;
  final String? labelText;
  final String? hintText;

  /// The text not yet a token, as it changes: for the caller to fetch
  /// [suggestions] by.
  final ValueChanged<String>? onChanged;
  final List<WabTokenSuggestion> suggestions;
  final FocusNode? focusNode;
  final bool autofocus;

  /// What ends an entry.
  static const separators = {
    ',',
    ';',
    '，',
    '；',
    '、',
    ' ',
    '\u3000',
    '\n',
    '\r',
  };

  static bool _separates(int rune) =>
      separators.contains(String.fromCharCode(rune));

  @override
  State<WabTokenField> createState() => _WabTokenFieldState();
}

class _WabTokenFieldState extends State<WabTokenField> {
  final _text = TextEditingController();
  FocusNode? _ownFocus;
  int? _highlight;
  bool _dismissed = false;

  FocusNode get _focus =>
      widget.focusNode ?? (_ownFocus ??= FocusNode(debugLabel: 'token field'));

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
    _text.addListener(_onValue);
  }

  bool _composing = false;

  /// An input method that ends composing without changing the text says
  /// nothing to onChanged: what it left is split here.
  void _onValue() {
    final c = _text.value.composing;
    final now = c.isValid && !c.isCollapsed;
    final ended = _composing && !now;
    _composing = now;
    if (ended && _text.text.runes.any(WabTokenField._separates)) {
      _changed(_text.text);
    }
  }

  @override
  void didUpdateWidget(WabTokenField old) {
    super.didUpdateWidget(old);
    if (old.focusNode != widget.focusNode) {
      (old.focusNode ?? _ownFocus)?.removeListener(_onFocus);
      _focus.addListener(_onFocus);
    }
    // New suggestions, not merely a new list of the same: the highlight
    // and an Escape stand until what is offered changes.
    if (!_sameSuggestions(old.suggestions, widget.suggestions)) {
      _highlight = null;
      _dismissed = false;
    }
    if (_highlight case final h? when h >= widget.suggestions.length) {
      _highlight = null;
    }
  }

  static bool _sameSuggestions(
    List<WabTokenSuggestion> a,
    List<WabTokenSuggestion> b,
  ) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].value != b[i].value || a[i].label != b[i].label) return false;
    }
    return true;
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocus);
    _text.removeListener(_onValue);
    _ownFocus?.dispose();
    _text.dispose();
    super.dispose();
  }

  void _onFocus() {
    if (_focus.hasFocus) {
      // Come back to: what is offered is offered again.
      _dismissed = false;
    } else {
      _commit(_text.text);
      _highlight = null;
    }
    setState(() {});
  }

  bool get _offering =>
      _focus.hasFocus && !_dismissed && widget.suggestions.isNotEmpty;

  /// Adds every entry in [text], and clears the field.
  void _commit(String text) {
    for (final entry in _split(text)) {
      widget.onAdd(entry);
    }
    if (_text.text.isNotEmpty) {
      _text.clear();
      widget.onChanged?.call('');
    }
  }

  static List<String> _split(String text) {
    final entries = <String>[];
    final current = StringBuffer();
    for (final rune in text.runes) {
      final c = String.fromCharCode(rune);
      if (WabTokenField._separates(rune)) {
        if (current.toString().trim().isNotEmpty) {
          entries.add(current.toString().trim());
        }
        current.clear();
      } else {
        current.write(c);
      }
    }
    if (current.toString().trim().isNotEmpty) {
      entries.add(current.toString().trim());
    }
    return entries;
  }

  void _changed(String text) {
    // Already split, by _onValue as composing ended.
    if (text != _text.text) return;
    // Changed text offers something else: nothing is highlighted in it.
    _highlight = null;
    final composing = _text.value.composing;
    final unfinished = composing.isValid && !composing.isCollapsed;
    // Code points, not grapheme clusters: \r\n is one cluster, and two
    // separators. The field has no line limit, so a line break typed or
    // pasted reaches here: a single-line field drops it before onChanged.
    if (!unfinished && text.runes.any(WabTokenField._separates)) {
      // Everything up to the last separator is entries; after it, the
      // start of the next one.
      var cut = text.length;
      while (cut > 0 &&
          !WabTokenField.separators.contains(text.substring(cut - 1, cut))) {
        cut--;
      }
      final done = text.substring(0, cut);
      final rest = text.substring(cut);
      for (final entry in _split(done)) {
        widget.onAdd(entry);
      }
      _text.value = TextEditingValue(
        text: rest,
        selection: TextSelection.collapsed(offset: rest.length),
      );
      widget.onChanged?.call(rest);
    } else {
      widget.onChanged?.call(text);
    }
    // Also when emptied: the hint comes back.
    setState(() => _dismissed = text.isEmpty && _dismissed);
  }

  void _choose(WabTokenSuggestion s) {
    widget.onAdd(s.value);
    _text.clear();
    widget.onChanged?.call('');
    // Shown so whether or not the caller rebuilds: the highlight gone, the
    // hint back.
    setState(() => _highlight = null);
    _focus.requestFocus();
  }

  static bool _modified() {
    final k = HardwareKeyboard.instance;
    return k.isControlPressed || k.isMetaPressed || k.isAltPressed;
  }

  static bool _isEnter(LogicalKeyboardKey key) =>
      key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter;

  void _submit(String text) {
    _commit(text);
    setState(() {});
    _focus.requestFocus();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.backspace &&
        _text.text.isEmpty &&
        widget.tokens.isNotEmpty) {
      widget.onRemove(widget.tokens.length - 1);
      return KeyEventResult.handled;
    }
    // Enter adds what is typed, as a separator would, and is no line
    // break: unless a suggestion is highlighted, chosen below. With
    // Control, Meta or Alt it is a shortcut of the page's. An input method
    // composing takes it to end composing: the platform has it, and no
    // shortcut of the page's, such as a dialog's Enter, goes off.
    if (_isEnter(key) && _modified()) return KeyEventResult.ignored;
    if (_isEnter(key) && _composing) {
      return KeyEventResult.skipRemainingHandlers;
    }
    if (_isEnter(key) && (_highlight == null || !_offering)) {
      _submit(_text.text);
      return KeyEventResult.handled;
    }
    if (!_offering) return KeyEventResult.ignored;
    final n = widget.suggestions.length;
    if (key == LogicalKeyboardKey.arrowDown) {
      setState(() => _highlight = ((_highlight ?? -1) + 1) % n);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      setState(() => _highlight = ((_highlight ?? n) - 1 + n) % n);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape) {
      setState(() {
        _dismissed = true;
        _highlight = null;
      });
      return KeyEventResult.handled;
    }
    final h = _highlight;
    if (_isEnter(key) && h != null && h < n) {
      _choose(widget.suggestions[h]);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final wab = WabTheme.of(context);
    final kai = WabFonts.of(context).kaiFallback;
    final field = InputDecorator(
      isFocused: _focus.hasFocus,
      isEmpty: widget.tokens.isEmpty && _text.text.isEmpty,
      decoration: wabInputDecoration(
        context,
        hintText: widget.tokens.isEmpty ? widget.hintText : null,
        kind: WabRuleKind.thin,
      ).copyWith(
        // Said once, with the text field (below), not again here.
        label: switch (widget.labelText) {
          final l? => ExcludeSemantics(child: Text(l)),
          null => null,
        },
        labelStyle: TextStyle(color: wab.mutedColor),
        floatingLabelStyle: TextStyle(color: wab.textColor),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
      ),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final (i, token) in widget.tokens.indexed)
            _Chip(
              token: token,
              removeLabel: widget.removeLabel(token.label),
              onRemove: () => widget.onRemove(i),
            ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 96),
            child: IntrinsicWidth(
              child: Focus(
                onKeyEvent: _onKey,
                skipTraversal: true,
                canRequestFocus: false,
                // The field's name, said with the text being typed.
                child: MergeSemantics(
                  child: Semantics(
                    label: widget.labelText,
                    child: TextField(
                      controller: _text,
                      focusNode: _focus,
                      autofocus: widget.autofocus,
                      onChanged: _changed,
                      onSubmitted: _submit,
                      // No line limit: a single-line field would drop the
                      // line breaks of a pasted list before _changed
                      // splits on them. Enter adds (_onKey).
                      maxLines: null,
                      textInputAction: TextInputAction.next,
                      // On the web an address keyboard is an <input>, which
                      // drops the line breaks of a paste; a multiline one
                      // is a <textarea>, which keeps them.
                      keyboardType: kIsWeb
                          ? TextInputType.multiline
                          : TextInputType.emailAddress,
                      autocorrect: false,
                      enableSuggestions: false,
                      style: TextStyle(
                        color: wab.textColor,
                        fontSize: WabType.body,
                        fontFamilyFallback: kai,
                      ),
                      decoration: InputDecoration.collapsed(
                        hintText: null,
                        border: InputBorder.none,
                      ).copyWith(isDense: true),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
    // All of it is the text field's own as far as a press goes: pressing a
    // suggestion, a token's remove button or the field around the text,
    // with a mouse or on the web, does not take the focus away first, and
    // with it the text not yet a token.
    return TextFieldTapRegion(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(onTap: _focus.requestFocus, child: field),
          if (_offering)
            DecoratedBox(
              decoration: BoxDecoration(
                color: wab.surfaceColor,
                border: Border.all(
                  color: wab.lineColor,
                  width: WabRuleFrame.ruleWidth(WabRuleKind.thin),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final (i, s) in widget.suggestions.indexed)
                    ExcludeFocus(
                      child: WabListRow(
                        title: Text(s.label),
                        subtitle: s.detail == null ? null : Text(s.detail!),
                        selected: i == _highlight,
                        onTap: () => _choose(s),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.token,
    required this.removeLabel,
    required this.onRemove,
  });

  final WabToken token;
  final String removeLabel;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final wab = WabTheme.of(context);
    final kai = WabFonts.of(context).kaiFallback;
    final error = token.tone == WabTokenTone.error;
    final marked = token.tone != WabTokenTone.plain;
    final ink = error ? WAB_SEAL_TEXT : wab.textColor;
    return Container(
      padding: const EdgeInsetsDirectional.only(start: 8),
      decoration: BoxDecoration(
        color: error ? wab.sealColor : wab.surfaceColor,
        border: Border.all(
          color: marked ? wab.sealColor : wab.lineColor,
          width: WabRuleFrame.ruleWidth(
            marked ? WabRuleKind.single : WabRuleKind.thin,
          ),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // A token longer than the field is cut short, never past its edge.
          Flexible(
            child: Semantics(
              container: true,
              label: [
                token.label,
                if (token.note case final note?) note,
              ].join(', '),
              excludeSemantics: true,
              child: Text(
                token.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: ink,
                  fontSize: WabType.gloss,
                  fontFamilyFallback: kai,
                ),
              ),
            ),
          ),
          Semantics(
            container: true,
            button: true,
            label: removeLabel,
            // Its own tap, as the button's is excluded with the rest.
            onTap: onRemove,
            excludeSemantics: true,
            child: InkResponse(
              onTap: onRemove,
              canRequestFocus: false,
              radius: 12,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Icon(Icons.close, size: WabType.body, color: ink),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
