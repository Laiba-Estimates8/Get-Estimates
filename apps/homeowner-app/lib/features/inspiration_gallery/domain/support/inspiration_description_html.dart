import 'dart:convert' show HtmlEscape;

const HtmlEscape _descriptionHtmlEscaper = HtmlEscape();

const Set<String> _descriptionSectionLabels = {
  'description',
  'recommendation',
  'feature',
  'features',
  'key feature',
  'key features',
  'design feature',
  'design features',
  'material',
  'materials',
  'material specification',
  'materials specification',
  'finish',
  'finishes',
  'specification',
  'specifications',
  'dimension',
  'dimensions',
  'application',
  'applications',
  'suitability',
  'benefit',
  'benefits',
};

/// Keeps real HTML unchanged and converts plain text or lightweight Markdown
/// into safe, structured HTML for the Inspiration Gallery details renderer.
String adaptiveInspirationDescriptionHtml({
  String html = '',
  String text = '',
}) {
  final htmlCandidate = _repairLegacyDescriptionHtml(html.trim());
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
    final boldSectionLabel = standaloneBold?.group(1);
    if (heading != null ||
        (boldSectionLabel != null &&
            isInspirationDescriptionSectionLabel(boldSectionLabel))) {
      flushParagraph();
      flushList();
      final value = heading?.group(1) ?? boldSectionLabel!;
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

String _repairLegacyDescriptionHtml(String value) {
  if (value.isEmpty) return value;
  var repaired = value.replaceAllMapped(
    RegExp(
      r'&lt;\s*(/?)\s*(h|h[1-6]|p|ul|ol|li|strong|b|em|i|u|br)(\s+[^&]*?)?\s*/?\s*&gt;',
      caseSensitive: false,
    ),
    (match) =>
        '<${match.group(1) ?? ''}${match.group(2) ?? ''}${match.group(3) ?? ''}>',
  );
  repaired = repaired
      .replaceAll(RegExp(r'<\s*h\s*>', caseSensitive: false), '<h3>')
      .replaceAll(RegExp(r'<\s*/\s*h\s*>', caseSensitive: false), '</h3>');
  if (!_containsHtmlElement(repaired)) return repaired;
  repaired = repaired.replaceAllMapped(
    RegExp(
      r'<p\b[^>]*>\s*(?:\*\*|__)(.+?)(?:\*\*|__)\s*</p>',
      caseSensitive: false,
      dotAll: true,
    ),
    (match) {
      final label = match.group(1)!.trim();
      return isInspirationDescriptionSectionLabel(label)
          ? '<h3>$label</h3>'
          : match.group(0)!;
    },
  );
  repaired = repaired.replaceAllMapped(
    RegExp(r'^\s*#{1,6}\s+(.+?)\s*#*\s*$', multiLine: true),
    (match) => '<h3>${match.group(1)!.trim()}</h3>',
  );
  repaired = repaired.replaceAllMapped(
    RegExp(r'^\s*(?:\*\*|__)(.+?)(?:\*\*|__)\s*$', multiLine: true),
    (match) {
      final label = match.group(1)!.trim();
      return isInspirationDescriptionSectionLabel(label)
          ? '<h3>$label</h3>'
          : match.group(0)!;
    },
  );
  return repaired;
}

bool isInspirationDescriptionSectionLabel(String value) {
  final normalized = value.trim().replaceFirst(RegExp(r':$'), '').toLowerCase();
  return _descriptionSectionLabels.contains(normalized);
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
