import 'dart:convert' show HtmlEscape;
import 'package:html/dom.dart' show Element, Node, Text;
import 'package:html/parser.dart' show parseFragment;

const HtmlEscape _descriptionHtmlEscaper = HtmlEscape();

String _normalizeDescriptionMarkup(String value, [int depth = 0]) {
  if (value.isEmpty) return value;
  final fragment = parseFragment(value);
  if (fragment.children.isEmpty) {
    final decoded = fragment.text ?? '';
    if (depth < 4 && decoded != value && _containsHtmlElement(decoded)) {
      return _normalizeDescriptionMarkup(decoded, depth + 1);
    }
    // Some legacy records escaped their entire description more than once.
    if (depth < 4 && decoded != value && decoded.contains('&')) {
      final nested = _normalizeDescriptionMarkup(decoded, depth + 1);
      if (_containsHtmlElement(nested)) return nested;
    }
    return value;
  }
  String render(Node node) {
    if (node is Text) {
      final text = node.data;
      if (depth < 4) {
        final nested = _normalizeDescriptionMarkup(text, depth + 1);
        if (nested != text || _containsHtmlElement(nested)) return nested;
      }
      return _descriptionHtmlEscaper.convert(text);
    }
    if (node is! Element) return '';
    final tag = node.localName;
    if (const {
      'script',
      'style',
      'iframe',
      'object',
      'template',
      'noscript',
    }.contains(tag)) {
      return '';
    }
    final content = node.nodes.map(render).join();
    if (tag == 'br') return '<br>';
    if (const {
      'h',
      'h1',
      'h2',
      'h3',
      'h4',
      'h5',
      'h6',
      'p',
      'ul',
      'ol',
      'li',
      'strong',
      'b',
      'em',
      'i',
      'u',
    }.contains(tag)) {
      return '<$tag>$content</$tag>';
    }
    if (const {'div', 'section', 'article', 'blockquote'}.contains(tag)) {
      return '<p>$content</p>';
    }
    return content;
  }

  final result = fragment.nodes.map(render).join();
  return result.isEmpty ? '<p></p>' : result;
}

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
  final htmlCandidate = _repairLegacyDescriptionHtml(
    _normalizeDescriptionMarkup(
      html.trim().isNotEmpty ? html.trim() : text.trim(),
    ),
  );
  if (_containsHtmlElement(htmlCandidate)) {
    return _renderMarkdownInsideHtml(htmlCandidate);
  }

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

String _renderMarkdownInsideHtml(String html) {
  String render(Node node) {
    if (node is Text) return _inlineMarkdownToHtml(node.data);
    if (node is! Element) return '';
    if (node.localName == 'br') return '<br>';
    final content = node.nodes.map(render).join();
    return '<${node.localName}>$content</${node.localName}>';
  }

  // Normalize mixed editor content without changing the stored description.
  return parseFragment(html).nodes.map(render).join();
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
