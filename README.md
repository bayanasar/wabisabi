# wabisabi

侘寂 — a Flutter widget kit with an East Asian document grammar. Paper with a
deckle edge, wood with a grain, cinnabar that reads as a pressed seal. Every
surface is painted procedurally; there is not one image asset in the package.

No third-party dependencies. The Flutter SDK and nothing else.

```yaml
dependencies:
  wabisabi:
    git:
      url: https://github.com/bayanasar/wabisabi
      ref: 8e7b74ae47ec04c601d940b67d7d6f9e358c549a # 0.4.0
```

```dart
import 'package:wabisabi/wabisabi.dart';

MaterialApp(
  theme: WabTheme.materialTheme(lightTheme: true),
  darkTheme: WabTheme.materialTheme(lightTheme: false),
  themeMode: ThemeMode.system,
  home: const MyPage(),
);
```

Read the palette with `WabTheme.of(context)`; it travels on `ThemeData`, so a
widget that reads it rebuilds when the theme changes.

```dart
final wab = WabTheme.of(context);
WabButton(
  kind: WabMaterialKind.wood,
  onPressed: () {},
  child: Text('取 茶', style: TextStyle(color: wab.textColor)),
);
```

## The catalogue

`example/` is the specimen board: every type the package exports is drawn
there, and CI fails if one is not. Run it with `flutter run` from `example/`,
or build it for the web.

## Layout

`tokens/ → theme/ → materials/ → components/`, one barrel at
`lib/wabisabi.dart`. What the layers mean and what is deliberately left undone
is in [ARCHITECTURE.md](ARCHITECTURE.md). The rules that can be checked are
checked, by `tool/check_layering.dart` and `tool/check_public_api.dart` in CI.

## Fonts

Off the web nothing needs doing: the faces are in the font manifest, and the
engine reads them from the bundle.

The web downloads every face in the manifest before its first frame, and the
Chinese faces are 64 MB. To have the page draw first, take them out of the
web build's manifest and let the loader bring them in:

```sh
flutter build web
dart run wabisabi:defer_web_fonts build/web
```

```dart
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  WabFontLoader.load();
  runApp(const App());
}
```

The loader reads the manifest and registers only what it lacks, so calling
it costs nothing off the web, or on a web build the command did not run on.
Such a build waits for the full faces before its first frame, as 0.3.1 did.
The other way round is not safe: a build the command ran on, from an app
that never calls `load()`, draws Chinese in fallback fonts for good.

`flutter run -d chrome` does not run the command, so development always
takes the 0.3.1 path. Look at a release build to see the deferred one.

On a deferred build the loader registers each face's common cut first: the
7,254 hanzi in common use, about 5 MB compressed for 正楷. The full faces
follow. Until the common cut arrives, and for rarer characters until the
full face does, Flutter falls back on its own: placeholder glyphs at first,
then Noto, which it fetches from `fontFallbackBaseUrl`: fonts.gstatic.com
unless the page sets its own. An app that must make no request to a
third-party host sets `fontFallbackBaseUrl` to a host of its own: waiting for
`WabFontLoader.loaded(WabFontTier.common)` holds the page back only until
the common cuts are in, and a rarer character after that still asks for
Noto.

An app that draws all its text in 文楷, as one in Simplified does, calls
`load(simplified: true, zhengKai: false, display: false)`. It then fetches
two files, 文楷's common cut (3.0 MB compressed) and 文楷 whole, in place of
six.

The package bundles its own faces so consumers never depend on a system font:

- **WabZhengKai** — 全字庫正楷體 ([TW-Kai](https://data.gov.tw/dataset/5961)),
  the default face. Cut to its hanzi in the BMP and CJK punctuation, with no
  Latin, so it draws Chinese characters and nothing else.
- **WabKai** — [LXGW WenKai TC](https://github.com/lxgw/LxgwWenKaiTC) (霞鶩文楷 TC),
  繁簡全覆蓋, Regular and Medium. It follows WabZhengKai in every chain, so it
  draws Latin, digits and characters past the BMP, and it leads
  the Simplified chains (`kWabHansKaiFallback`, `kWabHansMonoFallback`,
  `WabTypographyScope(simplified: true)`), so a Simplified line is one face.
  The kit's components take their chains from `WabFonts.of(context)`, so they
  follow the scope; a consumer's own styles can do the same.
- **WabMono** — [JetBrains Mono](https://github.com/JetBrains/JetBrainsMono),
  static 400/500 instances. It has no CJK; `kWabMonoFallback` puts WabKai
  next, so Chinese in a monospace label is drawn in WabKai too.

All are licensed **SIL Open Font License 1.1**, not under this package's
licence; TW-Kai's notice offers the OFL or Taiwan's Open Government Data
License, and the kit takes the OFL. The full OFL texts ship in `assets/fonts/`. The files are renamed
because OFL reserves the original names; if you rebuild them, keep the renaming
(`tool/build_fonts.sh` does).

This is roughly 64 MB of font data in every app that bundles it — a
deliberate trade for never falling back to a system face — and about 20 MB
more on the web, for the common cuts. Only 0.5 MB of it, the Latin cut and
WabMono, holds up a web page's first frame. See ARCHITECTURE.md.

## Licence

BSD 3-Clause. See [LICENSE](LICENSE).
