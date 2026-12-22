# chaji 茶几

An optional vertical-text theme for [wabisabi](../..): Han set upright in
columns, bichig joined and turned as one run, punctuation where the face puts
it. [vertext](https://github.com/bayanasar/vertext) decides every slot; chaji
measures and draws them in the kit's materials.

Read-only. It draws text; it does not edit it.

```dart
MaterialApp(
  theme: ChajiTheme.materialTheme(),
  home: const Scaffold(
    body: ChajiText('山川异域，风月同天'),
  ),
);
```

## Why it is a separate package

The kit carries no third-party runtime dependency, and chaji carries two: the
kit, and vertext, whose native library does the slotting. An app that sets its
text horizontally depends on the kit alone and ships no native library; an app
that wants columns adds this package and gets one. That is the whole reason
for the split — not taste.

A consequence worth knowing before you add it: vertext is a Rust library
compiled by a build hook, so this package needs a Rust toolchain on the
machine that builds the app, and the Android NDK for an Android build. See the
binding's README for what each platform needs and where each has been run.

## What decides what

| | Decided by |
|---|---|
| Which characters go upright, which turn, which Latin word is one unit, where a bichig run begins and ends | vertext |
| Which way the columns advance | vertext, from what the app passes it; chaji reads it back and never assumes |
| Where a pause mark sits in its frame | the face, through its `vert` feature — a Mainland face puts it in the corner, a Taiwan or Hong Kong face in the centre |
| How long a column is, where it breaks, how wide the gutter is | chaji, from `ChajiTheme` and the space it is given |
| The ink, the paper, the faces for Han and Latin | wabisabi |

The rules chaji holds to, because breaking any of them ruins a document
quietly:

- **Nothing is substituted.** No vertical presentation form (U+FE10–U+FE4F)
  is ever drawn in place of a character the author typed. What a reader copies
  out of a column is the text that went into it. Appearance is ours; content
  is not.
- **A run is never cut.** A bichig word turns as one slot. If what is left of
  a column cannot hold it, it begins the next one; if no column can hold it,
  it overruns rather than being divided.
- **No column opens on a mark that may not open a line.** CLReq 6.1.1. The
  page holds those marks two ways at once — a no-break group for the ones its
  tables name, and the browser's own line breaking for the rest — and chaji,
  which breaks its columns itself, owes both. So the rule is read off the
  page's `may_not_start_a_line`, `may_not_end_a_line` and `joins` tables in
  the pinned vertext commit, and matched against a slot's text rather than
  its kind: vertext reports a lone `？` as a neutral slot and a `:` as one
  that turns, and a rule written against the kinds would let either open a
  column. A run of connectors, `好～～～`, goes over with the character before
  it, and a dash and an ellipsis, two slots each, go over whole. A connector
  right after a dash, `甲——～乙`, holds to the dash: there the page leaves it
  to the browser, which lets some of them begin a line, and CLReq lets none.
- **No column of prose breaks before a space.** The space closes the column
  instead, hanging past its end and taking none of its length, as on the
  page. Nor does it part a mark from what the mark belongs to: a `。` with a
  space before it may not open a column, and a `（` with a space after it may
  not close one. There chaji holds more than the page, where the browser
  breaks after the space. A no-break space keeps both its neighbours. In code
  a space is indentation, a cell like any other.

A column is painted, so nothing inside it reaches a screen reader on its own:
`ChajiText` gives the whole passage once as its semantic label, as the author
wrote it.

Where vertext answers that a text is horizontal — its Latin outweighs its
vertical script — `ChajiText` draws ordinary horizontal text, because that is
what vertext said the text is.

## The theme

`ChajiTheme` rides on `ThemeData` beside the kit's own and holds what a column
needs that a horizontal theme has no word for: the cell, the gap between
columns, the column's length in cells, and the bichig face.

```dart
ChajiTheme.materialTheme(chaji: const ChajiTheme(cell: 24))
```

A Cupertino app has no `ThemeData` to carry an extension, so there the
metrics travel in a `ChajiThemeScope`:

```dart
CupertinoApp(
  theme: ChajiTheme.cupertinoTheme(),
  builder: (context, child) =>
      ChajiThemeScope(theme: const ChajiTheme(), child: child!),
);
```

Every measure but the cell is a ratio, because CLReq and MLReq state them
against the character frame rather than in pixels: the gap is half a cell
(CLReq 7.1.1.5), Latin is set at 14/18 of the cell and bichig at 15/18 (MLReq
7.3.3–7.3.4), a word space takes half a cell, and a bichig run moves 0.19 of
its own em across the column so its stem falls where the Han is centred (MLReq
7.3.2–7.3.4, measured for the shipped face).

## The bichig face

This package ships Noto Sans Mongolian under the SIL Open Font License
(`assets/fonts/OFL-NotoSansMongolian.txt`), under a family name of its own, so
what loads is the shipped file and never an installed face that happens to
share the usual name. It is the face every bichig measurement here was taken
in. An app that wants another sets `bichigFamily` on the theme and takes its
own measurement of the stem shift.

## What is not here yet

- **A caret and a selection.** Editing wants vertext's source map, which the
  binding does not carry over FFI yet; a slot's `start`/`end` reach the source
  string but not the grapheme boundaries inside it.
- **Ruby, emphasis dots, and inline code.** The binding hands over slots and
  their kinds; the marks that carry a link or an emphasis on the page are the
  Quarto filter's and do not cross the FFI wire.
- **A no-break group of more than eight marks after a character.** The page
  bounds its group there too. Past that bound, and whenever a group is longer
  than a whole column or would take every slot in one with it, the group
  overruns the column's end rather than being broken or left to empty a
  column — unless there is a space in it, and then the column breaks after
  the space. A run of connectors or of dashes is the exception: what is
  past its eighth mark breaks where it falls.

- **A column holding a run longer than itself is longer than its
  neighbours.** vertext's page accepts the same overrun rather than cutting a
  word, and does not scroll for it; here the column's own box grows, and
  whatever holds the strip may clip it.

- **Vertical justification.** MLReq 7.2 justifies a bichig paragraph top and
  bottom by stretching its spaces; chaji sets every column ragged.

## Testing

```sh
cd packages/chaji
flutter test
```

The tests load the kit's faces and this package's bichig face from disk: a
test that leaves them out draws the harness's blank face, in which every
glyph is a box of one width, and would pass whatever the layout did.
`CHAJI_DUMP=<dir> flutter test` also writes what it drew there, to be looked
at.
