// Inlines `.class { fill: ... }` from Illustrator `<style>` blocks onto each element's
// `fill="..."` so flutter_svg 2.x (vector_graphics) renders colors correctly.
//
// Run from apps/homeowner-app:
//   dart run tool/inline_svg_style_fills.dart
import 'dart:io';

const _defaultTargets = <String>[
  'assets/images/home_owner_kitchen_wardrobe_icon.svg',
  'assets/images/home_owner_clothing_wardrobe_icon.svg',
  'assets/images/home_owner_safety_grills_icon.svg',
];

void main(List<String> args) {
  final root = Directory.current;
  final paths = args.isEmpty ? _defaultTargets : args;
  var ok = true;
  for (final rel in paths) {
    final f = File('${root.path}/$rel');
    if (!f.existsSync()) {
      stderr.writeln('Missing $rel');
      ok = false;
      continue;
    }
    final before = f.readAsStringSync();
    final after = inlineSvgClassFills(before);
    if (after == before) {
      stderr.writeln('No changes for $rel (no <style> rules or already inlined?)');
    }
    f.writeAsStringSync(after);
    stdout.writeln('Inlined fills: $rel (${after.length} bytes)');
  }
  if (!ok) exit(1);
}

String inlineSvgClassFills(String raw) {
  var s = raw;
  final styleMatch = RegExp(
    r'<style[^>]*>([\s\S]*?)</style>',
    caseSensitive: false,
  ).firstMatch(s);
  if (styleMatch == null) return s;

  final styleBody = styleMatch.group(1)!;
  final fillByClass = <String, String>{};
  final ruleRe = RegExp(r'\.([a-zA-Z0-9_-]+)\s*\{([^}]*)\}');
  for (final m in ruleRe.allMatches(styleBody)) {
    final body = m.group(2)!;
    final fillMatch = RegExp(
      r'fill:\s*([^;]+);',
      caseSensitive: false,
    ).firstMatch(body);
    if (fillMatch != null) {
      fillByClass[m.group(1)!] = fillMatch.group(1)!.trim();
    }
  }
  if (fillByClass.isEmpty) return s;

  final tagRe = RegExp(
    r'<(path|rect|circle|ellipse|polygon|polyline)(\s[^>]*)\bclass="([^"]+)"',
    caseSensitive: false,
  );

  s = s.replaceAllMapped(tagRe, (m) {
    final tag = m.group(1)!;
    final attrs = m.group(2)!;
    final className = m.group(3)!;
    final fillVal = fillByClass[className];
    if (fillVal == null) return m.group(0)!;
    if (attrs.contains(RegExp(r'\bfill\s*='))) {
      return m.group(0)!;
    }
    final escaped = fillVal.replaceAll('"', '&quot;');
    return '<$tag fill="$escaped"$attrs';
  });

  // Drop heavy <style> so the runtime parser does not depend on CSS resolution.
  s = s.replaceFirst(
    RegExp(r'<style[^>]*>[\s\S]*?</style>', caseSensitive: false),
    '',
  );

  return s;
}
