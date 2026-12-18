# Off the web, the full faces stay in the manifest

Status: proposed (2026-12-18), revising the tiers design of #57 after its
implementation (#59) was stopped. Issue #60 has the measurements.

## Why the tiers design stopped

The tiers design took every Chinese face out of the font manifest, because
the web engine downloads each manifest face before its first frame. Off the
web, `WabFontLoader` then registered the full faces from the bundle.

That registration copies:

- `loadFontFromList` holds all 64 MB of the full faces as anonymous
  memory.
- The manifest faces of 0.3.1 were file mappings, of which only the pages a
  glyph touches are resident.

The catalogue's release build on Linux, read from `smaps_rollup` 15 s after
start:

| | anonymous | file-backed | resident |
|---|---|---|---|
| 0.3.1 | 344 MB | 127 MB | 498 MB |
| tiers | 390 MB | 111 MB | 553 MB |

The owner judged the 50 MB unacceptable (comment 21785 on #59). Flutter has
no API that registers a font from a file without copying it, so no order of
loading removes the cost. The faces must not be registered at run time off
the web at all.

## The change

Off the web nothing changes from 0.3.1. The full faces go back into the
manifest, and only the web build defers them.

1. **The pubspec.**
   - `fonts:` declares `WabZhengKai` and `WabKai` (400, 500) again, beside
     `WabKaiLatin` and `WabMono`.
   - The common cuts stay assets for the web only.
2. **The web build.**
   - A command the package ships, `dart run wabisabi:defer_web_fonts
     [build/web]`, runs after `flutter build web`.
   - It removes `WabZhengKai` and `WabKai` from the build's
     `assets/FontManifest.json`, and nothing else. The font files stay
     where they are.
   - The web's first frame then waits only for tier 0, as in the tiers
     design.
3. **The loader** reads `FontManifest.json` first and registers no family
   the engine already holds from it.
   - Off the web it registers nothing, and both tiers complete at once with
     true.
   - On a web build the command has run on, it registers the common cuts,
     then the full faces, as before.
   - On a web build the command has not run on, the engine has already
     downloaded the full faces before the first frame, as 0.3.1 did. The
     loader skips them and registers nothing that would show. Forgetting
     the command makes the page slow, never wrong.
   - The other way round is wrong: a build the command ran on, from an app
     that never calls `load()`, shows placeholders and Noto for good. The
     command therefore ends by saying the app must call `load()` from
     `main`. The debug warning cannot catch it, since a release build has
     none.
4. **The app.**
   - An app still calls `WabFontLoader.load()` from `main`.
   - It no longer needs to await anything off the web, since the faces are
     in from the start.
   - The `await loaded(full)` in the catalogue's `main` goes.

## What it costs

- **Every app's web build gains a step.** fey's `tool/ci.sh` and its CI
  run the command after `flutter build web`. An app that skips it gets
  0.3.1's web start.
- **Development never takes the deferred path.** `flutter run -d chrome`
  does not run the command, so the page waits for the full faces as 0.3.1
  did. Only a release build with the command defers them.
  - CI checks the deferred catalogue's manifest holds neither family.
  - The loader's tests cover what it registers on such a build.
  - That the page then draws Chinese has no browser test. It is checked by
    hand, with screenshots in the PR.
- **The web build keeps a manifest that differs from the pubspec's.**
  Nothing in the build holds a hash of it: Flutter 3.47's web build writes
  a `flutter_service_worker.js` that only unregisters itself, with no list
  of cached files.
- **The Latin cut stays in every bundle,** 0.26 MB, unused off the web,
  where the full 文楷 covers it.

## Measured on a prototype

The catalogue, on the tiers branch with the change above:

| | 0.3.1 | prototype |
|---|---|---|
| Linux, resident memory 20 s after start, 2 runs | 460, 465 MB | 455, 459 MB |
| Linux, anonymous | 318 MB | 309, 317 MB |
| web at 20 Mbit/s, downloaded before the view appears | 38.6 MB | 2.6 MB |

- On the web, the page drew in 正楷 and 文楷 once the cuts arrived.
- Android goes the same way as 0.3.1: its fonts come from the manifest, so
  its memory and start are 0.3.1's.

## Not chosen

- **Register at run time, and load fewer faces off the web.** For example,
  skip 文楷 Medium, 15 MB. That still costs 35 MB or more on Linux, and
  drops a weight the components use.
- **Rewrite `FontManifest.json` on the server.** It moves the step from the
  build to every place the build is served.
