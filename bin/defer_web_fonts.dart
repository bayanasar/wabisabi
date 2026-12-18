// Takes the full Chinese faces out of a Flutter web build's font manifest,
// so the page's first frame does not wait for them. Run it after
// `flutter build web`:
//
//   dart run wabisabi:defer_web_fonts [build/web]
//
// WabFontLoader.load() then registers them on the page, after the common
// cuts. Running it twice changes nothing more. See ARCHITECTURE.md, "Fonts
// in three tiers".

import 'dart:convert';
import 'dart:io';

/// The families taken out: the full faces WabFontLoader registers.
const deferredFamilies = {
  'packages/wabisabi/WabZhengKai',
  'packages/wabisabi/WabKai',
};

/// Rewrites [build]'s `assets/FontManifest.json` without
/// [deferredFamilies], and returns the families it keeps.
List<String> deferWebFonts(String build) {
  final file = File('$build/assets/FontManifest.json');
  if (!file.existsSync()) {
    throw FileSystemException(
        'no font manifest; is this a web build?', file.path);
  }
  final manifest = (jsonDecode(file.readAsStringSync()) as List<Object?>)
      .cast<Map<String, Object?>>();
  final kept = [
    for (final entry in manifest)
      if (!deferredFamilies.contains(entry['family'])) entry,
  ];
  file.writeAsStringSync(jsonEncode(kept));
  return [for (final entry in kept) entry['family']! as String];
}

void main(List<String> args) {
  if (args.length > 1) {
    stderr.writeln('usage: dart run wabisabi:defer_web_fonts [build/web]');
    exit(64);
  }
  try {
    final kept = deferWebFonts(args.isEmpty ? 'build/web' : args.single);
    stdout
      ..writeln('font manifest keeps: ${kept.join(', ')}')
      ..writeln(
        'The app must call WabFontLoader.load() from main(): without it, '
        'this page draws Chinese in fallback fonts for good.',
      );
  } on Object catch (error) {
    stderr.writeln('defer_web_fonts: $error');
    exit(1);
  }
}
