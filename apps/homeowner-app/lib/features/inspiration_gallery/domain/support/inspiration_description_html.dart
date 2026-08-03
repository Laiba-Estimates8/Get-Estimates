import 'dart:convert' show HtmlEscape;

const HtmlEscape _descriptionHtmlEscaper = HtmlEscape();

/// Keeps real HTML unchanged and converts plain text or lightweight Markdown
/// into safe, structured HTML for the Inspiration Gallery details renderer.
String adaptiveInspirationDescriptionHtml({
  String html = '',
  String text = '',
}) {
  final htmlCandidate = html.trim();
  if (_containsHtmlElement(htmlCandidate)) return htmlCandidate;

  final source = htmlCandidate.isNotEmpty ? htmlCandidate : text.trim();
  if (source.isEmpty) return '';

  final blocks = <String>[];
  final paragraphLines = <String>[];
  final listItems = <String>[];
  String? listTag;

  void flushParagraph() {
    if (paragraphLines.isEmpty) return;
    blocks.add(
      '<p>${paragraphLines.map(_inlineMarkdownToHtml).join('<br>')}</p>',
    );
    paragraphLines.clear();
  }

  void flushList() {
    if (listItems.isEmpty || listTag == null) return;
    blocks.add(
      '<$listTag>${listItems.map((item) => '<li>$item</li>').join()}</$listTag>',
    );
    listItems.clear();
    listTag = null;
  }

  for (final rawLine in source.replaceAll('\r\n', '\n').split('\n')) {
    final line = rawLine.trim();
    if (line.isEmpty) {
      flushParagraph();
      flushList();
      continue;
    }

    final heading = RegExp(r'^#{1,6}\s+(.+?)\s*#*$').firstMatch(line);
    final standaloneBold = RegExp(
      r'^(?:\*\*|__)(.+?)(?:\*\*|__)$',
    ).firstMatch(line);
    if (heading != null || standaloneBold != null) {
      flushParagraph();
      flushList();
      final value = heading?.group(1) ?? standaloneBold!.group(1)!;
      blocks.add('<h3>${_inlineMarkdownToHtml(value)}</h3>');
      continue;
    }

    final unordered = RegExp(r'^[-*+]\s+(.+)$').firstMatch(line);
    final ordered = RegExp(r'^\d+[.)]\s+(.+)$').firstMatch(line);
    if (unordered != null || ordered != null) {
      flushParagraph();
      final nextTag = unordered != null ? 'ul' : 'ol';
      if (listTag != null && listTag != nextTag) flushList();
      listTag = nextTag;
      listItems.add(_inlineMarkdownToHtml((unordered ?? ordered)!.group(1)!));
      continue;
    }

    flushList();
    paragraphLines.add(line);
  }

  flushParagraph();
  flushList();
  return blocks.join();
}

bool _containsHtmlElement(String value) {
  return RegExp(
    r'<\s*/?\s*[a-z][a-z0-9-]*(?:\s+[^<>]*?)?\s*/?\s*>',
    caseSensitive: false,
  ).hasMatch(value);
}

String _inlineMarkdownToHtml(String value) {
  var escaped = _descriptionHtmlEscaper.convert(value);
  escaped = escaped.replaceAllMapped(
    RegExp(r'(\*\*|__)(.+?)\1'),
    (match) => '<strong>${match.group(2)}</strong>',
  );
  escaped = escaped.replaceAllMapped(
    RegExp(r'(?<!\*)\*([^*]+?)\*(?!\*)|(?<!_)_([^_]+?)_(?!_)'),
    (match) => '<em>${match.group(1) ?? match.group(2)}</em>',
  );
  return escaped;
}
