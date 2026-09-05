import 'package:flutter/material.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html;

/// Renders only supported text formatting; never executes or loads HTML content.
class ArchitectDescriptionText extends StatelessWidget {
  const ArchitectDescriptionText({
    super.key,
    required this.text,
    this.formatted = '',
    this.style,
  });
  final String text, formatted;
  final TextStyle? style;
  @override
  Widget build(BuildContext context) {
    if (formatted.trim().isEmpty) {
      return Text(
        text.trim().isEmpty ? 'No description provided.' : text,
        style: style,
      );
    }
    List<InlineSpan> spans(dom.Node node, TextStyle current) {
      if (node is dom.Text) return [TextSpan(text: node.text, style: current)];
      if (node is! dom.Element) {
        return node.nodes.expand((n) => spans(n, current)).toList();
      }
      final tag = node.localName;
      if (['script', 'style', 'iframe', 'img', 'video'].contains(tag)) {
        return [];
      }
      if (tag == 'br') return [const TextSpan(text: '\n')];
      var next = current;
      if (['b', 'strong'].contains(tag)) {
        next = next.copyWith(fontWeight: FontWeight.bold);
      }
      if (['i', 'em'].contains(tag)) {
        next = next.copyWith(fontStyle: FontStyle.italic);
      }
      if (tag == 'u') {
        next = next.copyWith(decoration: TextDecoration.underline);
      }
      if (['h1', 'h2', 'h3', 'h4', 'h5', 'h6'].contains(tag)) {
        next = next.copyWith(
          fontWeight: FontWeight.w800,
          fontSize: (current.fontSize ?? 16) * 1.2,
        );
      }
      final result = <InlineSpan>[];
      if (tag == 'li') {
        final parent = node.parent;
        final number =
            parent?.children
                .where((e) => e.localName == 'li')
                .toList()
                .indexOf(node) ??
            0;
        result.add(
          TextSpan(
            text: parent?.localName == 'ol' ? '${number + 1}. ' : '• ',
            style: next,
          ),
        );
      }
      result.addAll(node.nodes.expand((n) => spans(n, next)));
      if (['p', 'div', 'li', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6'].contains(tag)) {
        result.add(const TextSpan(text: '\n'));
      }
      return result;
    }

    return Text.rich(
      TextSpan(
        children: spans(
          html.parseFragment(formatted),
          style ?? DefaultTextStyle.of(context).style,
        ),
      ),
    );
  }
}
