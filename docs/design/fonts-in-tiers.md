# Design: the Chinese faces in tiers

Status: direction approved by the owner (2026-12-17), to be built; for
#3's last open item (the subset script). This file is replaced by
ARCHITECTURE.md's font section when the change it describes lands.

## The problem

Flutter's web engine downloads every face in `FontManifest.json` before it
draws the first frame (`initializeEngineServices` awaits
`_downloadAssetFonts`, Flutter 3.47.2). Since 0.3.1 the manifest holds
64.5 MB of fonts:

| face | raw | brotli | zstd | gzip |
|---|---|---|---|---|
| WabZhengKai (正楷, every BMP hanzi it has) | 34.03 MB | 17.26 | 18.12 | 18.39 |
| WabKai Regular (文楷) | 15.27 MB | 7.79 | 8.26 | 8.83 |
| WabKai Medium (文楷) | 15.03 MB | 8.15 | 8.58 | 8.98 |
| WabMono ×2 | 0.23 MB | 0.10 | 0.11 | 0.10 |

Compressed sizes here and below are at a server's usual levels: brotli 5,
zstd 3, gzip 6. One consuming app measured 文楷 Regular at its own door at
8.6 MB with zstd and 9.0 MB with gzip, a little above these. So a
consuming web page shows nothing until 33–36 MB has crossed the wire,
even with the server compressing it, and 64.5 MB without. One
consuming app already works around it in its own copy of the kit: a Latin
cut before the first frame, the whole of 文楷 loaded afterwards.

Android and Linux read the same faces from the app bundle, so their first
frame does not wait on them; there the cost is bundle size, which this
design does not change.

## The design

### 1. Three tiers, cut from the same files

Every tier is cut by `tool/build_fonts.sh` from the same source font in
the same run, so a character is the same glyph in whichever tier draws it.

| tier | families | what | raw | zstd | gzip |
|---|---|---|---|---|---|
| 0, in the manifest | `WabKaiLatin` (400, 500), `WabMono` | 文楷's Latin: Basic Latin, Latin-1, Latin Extended-A, the pinyin vowels of Extended-B, general punctuation, currency, letterlike forms, arrows (502 characters) | 0.13 MB a weight | 0.05 | 0.05 |
| 1, common | `WabZhengKaiCommon`, `WabKaiCommon` (400, 500) | 7,254 hanzi in common use in Taiwan, the mainland and Japan (below); the CJK punctuation and symbols, full-width forms (U+3000–303F, U+FF00–FFEF) and bopomofo blocks 正楷 is already cut to; and kana (U+3040–30FF, U+31F0–31FF), which 文楷 has and 正楷 does not | 正楷 9.28 MB, 文楷 5.19 / 5.13 MB | 正楷 5.08, 文楷 2.95 / 3.01 | 正楷 5.07, 文楷 3.04 / 3.09 |
| 2, full | `WabZhengKai`, `WabKai` (400, 500) | as in 0.3.1 | as above | as above | as above |

The common hanzi are the union of four sets:

| set | hanzi it adds | what it brings |
|---|---|---|
| Big5 level 1 | 5,401 | Taiwan's 常用字, in its standard forms: 為, 說, 產, 眾, 絕, 裡 |
| GB2312 level 1 | 1,321 more (3,755 in all) | about 99.7% of running Simplified text |
| the Traditional forms OpenCC gives for GB2312 level 1 (`STCharacters.txt`), where they are in neither | 90 | forms Traditional text on the mainland writes: 裏, 爲, 衆, 峯, 啓, 羣 |
| JIS X 0208 level 1 | 442 more | Japanese kanji, with the kana; and with them the inherited forms 説, 産, 絶, 値, 徳, 歳 |

Big5 and GB2312 are read from Python's own codecs, and JIS X 0208 from
its `euc_jp` codec: no list to download. OpenCC's `STCharacters.txt`
(Apache-2.0) is downloaded at a pinned commit and checked by its sha256,
as the 全字庫 archive is.

Even so, some forms Traditional text on the mainland writes are not in the
common set: 綫, 鷄 and 寃 (JIS level 2), and 靑 and 淸. They come with
tier 2. Until then they fall to the fallback described in §5, in 黑體 inside
a 楷 line. JIS level 2 would bring 綫, 鷄 and 寃, at 0.9 MB more of 正楷
(zstd); the owner chose to leave it out (2026-12-17).

Kana is in tier 1 because consumers show text they did not write, such as
book titles taken from people's files, and Japanese ones are common. Without
it such a title mixes a fallback face's kana with 文楷's kanji until tier 2
arrives. It is 205 characters, 0.08 MB.

Measured with fonttools 4.69 on 0.3.1's fonts. Tier 1 adds 19.6 MB to the
repository.

### 2. Only tier 0 stays in the manifest

The pubspec's `fonts:` declares only `WabKaiLatin` and `WabMono`, so a web
page waits for about 0.5 MB of fonts (0.2 MB compressed) before its first
frame.

The other faces become package assets under `assets/fonts/`, with
Flutter's per-platform asset filter (`platforms:`, which applies to a
package's assets too):

- Tier 1 files are listed for `web` only: Android and Linux never need
  them, so their bundles do not grow.
- Tier 2 files are listed for every platform.

### 3. The chains name every tier, full face first

A chain lists each face's full family before its common cut. A family that
is not registered yet is skipped, so the common cut draws while it is the
only one in. Once the full face is in, every character of a line comes
from it, and nothing more comes from the common cut. A line is then shaped
as one run in one font, not split wherever a character falls outside the
cut:

```
kWabKaiFallback      = [WabZhengKai, WabZhengKaiCommon,
                        WabKai, WabKaiCommon, WabKaiLatin, …system]
kWabHansKaiFallback  = [WabKai, WabKaiCommon, WabKaiLatin, …system]
kWabMonoFallback     = [WabMono, WabZhengKai, WabZhengKaiCommon,
                        WabKai, WabKaiCommon, WabKaiLatin, …system]
```

The display chains start the same way, with 文楷's tiers and then the
system 行楷 names as today.

The constant names stay the same, and so does `kWabKaiFamily`
(`WabZhengKai`). 正楷 still draws every hanzi it has, and Latin still
comes from 文楷: from `WabKaiLatin` until `WabKai` is in, the same glyphs.

### 4. `WabFontLoader` registers tiers 1 and 2

```dart
enum WabFontTier { common, full }

abstract final class WabFontLoader {
  /// Starts registering the kit's Chinese faces, each family as it
  /// arrives. Call it once from main(); calling it again does nothing.
  /// It never throws.
  static void load({
    bool simplified = false, // 文楷's tiers before 正楷's
    bool full = true,        // tier 2 on the web too
    bool display = true,     // 文楷 Medium
    AssetBundle? bundle,
  });

  /// Completes once every face of [tier] is in, or has failed: true if
  /// all were registered. Never completes with an error. On native,
  /// [WabFontTier.common] completes with [WabFontTier.full].
  static Future<bool> loaded(WabFontTier tier);

  /// The faces registered so far, by family, for tests and diagnostics.
  static ValueListenable<Set<String>> get registered;
}
```

- On the web, the order is:
  1. the chain's own common cut (正楷's, or 文楷's with `simplified`);
  2. the other common cut;
  3. the full faces, 文楷 Medium last.
- On Android and Linux there is no network: it loads tier 2 straight from
  the bundle.
- A face that fails to load (fetch, decode) is reported through
  `FlutterError.reportError` with the family in its context. The loader
  then goes on to the next face. A tier with a failed face still lets the
  next tier load; the chain's other entries and the system names stand in.
- It registers through `FontLoader`, whose `loadFontFromList` sends the
  engine's `fontsChange` message, on the web (`dart:ui` in
  flutter_web_sdk) and on native (`sky_engine`) alike. `PaintingBinding`
  turns it into `systemFonts.notifyListeners()`, and `RenderParagraph`
  lays out again in `systemFontsDidChange`. So text already on screen is
  redrawn in the new face, with no rebuild from the app.

An app calls it once:

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  WabFontLoader.load();
  // On native the faces come from the bundle: wait, so the first frame has them.
  if (!kIsWeb) await WabFontLoader.loaded(WabFontTier.full);
  runApp(const App());
}
```

The loader is never started implicitly, for example by
`WabTypographyScope`. If it were, a widget test would start reading
64 MB of assets, and a font arriving partway through a later test would
change that test's pixels. In debug builds, `WabTypographyScope` prints
one warning if it builds before `load` was called.

### 5. Until tier 1 is in, on the web

For the time it takes tier 1 to arrive (about 5.1 MB compressed for a
Traditional page), the following holds:

- Latin draws in 文楷.
- Chinese falls through to Flutter's own fallback: Noto from
  `fontFallbackBaseUrl`, gstatic unless the page sets it, in 黑體. So
  does a character outside the common set while tier 2 is on its way.

An app that does not want that frame can hold its content until
`WabFontLoader.loaded(WabFontTier.common)` completes, showing only
paper. That is the app's choice; the kit does not decide it.

## What this costs and changes

- **Breaking, 0.4.0.** An app that does not call `WabFontLoader.load()`
  draws Chinese in system fonts. Every consumer needs the call in `main`.
  The debug warning names it, and the CHANGELOG says it first.
- The repository grows by 19.6 MB, for tier 1. App bundles are unchanged
  on Android and Linux. On the web, tier 1 is added to what the page
  downloads after the first frame.
- **Requests to a third-party host, on the web.** In 0.3.1 every face was
  in before the first frame, so Flutter's own fallback had nothing to
  fetch. Now, until tier 1 is in, and for characters outside it until
  tier 2 is in, the engine fetches Noto CJK slices from
  `fontFallbackBaseUrl`, which is fonts.gstatic.com unless the page sets
  it. Those requests go to another host and compete with tier 1 for
  bandwidth. A consumer that does not want them sets its own
  `fontFallbackBaseUrl`, or holds its content until
  `loaded(WabFontTier.common)` (§5). The CHANGELOG says so beside the
  breaking change.
- On native, a face that `FontLoader` registers is held in memory, where
  a manifest face is read from the bundle. The implementation PR measures
  resident memory and time to first frame on Linux and on a phone,
  against 0.3.1. A manifest face cannot be kept off the web, so there is
  no keeping tier 2 in the manifest for native only. If either figure is
  materially worse, the implementation stops and this design comes back
  for another look.

## What it leaves for later

- **Per-app cuts.** A tool that cuts an app's own strings (its ARB files)
  from the kit's faces into a family the chains name first (`WabUi`, an
  unregistered family otherwise skipped). The first frame would then draw
  the app's labels in 正楷 for about 100–300 KB. It is only worth building
  if the gap in §5 shows in practice.
- **Dropping 文楷 Medium** (15 MB in every bundle; the engine emboldens
  a face that lacks a weight, as it already does for 正楷). Here it
  only moves behind the loader and stops blocking the web.
- **woff2.** It would make tier 2 smaller still. Whether this engine's
  font loading takes woff2 is not checked here.

## How the implementation is checked

- `test/font_fallback_test.dart` checks, with the faces loaded through
  `WabFontLoader` (in `runAsync`):
  - A character in the common set draws the same pixels through tier 1
    alone as through tier 2 alone, in both faces.
  - A character outside it, such as 綫, draws in 正楷 once tier 2 is in; 説, 爲 and 裏 draw in 正楷 from tier 1 alone.
  - Each chain lists its tiers in the order above.
  - Kana (カ) on the default chain draws in 文楷 from tier 1 alone.
  - With one face's asset missing from the bundle, `load` does not throw,
    reports the error, and still registers the other faces.
    `loaded` completes with false for that face's tier and true for the
    other.
- `tool/build_fonts.sh` fails unless each tier-1 character set is a
  subset of its tier-2 font's.
- The catalogue's Android APK and Linux bundle are the same size as
  0.3.1's, to within the Latin cut: the evidence that `platforms: [web]`
  keeps tier 1 out of them, which the design depends on.
- The catalogue's web release build is served compressed. The PR reports
  the bytes and the time before its first frame, against 0.3.1, and
  screenshots before and after tier 1 arrives.
