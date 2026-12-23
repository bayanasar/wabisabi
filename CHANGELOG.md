# Changelog

## Unreleased

### Breaking

- Flutter 3.41 or later, for per-platform assets.

### Added

- `packages/chaji` — 茶几, an optional vertical-text theme, as a package of
  its own. Han upright in columns, bichig joined and turned as one run,
  punctuation in the form the face gives it, with vertext deciding every
  slot. The kit itself is unchanged and still carries no runtime dependency:
  an app that wants columns adds the package and the native library that
  comes with it, and an app that does not pays nothing.
- **A web page can draw before its 64.5 MB of fonts arrive.** Run
  `dart run wabisabi:defer_web_fonts build/web` after `flutter build web`,
  and call `WabFontLoader.load()` once from `main`. The page then waits only
  for 0.5 MB, 文楷's Latin (`WabKaiLatin`) and `WabMono`, and the loader
  registers the Chinese faces in tiers, each as it arrives. Text already on
  screen is laid out again in each.
  - First come the common cuts (`WabZhengKaiCommon`, `WabKaiCommon`): 7,254
    hanzi in common use in Taiwan, the mainland and Japan, with CJK
    punctuation and kana. 正楷's is 5.1 MB with zstd or gzip, 文楷's 3.0 MB
    a weight.
  - Then the full faces, 文楷 Medium last.
  - `load(zhengKai: false)` leaves 正楷 out, for an app that draws all its
    text in 文楷, and `load(display: false)` leaves out 文楷 Medium.
  - The loader registers nothing the manifest holds. Off the web, and on a
    web build the command did not run on, it does nothing.
- **On a deferred web build, Flutter may fetch Noto from a third-party
  host.** Until the common cuts arrive, and for rarer characters until the
  full faces do, Flutter falls back on its own: placeholder glyphs at first,
  then Noto from `fontFallbackBaseUrl`, which is fonts.gstatic.com unless
  the page sets its own. An app that does not want those requests sets its
  own URL. Waiting for `WabFontLoader.loaded(WabFontTier.common)` before
  showing its content avoids the placeholders for the characters that tier
  holds, not the requests: a rarer character can still show a placeholder
  and ask for Noto until the full faces arrive.
- `WabTextFormField` passes through what a sign-in form needs: `controller`,
  `focusNode`, `autofocus`, `enabled`, `readOnly`, `autofillHints` (inside an
  `AutofillGroup`, for password managers), `keyboardType`,
  `textInputAction`, `onFieldSubmitted`, `autocorrect` and
  `enableSuggestions`. It also takes `labelText`, which names the field to a
  screen reader, `errorText`, drawn under it in the theme's seal red, and a
  `suffix` in the middle of the field's end. The Material form turns the
  field's rule red with an error; the Cupertino form does not.
- `WabSignInButton`: the "sign in with …" button a service puts on its
  sign-in page to send the person to an identity provider. A paper button
  with a square mark slot before the label and an equal blank after it, so
  the label is centred with or without a mark; with none, the slot is left
  empty. Three sizes on the type ladder (`WabSignInSize.compact`, `regular`,
  `large`: body, label and title), the slot φ times the type. Disabled when
  `onPressed` is null; while `loading` it stays pressed, ignores presses,
  keeps its width with a spinner in the slot, and announces `loadingLabel`.
  Light or dark follows the theme.
- `WabTextLink`: an action set inline in running text. Ink with the page's
  rule as underline, turned to ink under a pointer or with the focus shown,
  and ruled round on focus as `WabButton` is. Keyboard and screen reader as
  `WabButton`; disabled, muted and not underlined.
- `WabListRow`: one row of a list a person moves through and opens things
  from: a title over an optional subtitle, a leading mark, a trailing note.
  Selected, not yet seen, hovered and focused each look their own; Tab
  reaches it, Enter or Space presses it.
- `WabPanes`, `WabPane` and `WabWidth`: panels side by side under a fine
  rule, and the three widths a layout changes at (600 and 1200). A screen
  reader reads each panel to its end before the next.
- `WabTokenField`: a field whose entries become tokens (addresses, tags,
  names), with suggestions under it, a mark and a reason on a token that
  needs the person's eye, and input methods left to finish composing. The
  arrows lead from the empty field onto each token's remove button, so Tab
  passes the whole list in one step. `splitOn` says what ends an entry, with
  `separatorsButSpaces` for names, and `keyboardType` which keyboard a phone
  shows.
- `WabMultilineField` takes a `controller`, a `focusNode`, `autofocus`, a
  `labelText` and an `errorText`, and grows with its text when `maxLines` is
  null.

### Changed

- Every chain lists each face full family first, then its cuts. A line is
  drawn in the full face alone once it is in.
- The bundle holds the Latin cut too, 0.26 MB. The common cuts are web-only
  assets, so Android and Linux bundles grow by that alone.

### Fixed

- `WabButton` takes keyboard focus: Tab reaches it, Enter or Space presses
  it, and while the focus is shown it rises as under a pointer and is ruled
  round with a double frame's outer rule. A screen reader hears a button,
  named by its label, enabled or not. Before, it was a bare gesture: no
  focus, no key, and no button to assistive technology. It takes a
  `focusNode` and `autofocus`.
- So do `WabTextButton`, `WabFloatingActionButton` (named by its button's
  `tooltip`), `WabSwitch`, and the mark that closes a `WabNotice`, named by
  `dismissLabel`, the app's Material localizations or, in an app with
  neither, `Close`. `WabSlider` is moved
  by the arrows and says how far along it is; it takes a `label`.
- `WabCheckbox`, `WabRadio` and `WabSwitch` are named by their `label`, and a
  press on the label does what a press on the control does. A label longer
  than the room for it goes on below, where it overflowed.
- `WabSearchField` keeps its name once something is written: its hint, or a
  `labelText` where that says more. On the Material form alone. `WabDropdown`
  takes a `labelText`, drawn and read out.
- The Cupertino form of `WabTextFormField` has its name, hint and text in the
  kit's faces, as the Material form does.
- Red words can be read at night. `WabColors.sealInkColor` is the seal's red
  as words are written in it: by day the same, at night taken towards the ink,
  4.7 to 1 or better on every ground, where the seal's own was 3.1 to 3.8.
  Errors, warnings, 朱文 buttons and the theme's `colorScheme.error` use it.
  Seals, badges and rules stay the seal's red.

## 0.3.1

### Fixed

- `WabZhengKai` keeps every hanzi 全字庫正楷體 has in the BMP, not only
  Big5's. The Big5 cut left out forms Traditional text writes — 裏, 峯, 啓,
  羣, and the old forms of almanac texts such as 寃, 徳, 歳, 衆, 説, 絶 — and
  each was drawn in 文楷 inside a 正楷 line, heavier and rounder than its
  neighbours. The font grows from 19.4 MB to 34.0 MB, about 15 MB more in
  every app.
- The cut has the Simplified forms too, so on the default chains a
  Simplified line is now drawn in 正楷, not in 正楷 and 文楷 mixed. Below
  `WabTypographyScope(simplified: true)` it is 文楷, as before.

## 0.3.0

### Changed

- The default Kai face is now 全字庫正楷體 (TW-Kai, from Taiwan's Ministry of
  Digital Affairs), bundled as `WabZhengKai` and cut to Big5's 13,063 hanzi
  with CJK punctuation, full-width forms and bopomofo. `kWabKaiFamily` names
  it, and `kWabKaiFallback` and `kWabMonoFallback` put it first, with LXGW
  WenKai TC (`WabKai`) right after, so Traditional Chinese is drawn in 正楷
  and everything it lacks — Latin, digits, Simplified forms, rarer
  characters — in 文楷 as before.
  - It has one weight. A bold Traditional line is emboldened by the engine,
    not drawn from a Medium master as 文楷's is.
  - It adds about 19 MB of font data to every app.
- `kWabDisplayFamily` and `kWabDisplayFallback` keep 文楷 first, for its
  Medium master.
- The kit's components take their chains from `WabFonts.of(context)` instead
  of naming the constants, so below `WabTypographyScope(simplified: true)`
  their Chinese is drawn in 文楷 throughout, not mixed with 正楷.
- `tool/build_fonts.sh` pins 全字庫正楷體's archive, served at an unversioned
  URL, by its sha256, and stops on any other; `OFL-TWKai.txt` records the
  font's version and the archive's hash.

### Added

- `kWabHansKaiFamily`, `kWabHansKaiFallback` and `kWabHansMonoFallback`: the
  chains as they were, 文楷 first, for Simplified Chinese. A Simplified line on
  the default chain would mix the two faces character by character, since
  正楷 has the forms the two scripts share and not the rest.
- `WabTypographyScope(simplified: true)` applies the Simplified chain to a
  subtree's theme and default text style.
- `WabFonts`: the chains in force at a context. `WabFonts.of(context)` is
  `WabFonts.simplified` below a Simplified scope and `WabFonts.standard`
  elsewhere, with the Kai family and the Kai, mono and display fallbacks. A
  consumer's own styles can take their faces from it the same way.
- `kWabHansDisplayFallback`: the display chain, ending in the Simplified Kai
  chain rather than the default one.

## 0.2.4

### Fixed

- `kWabMonoFallback` now lists the bundled WabKai right after WabMono.
  JetBrains Mono has no CJK, and the chain went on to system faces only, so a
  Chinese word in a monospace label was drawn in whatever face the system had.
  - On Android that was its sans-serif CJK face, not Kai.
  - On a Linux desktop with no CJK font it was a row of empty boxes.
  - On the web it was a Noto Sans CJK face, which Flutter fetches over the
    network.

  Latin text in the chain is unchanged.

## 0.2.3

### Changed

- `WabDotGrid` draws its fills in one call per colour and radius instead of
  one per dot; borders are still drawn one by one. Impeller replays every draw
  on every frame, picture reused or not: on a phone, a 3,390-dot grid cost
  about 26 ms of raster per frame and now costs about 6.5 ms. Only pixels
  within about a device pixel of a dot's edge change: a round-capped point
  anti-aliases that edge a little differently from a circle at some sub-pixel
  positions, and where two dots' edges share a pixel, once the gap is under
  about a device pixel, that pixel composites in another order. The change is
  up to 70/255 in a channel under the test rasterizer; on Impeller on a phone,
  in one app's grid at its default density, it was at most 12/255.
- 0.2.2 said each grid dot draws exactly what a `WabInkDot` of its style draws.
  That holds at the positions its tests use. At other sub-pixel positions the
  two differ in pixels within a device pixel of the dot's edge: a scratch
  sweep of 2,160 single dots, not a test, found 120 such pixels, by up to
  95/255 in a channel.
- `WabDotGrid` no longer mirrors under right-to-left text, a change made in
  0.2.2 and not recorded there. Column 0 is at the left in every direction, and
  the gaps are even. The widget layout it replaced put column 0 at the right
  and, because its padding was not directional, left a gap at the grid's right
  edge and none between the two leftmost dots.

## 0.2.2

### Changed

- `WabDotGrid` paints its dots in one `CustomPainter` instead of building a
  widget per dot. A 65×53 grid builds fewer than 10 render objects and
  elements, where it built 13,911 and 20,802; rebuilding with equal styles
  does not repaint. The constructor is unchanged and each dot draws exactly
  what a `WabInkDot` of its style draws, but the grid no longer contains
  `WabInkDot` widgets for a test to find.

## 0.2.1

### Fixed

- The example's Android project builds an APK with Flutter 3.47.2 again. Its
  Gradle 8.10.2 was below the 8.14 minimum Flutter enforces; the project is
  regenerated from the 3.47.2 template.

## 0.2.0

### Changed

- `WabType.gloss` (11.93) is now the smallest size text is set in. `WabCollectionCard`'s
  description, `WabNotice`, `WabVerticalTag` and `WabEditorialBanner`'s kit
  label, subtitle and motto move up to it; `WabNotice`'s title moves to `body`.
  Components that used them grow slightly.
- `tool/check_house_rules.dart` rejects the two rungs below `gloss`.
- Every lift in the kit is one soft stacked shadow falling to the lower right —
  the one `WabContainer` already cast — deeper than before. `WabPaperLift`,
  `WabCollectionCard`, `WabPanel`, `WabWoodSlab` and buttons now use it instead
  of painted contact lines.
- The dark theme casts that same shape in warm lamplight rather than an ink
  shadow nobody can see on a dark ground.
- Wood casts darker than paper; jade casts further and fainter.

### Added

- `wabLift`, `WabColors.lift` and `WabLift`: the kit's lift, on any decoration
  or around any widget, with `strength` and `reach` to tune it, and
  `WabLift.wood`, `WabLift.jade` and `WabLift.forSurface` presets.
- `WAB_TEXTURE_LAMP_GLOW`.

### Deprecated

- `WabType.annotation` and `WabType.caption` — below the reading floor. Use
  `WabType.gloss`.
- `WabPaperLift.seed` — the lift no longer varies by seed.

### Fixed

- `WabSealMark` set its text at the top-left of the face instead of in the
  middle. Text wider than tall, such as two characters or a Latin word, left
  the lower part of the seal empty.
- `WabEditorialBanner` overflowed horizontally when the viewer's text size was
  raised: the widths at which it drops its motto, kit label and subtitle did not
  account for text scale.

## 0.1.0

Breaking. Consumers pinning a tag are unaffected until they move the pin.

### Breaking

- `wabInputDecoration` takes a `BuildContext` as its first argument.
- `WabContainer`, `WabLiteContainer` and `WabContentContainer` no longer extend
  `Container`; `WabImage` and `WabIcon` no longer extend `ClipRRect`;
  `WabPaymentRow` no longer extends `GestureDetector`; `WabWarningText` no
  longer extends `Text`. All of them compose instead, and all take a `key`.
- `WabPaymentRow.image` widens from `ClipRRect` to `Widget`.
- `WabIconButton`, `WabTextButton`, `WabElevatedButton`, `WabToggleButton` and
  `WabFloatingActionButton` are plain `StatelessWidget`s; their
  `createMaterialWidget` / `createCupertinoWidget` methods are gone. Both
  branches always returned the same thing.
- `WabWidget` loses its two type parameters and gains a const constructor and a
  key. Subclasses may still narrow their return type.
- 57 constants from the pre-golden1 material palette are deleted from
  `tokens/material.dart`. `WAB_WOOD_TEXT_LIGHT` survives as a deprecated alias
  for `WAB_TEXTURE_WOOD_TEXT_LIGHT`.
- `WAB_SEAL_SHADOW_OPACITY` is gone with the shadow it described.
- `WabSealText` moves from `components/` to `theme/`. The barrel is unchanged.
- Six unprefixed names are renamed, because the barrel lands in the consumer's
  namespace: `DeckleBorder`, `DotGrid`, `InkDot`, `InkDotStyle`,
  `TexturePainter` and `isIos` become `WabDeckleBorder`, `WabDotGrid`,
  `WabInkDot`, `WabInkDotStyle`, `WabTexturePainter` and `wabIsIos`. Each old
  name stays as a `@Deprecated` alias, so nothing breaks today and the analyzer
  points at the replacement.

### Deprecated

- `WabPaymentRow` — app domain, not a design-system primitive. Compose a row of
  `WabIcon` and `Text`.
- `WabNavItem` — the kit navigates with `WabTextButton` and its ruled-text
  language; the outlined box predates it and matches nothing else.
- `WAB_WOOD_TEXT_LIGHT` — use `WAB_TEXTURE_WOOD_TEXT_LIGHT`.
- The six renamed aliases above.

All of these go at the next major version.

### Added

- `WabColors`, a `ThemeExtension` carrying the palette, read via
  `WabTheme.of(context)`. An app can now hold a light and a dark theme at once
  and use `themeMode: system`; widgets rebuild when the theme changes.
- `WabType`, the type ladder — every font size the kit draws, in one file.
- `tool/check_layering.dart` and `tool/check_public_api.dart`, run in CI.
- `ARCHITECTURE.md`.
- A BSD 3-Clause licence, which the package did not have.

### Fixed

- `WabNumberFormField` built a `TextEditingController` in `build`: a new one
  every rebuild, never disposed, resetting text and caret. A null `value` also
  rendered the string "null".
- `WabScaffold` silently dropped `floatingActionButton` on iOS and macOS.
- `TexturePainter.shouldRepaint` returned a flat `false`, so the scaffold
  ground kept the old palette across a theme change. `WabInkWash` and the
  fish-tail track painter read the theme where `shouldRepaint` could not see it.
- `WabSlider` mapped taps through a 10 px inset while painting a 9 px one.
- `WabEditorialBanner` overflowed below ~800 px wide, the subtitle wrapping into
  a column of single characters. It now sheds motto, kit label and subtitle as
  it narrows.
- `WabCollectionCard` and `WabPaymentRow` overflowed in tight cells.
- Hardcoded colours in `WabButton` and `WabWarningText` come from tokens and
  the theme.
- 87 `withOpacity` calls become `withValues`, `dialogBackgroundColor` becomes
  `DialogThemeData`, `WabRadio` moves onto `RadioGroup`.
- `web/quarto/*.scss` regenerated; `--wab-rust` had been stale since the golden1
  rebuild.

### Changed

- `WabFloatingActionButton` is a pressed seal: a deckle-edged cinnabar face with
  no drop shadow and a larger mark.

## 0.0.4

Dashboard widget set, xuan paper v2, two-tier rule frames, seal buttons.
