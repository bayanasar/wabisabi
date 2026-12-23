# wabisabi — architecture

A Flutter widget kit with **no third-party runtime dependencies**. The package's
`dependencies:` section contains only the Flutter SDK; `flutter_lints` is a dev
dependency. Nothing here is a wrapper around someone else's design system — the
materials are painted from scratch, the fonts are bundled, and the only thing
that can break the layering is us.

This file is for judgement calls: what the layers mean, why the kit is shaped
this way, what is deliberately left undone. **Mechanical rules are not written
down here.** They live in `tool/check_layering.dart`, `tool/check_public_api.dart`
and `tool/check_house_rules.dart` and run in CI, because a rule in prose drifts
and a rule in a CI job does not. If you want to know what is enforced, run them.

## Layers

```
tokens/*_raw.dart    pure Dart, no Flutter. The source tool/export_tokens.dart
                     reads to generate web/quarto/ SCSS. Sealed: nothing outside
                     tokens/ imports these.
tokens/*.dart        the same values wrapped in Flutter types (Color, EdgeInsets).
theme/               ThemeData / CupertinoThemeData, the font fallback chains,
                     and text primitives (WabTypographyScope, WabSealText).
materials/           procedural painters — 宣紙, 拓片, 木, 布, 玉, 硃砂, 毛邊,
                     欄界, 紙摺. No image assets anywhere; every surface is drawn.
components/          widgets. The top layer, not the bottom one.
wabisabi.dart        the barrel. The only thing consumers import.
```

Imports point **down or sideways, never up**. Sideways is normal and expected:
`materials/surface.dart` composes ten of its siblings, `components/card.dart`
uses `components/button.dart`, and both are correct — a card contains a button.
The invariants that matter are direction, acyclicity, and the sealed raw layer.
There is no rule against a file importing its neighbour.

### materials/ is the centre of gravity

The kit's identity is not its component list — every design system has buttons.
It is that a button is made of a *material*: paper that has a deckle edge and
pulp clouds, wood with a grain and a bevel, cinnabar that reads as a carved
seal. `WabMaterialKind` is part of a control's meaning, not its decoration, and
the hover/pressed/disabled states are physical (rises and catches light,
compresses into the sheet) rather than a colour ramp.

That is why `materials/` sits below `components/` and why the layer has the
strictest painters in the repo: const constructors, `math.Random(seed)` so an
irregular edge is stable across rebuilds, real `shouldRepaint`.

### packages/ — what the kit cannot carry

The no-dependency rule is the kit's, not the repository's. A theme that needs
something the kit may not have lives in `packages/<name>`, as a package of its
own with its own `pubspec.yaml`, depending on `wabisabi` by path. An app that
does not want it never resolves it, so it pays nothing for it — not a package,
not an asset, not a native library.

`packages/chaji` is the first: vertical text, which needs vertext's native
library to decide where every slot goes. It keeps the kit's house rules —
`tool/check_house_rules.dart` reads `packages/*/lib` and `packages/*/example/lib`
along with the kit's own — and its own README says what it does and does not
decide.

### Why the raw/wrapped token split

`tokens/*_raw.dart` are plain `int`/`double` constants with no Flutter import so
`tool/export_tokens.dart` can run under bare `dart` and generate the Quarto SCSS
that keeps the web side in visual sync. That is the entire reason the split
exists. `palette_raw` and `spacing_raw` are read by the web exporter today;
`material_raw` and `texture_raw` remain the pure-Dart sources for their Flutter
wrappers even though the exporter does not currently consume them.

## House rules

These rules hold across the kit and `tool/check_house_rules.dart` keeps the
mechanical parts honest in CI.

**No pure black, no pure white.** A shadow is ink, not the absence of light:
everything that would have been `Colors.black` is `WAB_TEXTURE_INK` (0xFF24231F),
the rubbing ink lifted off zero so it reads warm against paper. Everything that
would have been `Colors.white` is a paper tone — `WAB_TEXTURE_PAPER_HIGHLIGHT_LIGHT`
for a lit edge, `paperWhite` (0xFFFAF6EC, 宣紙淡黃白) for a sheet. Reach for a
colour already in the palette before adding one. `lib/` contains no
`Colors.black`, no `Colors.white`, and no Material accent colour.

**One lift, and in the dark it is light.** Everything lifted off the page casts
the same thing: `wabLift` — three soft stacked layers falling to the lower right,
no drawn edge. A shadow on a dark ground is invisible, so the dark theme casts
the identical shape in `WAB_TEXTURE_LAMP_GLOW`, warm light burnt towards yellow.
`strength` scales it and `reach` spreads it; `WabColors.lift` reads the theme,
and `WabLift` wraps any widget.

**Materials cast differently.** Wood is dense: paper's reach, darker
(`WabLift.wood`). Jade lets light through: further reach, fainter
(`WabLift.jade`). Buttons follow the same rule.

**Text scaling.** Nothing in `lib/` boxes text at a height it cannot give back:
the catalogue is clean from a scale factor of 1 through 2.5, and the sweep is in
`example/test/catalogue_smoke_test.dart`. A board cell is the exception and says
so — it is a printed specimen at exact geometry, and the viewer's text
preference magnifies the whole cell rather than growing type inside a fixed box.
A cell is never drawn smaller than designed: the board drops columns instead,
and on a phone the cell reflows to the sheet's width.
`example/test/reading_floor_test.dart` measures every run of text as it lands
on screen, transforms included.

**The numbers are golden.** `WabType` is a φ^⅓ ladder off a base of 14, so every
third rung is exactly φ apart. The catalogue's cell is a golden rectangle and
its index rail is one more golden section in from the cell width. When a size or
a proportion needs choosing, derive it from φ rather than picking a round
number. The checker rejects a font size written as a number, so a new size
means adding a rung and justifying it.

**Nothing is read below `WabType.gloss`** (11.93). A brush face at 8–10 px
thins out on a screen, and muted ink makes it worse, so the two rungs under
`gloss` are deprecated and the checker rejects them in `lib/` and the catalogue.

## Deliberate non-goals

- **No texture image assets in the kit.** Every material texture is painted. It
  costs CPU on large surfaces and buys resolution independence and themeability.
  The example may use ordinary content imagery to demonstrate image widgets.
- **No external runtime packages.** A design system that pulls in dependencies
  exports them to every consuming app.
- **Fonts bundled at full charset.** 繁/簡 coverage never falls back to a
  system face; see "Fonts in three tiers" for how that much font data stays
  off a web page's first frame.

## Fonts in three tiers

The faces are bundled at full charset: `WabKai-*.ttf` is LXGW WenKai TC
uncut, ~15 MB a weight, and `WabZhengKai-Regular.ttf` is 全字庫正楷體 cut to
its BMP hanzi, ~34 MB (a cut to Big5's was ~19 MB but left out forms
Traditional text writes). What 正楷 leaves out falls to 文楷, never to the
system. No component names a chain: each takes its own from
`WabFonts.of(context)`, which `WabTypographyScope` sets, so a Simplified
subtree is one face throughout.

Every face is in the font manifest, and off the web the engine maps each
from the bundle, holding only the pages a glyph touches. Flutter's web
engine, though, downloads every manifest face before its first frame, and
these are 64.5 MB. So each Chinese face is also cut into smaller tiers, by
`tool/cut_font_tiers.py` from the full face in the same run, so that a
character is the same glyph in every tier, and a web build defers the full
faces:

| tier | families | holds | where |
|---|---|---|---|
| 0 | `WabKaiLatin` (400, 500), `WabMono` | 文楷's Latin, 0.13 MB a weight; the monospace face | the manifest |
| 1 | `WabZhengKaiCommon`, `WabKaiCommon` (400, 500) | 7,254 hanzi in common use, with CJK punctuation and kana: 正楷 9.3 MB (5.1 with zstd), 文楷 5.2 MB a weight | assets, web only (`platforms: [web]`) |
| 2 | `WabZhengKai`, `WabKai` (400, 500) | the full faces | the manifest; on a deferred web build, assets |

- **The common hanzi** are Big5 level 1, GB2312 level 1, the Traditional
  forms OpenCC's `STCharacters.txt` gives for GB2312 level 1 (裏, 爲, 衆),
  and JIS X 0208 level 1 (説, 産, 絶). The codecs are Python's own; the
  OpenCC table is pinned by commit and sha256. JIS level 2 was left out by
  the owner's choice: 綫, 鷄 and 寃 wait for tier 2.
- **The chains** list each face full family first, then its cuts:
  `WabZhengKai`, `WabZhengKaiCommon`, `WabKai`, `WabKaiCommon`,
  `WabKaiLatin`. A family not registered yet is skipped. Once the full face
  is in, a line is drawn in it alone, shaped as one run.
- **`dart run wabisabi:defer_web_fonts`**, run after `flutter build web`,
  takes `WabZhengKai` and `WabKai` out of the build's `FontManifest.json`
  and leaves the font files where they are. The page's first frame then
  waits for tier 0 alone. Nothing in the build holds a hash of the
  manifest: Flutter 3.47's web build writes a service worker that only
  unregisters itself.
- **`WabFontLoader.load()`**, which each app calls from `main`, reads
  `FontManifest.json` and registers only the families it lacks:
  - on a deferred web build, the chain's own common cut first, then the
    other, then the full faces, 文楷 Medium last; `zhengKai: false` and
    `display: false` leave out the faces an app never draws in;
  - off the web, and on a web build the command did not run on, nothing:
    the engine had the full faces before the first frame, and both tiers
    complete with true at once. Forgetting the command makes a page slow,
    never wrong. Forgetting `load()` on a deferred build leaves Chinese in
    fallback fonts, so the command ends by saying so.
  - Development never takes the deferred path: `flutter run` does not run
    the command. CI checks that the deferred catalogue's manifest holds
    neither full face. The loader's tests cover what it registers. That
    the page then draws Chinese has no browser test; it is checked by
    hand.
  - Off the web it must not register them. `loadFontFromList` copies a face
    into the engine, which then holds all 64 MB as anonymous memory, where
    the manifest's mapping held only the pages drawn from: the catalogue
    on Linux had 50 MB more resident with the faces registered at run time
    (553 MB against 498 MB). With them in the manifest it is 0.3.1's.
  - A face that fails is reported through `FlutterError.reportError`, and
    the rest still load; `load` never throws.
  - `FontLoader` sends the engine's font-change message, so text already
    on screen is laid out again in each face as it arrives.
  - Nothing starts it implicitly. If anything did, a widget test would start
    reading 64 MB of assets, and a face arriving partway through a later
    test would change its pixels. In a debug build on the web,
    `WabTypographyScope` says once that it was built before `load`.
- **The web's wait.** Until tier 1 is in, and for characters outside it
  until tier 2 is, Flutter falls back on its own: placeholder glyphs at
  first, then Noto from `fontFallbackBaseUrl` (gstatic unless the page sets
  its own). On the catalogue at 20 Mbit/s, the first second after the page
  appears shows placeholders, and 正楷's common cut is in by the fourth.
  An app can hold its content until
  `WabFontLoader.loaded(WabFontTier.common)`, but a character outside
  tier 1 still asks for Noto while tier 2 loads; only a
  `fontFallbackBaseUrl` of the app's own keeps every request off gstatic.

`tool/build_fonts.sh` regenerates all of them; 全字庫正楷體 comes from an
unversioned URL, so the script pins its archive by sha256. This is ~84 MB in
git, ~64 MB in every app bundle and ~84 MB in a web build's assets: a real
cost, accepted knowingly, of which only the 0.5 MB of tier 0 holds up a web
page's first frame.

## Release

Dev work on `dev`, merge to `main`, tag, consuming apps bump their `ref:` pin.
The tag is the contract with consumers: **an untagged `main` is invisible to
them.** Tags currently stop at `0.0.4`, which predates the entire golden1
material rebuild.

## Known debts

Recorded so they are not rediscovered as news. The mechanical architecture,
public-surface and house-style rules are enforced in CI; the debts below are
deliberately not.

- **`WabTheme`'s palette statics are a compatibility shim.** The palette lives
  on `ThemeData` as `WabColors` and is read with `WabTheme.of(context)`; the
  seventeen `static late Color`s are still assigned so consumers pinned to an
  older tag keep working. Nothing in `lib/` reads them any more except places
  that cannot obtain a build context directly. Removing the statics is a
  breaking change waiting on a major version.
- **`WabPaymentRow` is app domain in a general kit.** A payment row is not a
  design-system primitive; it belongs to whichever app needed it. It remains as
  a deprecated migration alias until the next major version.
- **`WAB_*` SCREAMING_SNAKE token names** are house style and violate
  `constant_identifier_names`, which is the one lint the kit opts out of.
  Renaming every token breaks every consumer, so it waits for a major version.
- **Migration aliases remain on the public surface.** The formerly unprefixed
  names (`DeckleBorder`, `DotGrid`, `InkDot`, `InkDotStyle`, `TexturePainter`,
  `isIos`) are deprecated aliases for their `Wab*` replacements. The public API
  baseline is empty; deprecated aliases are intentionally exempt until the next
  major version removes them. Other deprecated compatibility names follow the
  same policy and are not advertised as new catalogue primitives.
