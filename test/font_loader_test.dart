import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wabisabi/wabisabi.dart';

import '../bin/defer_web_fonts.dart';

/// Serves the package's assets from the working tree, and can lose one.
/// Its font manifest declares [manifest], or cannot be read if null.
class _DiskBundle extends CachingAssetBundle {
  _DiskBundle({this.missing, this.manifest = const [], this.held});

  final String? missing;

  /// An asset whose load waits until this completes.
  final ({String key, Completer<void> until})? held;
  final List<String>? manifest;
  final asked = <String>[];

  @override
  Future<ByteData> load(String key) async {
    if (key == 'FontManifest.json') {
      final families = manifest;
      if (families == null) {
        throw FlutterError('Unable to load asset: "$key".');
      }
      final json = jsonEncode([
        for (final family in families) {'family': family, 'fonts': <Object>[]},
      ]);
      return ByteData.sublistView(utf8.encode(json));
    }
    asked.add(key);
    if (key == held?.key) {
      await held!.until.future;
    }
    if (key == missing) {
      throw FlutterError('Unable to load asset: "$key".');
    }
    final bytes = await File(
      key.replaceFirst('packages/wabisabi/', ''),
    ).readAsBytes();
    return ByteData.sublistView(bytes);
  }
}

const _fonts = 'packages/wabisabi/assets/fonts';
const _zhengKai = 'packages/wabisabi/WabZhengKai';
const _wenKai = 'packages/wabisabi/WabKai';

List<String> _files(List<({String family, String asset})> faces) => [
      for (final face in faces) face.asset.replaceFirst('$_fonts/', ''),
    ];

void main() {
  tearDown(WabFontLoader.debugReset);

  group('the plan', () {
    test(
        'on the web: the chain\'s own common cut, the other, then the full '
        'faces, Medium last', () {
      final plan = WabFontLoader.plan(web: true);
      expect(_files(plan[WabFontTier.common]!), [
        'WabZhengKaiCommon-Regular.ttf',
        'WabKaiCommon-Regular.ttf',
        'WabKaiCommon-Medium.ttf',
      ]);
      expect(_files(plan[WabFontTier.full]!), [
        'WabZhengKai-Regular.ttf',
        'WabKai-Regular.ttf',
        'WabKai-Medium.ttf',
      ]);
      expect(plan[WabFontTier.full]!.map((face) => face.family), [
        _zhengKai,
        _wenKai,
        _wenKai,
      ]);
    });

    test('a Simplified app takes 文楷 first', () {
      final plan = WabFontLoader.plan(web: true, simplified: true);
      expect(
          _files(plan[WabFontTier.common]!).first, 'WabKaiCommon-Regular.ttf');
      expect(_files(plan[WabFontTier.full]!).first, 'WabKai-Regular.ttf');
    });

    test('without the full faces or Medium, on the web', () {
      final plan = WabFontLoader.plan(web: true, full: false, display: false);
      expect(_files(plan[WabFontTier.common]!), [
        'WabZhengKaiCommon-Regular.ttf',
        'WabKaiCommon-Regular.ttf',
      ]);
      expect(plan[WabFontTier.full], isEmpty);
    });

    test('an app all in 文楷 has nothing of 正楷\'s', () {
      final plan = WabFontLoader.plan(web: true, zhengKai: false);
      expect(_files(plan[WabFontTier.common]!), [
        'WabKaiCommon-Regular.ttf',
        'WabKaiCommon-Medium.ttf',
      ]);
      expect(_files(plan[WabFontTier.full]!), [
        'WabKai-Regular.ttf',
        'WabKai-Medium.ttf',
      ]);
    });

    test('off the web: the full faces alone, whatever full says', () {
      final plan = WabFontLoader.plan(web: false, full: false);
      expect(plan[WabFontTier.common], isEmpty);
      expect(_files(plan[WabFontTier.full]!), [
        'WabZhengKai-Regular.ttf',
        'WabKai-Regular.ttf',
        'WabKai-Medium.ttf',
      ]);
    });

    test('every asset it names is declared in the pubspec', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      for (final web in [true, false]) {
        for (final faces in WabFontLoader.plan(web: web).values) {
          for (final file in _files(faces)) {
            expect(pubspec, contains('assets/fonts/$file'));
          }
        }
      }
    });
  });

  test('every chain lists a face\'s full family before its cuts', () {
    const tiers = [
      [_zhengKai, '${_zhengKai}Common'],
      [_wenKai, '${_wenKai}Common', '${_wenKai}Latin'],
    ];
    for (final chain in [
      kWabKaiFallback,
      kWabHansKaiFallback,
      kWabDisplayFallback,
      kWabHansDisplayFallback,
      kWabMonoFallback,
      kWabHansMonoFallback,
    ]) {
      for (final face in tiers) {
        final at = [for (final family in face) chain.indexOf(family)];
        if (at.first == -1) {
          expect(at, everyElement(-1), reason: '$chain');
          continue;
        }
        // In order, one after another.
        expect(at, [for (var i = 0; i < at.length; i++) at.first + i],
            reason: '$chain');
      }
    }
    expect(kWabHansKaiFallback.indexOf(_zhengKai), -1);
  });

  testWidgets('off the web, the manifest has the faces: it registers none', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final bundle = _DiskBundle(manifest: [_zhengKai, _wenKai]);
      WabFontLoader.load(bundle: bundle);

      expect(await WabFontLoader.loaded(WabFontTier.full), isTrue);
      expect(await WabFontLoader.loaded(WabFontTier.common), isTrue);
      expect(WabFontLoader.registered.value, {_zhengKai, _wenKai});
      expect(bundle.asked, isEmpty);
    });
  });

  testWidgets('a web build the command did not run on: it registers none', (
    tester,
  ) async {
    await tester.runAsync(() async {
      WabFontLoader.debugWeb = true;
      final bundle = _DiskBundle(manifest: [_zhengKai, _wenKai]);
      WabFontLoader.load(bundle: bundle);

      expect(await WabFontLoader.loaded(WabFontTier.common), isTrue);
      expect(await WabFontLoader.loaded(WabFontTier.full), isTrue);
      expect(bundle.asked, isEmpty);
    });
  });

  testWidgets('a web build not deferred, told to skip the full faces', (
    tester,
  ) async {
    await tester.runAsync(() async {
      WabFontLoader.debugWeb = true;
      final bundle = _DiskBundle(manifest: [_zhengKai, _wenKai]);
      WabFontLoader.load(bundle: bundle, full: false);

      expect(await WabFontLoader.loaded(WabFontTier.common), isTrue);
      expect(await WabFontLoader.loaded(WabFontTier.full), isTrue);
      expect(bundle.asked, isEmpty);
    });
  });

  testWidgets('a manifest with 文楷 is whole for an app without 正楷', (
    tester,
  ) async {
    await tester.runAsync(() async {
      WabFontLoader.debugWeb = true;
      final bundle = _DiskBundle(manifest: [_wenKai]);
      WabFontLoader.load(bundle: bundle, zhengKai: false);

      expect(await WabFontLoader.loaded(WabFontTier.common), isTrue);
      expect(await WabFontLoader.loaded(WabFontTier.full), isTrue);
      expect(bundle.asked, isEmpty);
    });
  });

  testWidgets('without 正楷 and Medium, two files are fetched and no more', (
    tester,
  ) async {
    await tester.runAsync(() async {
      WabFontLoader.debugWeb = true;
      final bundle = _DiskBundle();
      WabFontLoader.load(bundle: bundle, zhengKai: false, display: false);

      expect(await WabFontLoader.loaded(WabFontTier.full), isTrue);
      expect(
          _files([
            for (final key in bundle.asked) (family: '', asset: key),
          ]),
          ['WabKaiCommon-Regular.ttf', 'WabKai-Regular.ttf']);
    });
  });

  testWidgets('on the web, cuts the manifest holds are in at once', (
    tester,
  ) async {
    await tester.runAsync(() async {
      WabFontLoader.debugWeb = true;
      final until = Completer<void>();
      final bundle = _DiskBundle(
        manifest: ['${_zhengKai}Common', '${_wenKai}Common'],
        held: (key: '$_fonts/WabZhengKai-Regular.ttf', until: until),
      );
      WabFontLoader.load(bundle: bundle);

      // In while the first full face is still on its way.
      expect(
        await WabFontLoader.loaded(WabFontTier.common)
            .timeout(const Duration(seconds: 5)),
        isTrue,
      );
      expect(bundle.asked, ['$_fonts/WabZhengKai-Regular.ttf']);

      until.complete();
      expect(await WabFontLoader.loaded(WabFontTier.full), isTrue);
      expect(
          _files([
            for (final key in bundle.asked) (family: '', asset: key),
          ]),
          [
            'WabZhengKai-Regular.ttf',
            'WabKai-Regular.ttf',
            'WabKai-Medium.ttf',
          ]);
    });
  });

  testWidgets('on the web, it skips a family the manifest holds', (
    tester,
  ) async {
    await tester.runAsync(() async {
      WabFontLoader.debugWeb = true;
      final bundle = _DiskBundle(manifest: [_zhengKai]);
      WabFontLoader.load(bundle: bundle);

      expect(await WabFontLoader.loaded(WabFontTier.full), isTrue);
      expect(
          _files([
            for (final key in bundle.asked) (family: '', asset: key),
          ]),
          [
            'WabZhengKaiCommon-Regular.ttf',
            'WabKaiCommon-Regular.ttf',
            'WabKaiCommon-Medium.ttf',
            'WabKai-Regular.ttf',
            'WabKai-Medium.ttf',
          ]);
    });
  });

  testWidgets('a manifest it cannot read is reported, and it loads all', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final reported = <FlutterErrorDetails>[];
      final onError = FlutterError.onError;
      FlutterError.onError = reported.add;
      addTearDown(() => FlutterError.onError = onError);

      final bundle = _DiskBundle(manifest: null);
      WabFontLoader.load(bundle: bundle);

      expect(await WabFontLoader.loaded(WabFontTier.full), isTrue);
      expect(bundle.asked, hasLength(3));
      expect(reported.single.context.toString(), contains('FontManifest'));
    });
  });

  testWidgets('with nothing in the manifest, it registers the full faces', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final bundle = _DiskBundle();
      expect(WabFontLoader.started, isFalse);
      WabFontLoader.load(bundle: bundle);
      WabFontLoader.load(bundle: bundle);
      expect(WabFontLoader.started, isTrue);

      expect(await WabFontLoader.loaded(WabFontTier.full), isTrue);
      expect(await WabFontLoader.loaded(WabFontTier.common), isTrue);
      expect(WabFontLoader.registered.value, {_zhengKai, _wenKai});
      // Once, for all that it was called twice.
      expect(bundle.asked, hasLength(3));
    });
  });

  testWidgets('a face that fails is reported, and the rest still load', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final reported = <FlutterErrorDetails>[];
      final onError = FlutterError.onError;
      FlutterError.onError = reported.add;
      addTearDown(() => FlutterError.onError = onError);

      WabFontLoader.load(
        bundle: _DiskBundle(missing: '$_fonts/WabZhengKai-Regular.ttf'),
      );

      expect(await WabFontLoader.loaded(WabFontTier.full), isFalse);
      expect(WabFontLoader.registered.value, {_wenKai});
      expect(reported, hasLength(1));
      expect(reported.single.library, 'wabisabi');
      expect(
        reported.single.context.toString(),
        contains('WabZhengKai-Regular.ttf'),
      );
    });
  });

  testWidgets('a handler that throws does not stop the rest', (tester) async {
    await tester.runAsync(() async {
      final onError = FlutterError.onError;
      FlutterError.onError = (details) => throw StateError('the app\'s own');
      addTearDown(() => FlutterError.onError = onError);

      WabFontLoader.load(
        bundle: _DiskBundle(missing: '$_fonts/WabZhengKai-Regular.ttf'),
      );

      expect(await WabFontLoader.loaded(WabFontTier.full), isFalse);
      expect(await WabFontLoader.loaded(WabFontTier.common), isFalse);
      expect(WabFontLoader.registered.value, {_wenKai});
    });
  });

  testWidgets('on the web, a common cut that fails leaves the full faces', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final reported = <FlutterErrorDetails>[];
      final onError = FlutterError.onError;
      FlutterError.onError = reported.add;
      addTearDown(() => FlutterError.onError = onError);

      WabFontLoader.debugWeb = true;
      final bundle = _DiskBundle(
        missing: '$_fonts/WabZhengKaiCommon-Regular.ttf',
      );
      WabFontLoader.load(bundle: bundle);

      expect(await WabFontLoader.loaded(WabFontTier.common), isFalse);
      expect(await WabFontLoader.loaded(WabFontTier.full), isTrue);
      expect(WabFontLoader.registered.value, {
        '${_wenKai}Common',
        _zhengKai,
        _wenKai,
      });
      expect(reported, hasLength(1));
      // The common cuts first, the chain's own before the other.
      expect(bundle.asked.first, '$_fonts/WabZhengKaiCommon-Regular.ttf');
      expect(bundle.asked, hasLength(6));
    });
  });

  test('awaiting a tier before load is a debug assertion', () {
    expect(
      () => WabFontLoader.loaded(WabFontTier.full),
      throwsA(isA<AssertionError>()),
    );
  });

  group('defer_web_fonts', () {
    late Directory build;
    setUp(() {
      build = Directory.systemTemp.createTempSync('wab-web-');
      Directory('${build.path}/assets').createSync();
      File('${build.path}/assets/FontManifest.json').writeAsStringSync(
        jsonEncode([
          for (final family in [
            'MaterialIcons',
            'packages/wabisabi/WabKaiLatin',
            _zhengKai,
            _wenKai,
            'packages/wabisabi/WabMono',
          ])
            {
              'family': family,
              'fonts': [
                {'asset': '$family.ttf'},
              ],
            },
        ]),
      );
    });
    tearDown(() => build.deleteSync(recursive: true));

    test('takes out the full faces, and nothing else', () {
      const kept = [
        'MaterialIcons',
        'packages/wabisabi/WabKaiLatin',
        'packages/wabisabi/WabMono',
      ];
      expect(deferWebFonts(build.path), kept);
      final manifest = jsonDecode(
        File('${build.path}/assets/FontManifest.json').readAsStringSync(),
      ) as List<Object?>;
      expect(manifest.map((entry) => (entry! as Map)['family']), kept);
      expect((manifest.first! as Map)['fonts'], [
        {'asset': 'MaterialIcons.ttf'},
      ]);
      // Twice is once.
      expect(deferWebFonts(build.path), kept);
    });

    test('a directory with no manifest is an error', () {
      expect(
        () => deferWebFonts('${build.path}/nothing'),
        throwsA(isA<FileSystemException>()),
      );
    });

    test('takes out exactly the families the loader registers in full', () {
      expect(
        {
          for (final face in WabFontLoader.plan(web: true)[WabFontTier.full]!)
            face.family,
        },
        deferredFamilies,
      );
      final pubspec = File('pubspec.yaml').readAsStringSync();
      for (final family in deferredFamilies) {
        expect(
          pubspec,
          contains('- family: ${family.split('/').last}\n'),
        );
      }
    });
  });
}
