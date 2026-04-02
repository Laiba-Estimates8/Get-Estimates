import 'dart:io';

void main() {
  final dir = Directory('.');
  final files = dir
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'));

  for (final file in files) {
    var content = file.readAsStringSync();
    if (!content.contains('CachedNetworkImage')) continue;

    content = content.replaceAll("", "");

    content = content.replaceAllMapped(
      RegExp(r'CachedNetworkImage\(\s*imageUrl:\s*([^,]+),'),
      (m) => 'Image.network(\n\,',
    );

    content = content.replaceAll(
      'errorBuilder: (context, error, stackTrace)',
      'errorBuilder: (context, error, stackTrace)',
    );

    content = content.replaceAllMapped(
      RegExp(r'placeholder:\s*\([^)]+\)\s*=>\s*const\s*ColoredBox\([^)]+\),?'),
      (m) => '',
    );

    file.writeAsStringSync(content);
  }
}
