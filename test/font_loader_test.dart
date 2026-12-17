import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wabisabi/wabisabi.dart';

/// Serves the package's assets from the working tree, and can lose one.
class _DiskBundle extends CachingAssetBundle {
  _DiskBundle({this.missing});

  final String? missing;
  final asked = <String>[];

  @override
  Future<ByteData> load(String key) async {
    asked.add(key);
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

  testWidgets('registers the full faces, and says when they are in', (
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
}
