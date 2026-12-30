# PROGRESS — wabisabi

<!-- progress -->
updated: 2026-12-30
owner: bayanasar
stage: 0.4.0 — a web page draws before its Chinese fonts are in, every control is reached by keys and has a name, and there are parts for signing in, for lists and for fields of tokens; Chinese is drawn in 全字庫正楷體, every hanzi it has in the BMP, with 文楷 behind it; below a Simplified scope the components keep to 文楷; packages/chaji sets text in vertical columns, read-only, as an optional package of its own (vertext #67)
<!-- /progress -->

## What this is

A Flutter design-system package: a paper-and-ink palette, a golden-section type
ladder, painted material textures and the components built on them. `example/`
is the catalogue, and it is also the kit's only visual test. The contract that
matters is enforced by scripts in `tool/`, not by prose.

## Sealed

- Forge CI runs the whole gate, release APK included, on the `linux-docker`
  runner — `16392f6`, tagged `0.2.4`: run 72 (pull request), run 73 (`main`
  push) and run 74 (tag push) success; `f98244a` (#51): run 79 (pull request)
  and run 80 (`main` push) success; `d529f1f` (#52): run 82 (pull request)
  and run 83 (`main` push) success; `aba7c3c` (#53), tagged `0.3.0`: run 85
  (pull request), run 86 (tag push) and run 87 (`main` push) success; `c2252cf`
  (#54): run 90 (branch push), run 91 (pull request) and run 92 (`main` push)
  success; `8e7b74a` (#70), tagged `0.4.0`: run 180 (pull request) and run 181
  (`main` push) success.
- Chinese in the monospace chain is drawn in the bundled Kai —
  `test/font_fallback_test.dart` loads 正楷 and 文楷 and draws on a fixed
  baseline at 32 px: 事 through `kWabMonoFallback` matches 事 in 正楷 pixel for
  pixel, and through `kWabHansMonoFallback` 事 in 文楷; `g` matches WabMono
  and differs from 文楷, so the faces did load. With 正楷 taken out of the
  mono chain it fails (pixel 8120: 77, not 0), rerun on 2026-12-04.
- The same, in a consuming app, on all three targets against 0.2.4's commit —
  where 0.2.3 drew its mono Chinese as empty boxes on a Linux desktop with no
  CJK font (`fc-list :lang=zh` empty), in the system sans on a Pixel 9 Pro XL
  and in a network-fetched Noto on web, its Linux release build, its phone
  build and its web build at 390, 860, 1000 and 1400 px all draw it in Kai,
  with no overflow.
- Batching the fills cut a phone's raster to the floor — a consuming app's
  release build on a Pixel 9 Pro XL (Impeller, Vulkan), its 3,390-dot grid
  against `main` and against the batched painter, alternating over 6 runs of
  10 taps at three densities: tap-frame raster p50 25.9 / 26.5 / 19.9 ms
  before, 6.6 / 6.4 / 6.5 ms after; with the grid hidden, 5.7 to 5.9 ms. On a
  frame that re-records every dot — fey `4a86c23`, before its pin mark, at
  100% density only — UI-thread build fell from 16.4 to 12.6 ms and raster
  from 25.5 to 5.9 ms.
- Draw calls do not grow with the number of dots — `test/dot_grid_test.dart`:
  a 65×53 grid and a 2×2 grid of the same three colours both make 3 calls.
  The per-dot painter fails it.
- Batching changes only pixels on a dot's edge — the same file draws the grid
  batched and dot by dot at gaps 0 to 3, pixel ratios 1, 2.25 and 3, three
  sub-pixel offsets: every change within 1.5 device px of an edge and at most
  80 (measured 1.1 px and 70). Points 0.1 px wider, a missing border, or a
  fill not held back under an opaque border each fail it. On the phone, the
  app's grid at its default density differed from `main` only on edge pixels,
  by at most 12/255.
- The batched grid on web changes only a few pixels inside it — a consuming
  app's release web build against 0.2.3 and against 0.2.2, screenshots at 390,
  860, 1000 and 1400 px at pixel ratio 1: 6, 13, 45 and 11 pixels differ, by
  at most 16/255, all inside the grid.
- `WabDotGrid` draws what `WabInkDot` draws, at the tested positions — the
  same file renders a one-dot grid and a `WabInkDot` of the same style at 3x
  for seven styles: 0 differing pixels. Before the 0.2.2 fix, three failed by
  105, 105 and 160 pixels. At other sub-pixel positions the per-dot painter
  already differed: a scratch sweep of 2,160 single dots found 120 differing,
  on edge pixels only, by up to 95/255.
- The painter places dots where the widget layout did — the same test file
  rebuilds the replaced Row-in-Column of `WabInkDot`s and compares it with a
  3×4 grid at dot 7.3, gap 0.9: 0 differing pixels. With every centre moved
  0.05 px, 1,402 pixels differ.
- The grid does not mirror under right-to-left text — the same test file renders
  that 3×4 grid under `rtl` and under `ltr` at 3x: 0 differing pixels. With the
  painter flipped under RTL, the test fails.
- Contract checks on the 0.4.0 branch — `flutter analyze` no issues;
  `check_layering` 61 files, no cycles; `check_public_api` 229 names, 0
  violations; `check_house_rules` 73 files clean; `export_tokens` leaves
  `web/quarto/` unchanged.
- Tests on the 0.4.0 branch — `flutter test` 178 green (14 for the dot grid);
  `cd example && flutter test` 45 green (38 catalogue sweeps over 13 widths and
  5 text scales, 7 reading-floor widths).
- The light theme was pixel-identical before and after the first lamplight pass
  (1600 px screenshot diff, no changed pixels); later passes changed it on
  purpose.
- The release web build of the catalogue was reviewed by eye in a desktop
  browser while the lift was tuned.
- Small text was real, not taste — on `ee522b6d`, measuring every text run as
  drawn (transforms included) at a 1024 px viewport: 116 runs under 7 px, from
  8.65 px type in cells shrunk to 0.59x.
- The reading-floor test catches it — `example/test/reading_floor_test.dart`
  fails at 6 of 7 widths with the board fix reverted (7.1 px text at 1024 px),
  passes with it.
- #9 (bare `CupertinoApp` gets iOS blue and pure white) reproduces on
  `ee522b6d`: `WabTheme.of` returns `0xFF007AFF` / `0xFFFFFFFF`.
- #21 (masthead overflows at 390 px with 2.5x text) predates the fix: same 25 px
  overflow on `ee522b6d`.
- In a Simplified scope the components draw Chinese in one face —
  `test/scope_components_test.dart` pumps every component that sets a face of
  its own under `WabTypographyScope(simplified: true)`, and no text it draws
  names `WabZhengKai`; under the default scope some does. With
  `WabVerticalTag` back on `kWabKaiFallback` it fails.
- The pinned archive gives the committed 全字庫正楷體 — the cut rebuilt on
  2026-12-03 from `Fonts_Kai.zip` (sha256 `c602f151…`, published 2026-11-04,
  TW-Kai Version 11510.1) has the same characters, glyph outlines and names
  as `WabZhengKai-Regular.ttf`, and every other table but `head`, GSUB and
  GPOS is the same. The notice it writes is the committed one, plus the
  version and hash.

- 茶几 sets Han, bichig and Latin in vertical columns — `packages/chaji`, a
  package of its own so that an app which sets text horizontally depends on
  the kit alone and ships no native library. vertext cuts every slot over FFI
  and chaji measures and draws them: Han and the neutral characters upright
  in their cell, a pause or quotation mark in the face's own vertical form, a
  bracket, dash or ellipsis turned a quarter, a pair of marks in one cell, a
  Latin word reading horizontally inside the column, and a bichig run turned
  whole with its stem brought onto the column's centre. The column's
  proportions are CLReq's and MLReq's, as ratios of the cell: the gap half a
  cell, Latin at 14/18 and bichig at 15/18, a word space half a cell, the
  stem shift 0.19 em. `flutter test` in the package: 31 tests on the kit's
  own faces and the bundled Noto Sans Mongolian, loaded from disk because the
  harness draws a blank face otherwise. The joining test renders the same run
  twice, once with `init`/`medi`/`fina` off, and requires the two to differ —
  with the features off the letters stand apart, which is the failure the
  test exists to catch. Also checked: every kind's placement, that the text
  of every box in order is the source (no U+FE10–U+FE4F substituted), that a
  bichig run is never cut across a column, that a column neither opens on a
  pause mark nor closes on an opening bracket (CLReq 6.1.1), that every mark
  the page's own `may_not_start_a_line` and `joins` tables name is held off a
  column's head — the lone `？`, the half-width marks, the double primes, the
  connectors, up to eight marks after one character — along with what the
  page leaves to the browser and chaji has no browser for: a dash or an
  ellipsis, two slots each, which goes over whole, and a connector right
  after a dash; that no connector
  joins across a space; that a column of prose never breaks before a
  space, which hangs past the column's end instead, nor between a mark and its
  character where a space stands between them, nor beside a no-break space,
  while in code a space stays a cell of indentation; that a turned mark
  narrower than its cell is centred in it, that vertext is asked once for a
  passage and again only when its text, its mode or its progression changes,
  that the slots are measured once and released when the text or the theme
  changes, that the progression places the columns both ways, and that text
  vertext calls horizontal is drawn horizontally.
  `tool/check_house_rules.dart` now reads packages/ too: 67 files, and a
  planted `Colors.black` and literal font size in the package are caught.

  Looked at, not only measured: the example built for Linux desktop and run
  on this machine draws 千字文 in columns with the bichig line beside it, and
  the same example built for Android x86-64 and run on an emulator (API 36)
  draws the same page on a phone's shape, with the native library reporting
  0.6.0-dev in the title bar. Both runs wrote their own first frame —
  neither machine has a screenshot tool. The Android run was built with a
  local override of the vertext pin, from before the pin had a build hook for
  Android. The pin has one now: the example builds for Android arm64 and
  x86-64 with no override, vertext's library in the APK for each, and that
  build has not been run.

  Compared with the page: 784 texts, 700 of them random mixes of Han and
  marks, broken by chaji and by vertext's page in headless Chrome at the
  pinned commit. 690 break alike. Each of the other 94 holds a run of more
  than eight marks (49), a connector after a dash (29), an ellipsis (12), a
  mark across a space (3) or a dash in code (1).

## Not sealed

- chaji on anything but this machine, and on Android only in an emulator, with
  a binding older than the pin. CI analyzes the package, runs its tests and builds its
  example for Linux; the Android build of the example is not in CI at all —
  the NDK is ~2.2GB on top of the SDK, and what the native library needs is
  in vertext's own gate (vertext #171). Nobody has looked at it on a real
  phone, on the web, or in the dark theme.
- chaji's pin on vertext is a commit on the public mirror, not a release: the
  one that brought the Dart binding's mobile targets. It moves to a tag when
  vertext cuts one. chaji keeps a copy of the page's rules on line edges, so
  moving the pin means reading `may_not_start_a_line`, `may_not_end_a_line`,
  `connects` and `HELD_MARKS` again.
- Where chaji and vertext's page still break differently, beside the space
  (Decisions, 2026-12-22). A connector right after a dash, `甲——～乙`, holds to
  the dash; the page leaves it to the browser, which lets some of them begin a
  line. An ellipsis may open a column; the browser holds it to the character
  before it. Past eight marks chaji lets a group of closing marks overrun and
  breaks a run of connectors, where the browser does either by its own table.
- A Mongolian comma, full stop or colon in a slot of its own, `ᠮᠣᠩᠭᠣᠯ ᠃` or
  `天᠃`, may still open a column, which MLReq 6.1.1 forbids. vertext's page
  lets it open a line too: the tables both read name no Mongolian mark. One
  written against its word is part of the run and never parts from it.
- No caret and no selection in a column — reading only. Editing wants
  vertext's source map, which does not cross the FFI wire yet.
- 正楷 in a consuming app on a device — fey builds against 0.3.0 (fey #94,
  merged at 8e8ed5c) and has been looked at on one Android e-ink device, a
  Note Air 5C, in Traditional and Simplified (fey #94, comment 17924); that
  is where 裏 in 文楷 was found. 裏 and 寃 under this cut, and a phone, a
  Linux desktop and the web, have not been looked at.
- Why the rebuilt cut's GSUB and GPOS differ in their bytes from the
  committed ones — not looked into; the fontTools used on 2026-12-03 may not
  be the one #51's build used.

- Batched fills on Impeller where dots touch — the phone was measured only at
  the app's default density, where gaps are over a device pixel. Below that,
  touching points in one draw may composite differently from the test
  rasterizer; if so, dense grids could show darker seams.
- The reading floor on a phone or tablet — the desktop browser review covers
  web only. If hinting differs on device, 11.93 px kai may still read small.
- Any screenshot of a shadow from `flutter test` — it sets
  `debugDisableShadows`, drawing every `BoxShadow` unblurred with hard stepped
  edges. Set it to false in the test and back before it ends, or judge in a
  browser.
- The example APK on a device — built in CI, never installed or launched.
- No golden images (#13) — only `WabDotGrid` is compared pixel for pixel, with
  `WabInkDot` and with dot-by-dot drawing; a visual regression in any other
  painter passes every check above.

## Decisions

- 2026-12-14 Vertical text is a separate package, `packages/chaji`, not a
  component of the kit — the kit's whole contract is that it carries no
  third-party runtime dependency, and vertical text carries two, one of them
  a native library. An app that wants columns opts into both.
- 2026-12-14 A mark that turns is turned by chaji, not left to the face's
  `vert` feature — measured, the kit's default face 正楷 registers `vert`
  where the shaper does not reach it, and every bracket stood upright in its
  column. 文楷 behind it does carry the forms. The pause and quotation marks
  still take the face's form, which is where their regional placement comes
  from: a Taiwan face centres a 、 in its frame, a Mainland face corners it.
- 2026-12-22 In prose a mark holds to its character across a space, where
  vertext's page lets a line break after the space and leaves `。` at the next
  line's head or `（` at this one's foot — CLReq 6.1.1 makes no exception for a
  space, and UAX #14 holds both "even after spaces" (LB13, LB14). Only a group
  too long to go over breaks at the space, as the page does.
- 2026-09-12 Contract lives in `tool/` scripts run in CI — because the previous
  prose rules drifted from the code unnoticed.
- 2026-09-13 `WabType.gloss` (11.93) is the reading floor; `annotation` and
  `caption` deprecated, not removed — a brush face in muted ink is illegible
  below ~12 px on screen, and removal would break consumers before a major.
- 2026-09-13 Catalogue cells are never drawn smaller than designed; the board
  drops columns, phones reflow cells down to 292 px — shrinking a cell shrinks
  its type below the floor; below 292 px the sections overflow.
- 2026-09-13 Icons and seal faces are exempt from the floor test — they are
  fitted to their box as marks, not set as text.
- 2026-09-13 One lift for the whole kit, `wabLift` — soft stacked shadows, no
  drawn edge — because painted contact lines and lamp hairlines read as hard
  black and white lines on review; the stacked shadow `WabContainer` already
  cast was the one that looked natural.
- 2026-09-13 The dark theme casts the lift's exact shape in
  `WAB_TEXTURE_LAMP_GLOW` — an ink shadow on a dark ground is invisible, and
  light on only some of the edges a shadow covers looked wrong.
- 2026-09-13 Wood: paper's reach, 1.5x strength; jade: 1.6x reach, 0.8x
  strength — dense wood shades darker; jade lets light through. At 0.6x jade's
  wider lift nearly vanished.
- 2026-10-16 Forge CI is `.forgejo/workflows` on `linux-docker`, installing its
  own Flutter, JDK and Android SDK; `.github/workflows` stays for the public
  mirror — no forge runner serves `ubuntu-latest`, and the GitHub workflow
  relies on hosted-runner actions and `sudo`.
- 2026-10-25 `main` requires the forge check and takes fast-forward merges
  only — #30 was merged and 0.2.0 tagged while every check was still waiting.
- 2026-10-25 A painter that replaces widgets is tested against those widgets,
  pixel for pixel — the dot-grid painter passed review, the render-count test
  and every check, and still drew a halo that only a screenshot diff in a
  consuming app found.
- 2026-11-01 `WabDotGrid` does not mirror under RTL — a grid is row-major data,
  and a consumer's axes and hit test assume column 0 at the left. 0.2.2 changed
  this without recording it.
- 2026-11-01 CI checks `dart format` over `lib`, `test`, `tool`, `example/lib`
  and `example/test` — it had changed 50 of 70 files, so every edit dragged
  unrelated reflow into its diff. The style is the pre-3.7 one because the SDK
  floor is 3.0; raising the floor to 3.7 or above reformats the tree.

- 2026-11-07 `WabDotGrid` batches its fills into `drawRawPoints`, one call
  per colour and radius, rather than caching the grid as an image — Impeller
  keeps no raster cache and replays every draw each frame; batching brought
  raster within 1 ms of no grid at all, with no extra memory and no blur under
  a scaled parent, where an image would cost about 10 MB for a phone-sized
  grid and need a fallback when too large.
- 2026-11-07 Pixel claims about the dot painter are bounded, not exact: a
  change is allowed within 1.5 device px of a dot's edge, by at most 80 —
  because a round point and a circle anti-alias differently at some sub-pixel
  positions and touching dots composite in another order. Exact equality held
  only at the positions the old tests happened to use.
- 2026-11-12 A release tag waits for an explicit yes, given on the release MR
  or its issue; an approval or a merge is not that yes. An MR's "After merge"
  steps wait until its reviews have been read — 0.2.3 was tagged 52 seconds
  after #43 merged, though review 531 on it said the merge was not the
  go-ahead (#45). Superseded: on 2026-12-29 Bayanasar said that releases need
  no yes of theirs any more, and on 2026-12-30, of 0.4.0, to go by that rule
  and release where it is needed. The rest holds: a commit of `main` whose own
  checks pass, reviews read first, and a tag that is never moved.
- 2026-11-19 `kWabMonoFallback` lists the bundled WabKai right after WabMono,
  ahead of every system face — JetBrains Mono has no CJK, and the system
  faces behind it drew Chinese as a sans on Android, as empty boxes on a Linux
  desktop with no CJK font, and in a network-fetched Noto on web. A mixed line
  can be a little taller than a Latin-only one, since it takes the larger
  metrics; that is the price of drawing the glyphs at all (review 781).
- 2026-12-05 正楷 keeps every hanzi it has in the BMP, 34.0 MB against the
  Big5 cut's 19.4 MB. Bayanasar chose it over a cut to cp950 (+7 KB, 裏
  only), so Traditional forms and the almanac's old forms are 正楷 too
  (「全部補上」).

## Open

- From review 1286 on #51, still open: a web build downloads every bundled
  face before its first frame, now about 63 MB in the catalogue since 正楷
  keeps every BMP hanzi (Bayanasar, 2026-12-05). The other point of that
  review, Traditional forms the Big5 cut left out (裏, 峯, 啓, 羣), is closed
  by the same change.

- #23 one lift, dark theme as lamplight; #24 containers catalogue cell — on
  main; the issues are still open.
- #9 bare `CupertinoApp` palette falls back to system colours.
- #10 `WabBanner` fixed height overflows at raised text size.
- #21 `WabEditorialBanner` overflows at phone width with 2.5x text.
- #1 material parameters not yet on the theme extension.
- #3 bundled fonts are uncut (~30 MB in every app bundle).
- #11 pubspec has no homepage or repository.
- #12 thin kit tests; #13 no golden images; #15 two base files misfiled under
  `components/`; #16 unused raw/wrapper token layer; #17 deprecations due at
  the next major.
