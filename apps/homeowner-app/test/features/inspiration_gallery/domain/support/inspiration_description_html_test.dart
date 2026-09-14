import 'package:app/features/inspiration_gallery/domain/support/inspiration_description_html.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('renders Markdown automatically inside HTML description blocks', () {
    for (final input in [
      '<p>**Description**<br>Natural **oak** &amp; steel.</p>',
      '<div>**Description**<br>Natural **oak** &amp; steel.</div>',
    ]) {
      expect(
        adaptiveInspirationDescriptionHtml(html: input),
        '<p><strong>Description</strong><br>Natural <strong>oak</strong> &amp; steel.</p>',
      );
    }
  });

  test('HTML in either field hides attributes and preserves formatting', () {
    const source =
        '<h2 class="title">Features</h2>'
        '<p style="color:red" data-note="a > b">Solid <b>wood</b></p>';
    const expected = '<h2>Features</h2><p>Solid <b>wood</b></p>';
    expect(adaptiveInspirationDescriptionHtml(html: source), expected);
    expect(adaptiveInspirationDescriptionHtml(text: source), expected);
  });
  test('encoded markup is rendered rather than printed as attributes', () {
    for (final source in [
      '&lt;p class=&quot;body&quot;&gt;Oak&lt;/p&gt;',
      '&amp;lt;p class=&amp;quot;body&amp;quot;&amp;gt;Oak&amp;lt;/p&amp;gt;',
      '<div>&lt;span style=&quot;color:red&quot;&gt;Oak&lt;/span&gt;</div>',
    ]) {
      expect(adaptiveInspirationDescriptionHtml(text: source), '<p>Oak</p>');
    }
  });
  test('non-content HTML and attributes cannot leak into description', () {
    expect(
      adaptiveInspirationDescriptionHtml(
        text:
            '<style>.red { color:red }</style><script>alert(1)</script>'
            '<p onclick="alert(1)">Oak &amp; steel</p><!-- note -->',
      ),
      '<p>Oak &amp; steel</p>',
    );
  });
  group('adaptiveInspirationDescriptionHtml', () {
    test('keeps an existing HTML description unchanged', () {
      const html = '<h2>Description</h2><p>Existing content.</p>';

      expect(
        adaptiveInspirationDescriptionHtml(html: html, text: 'Fallback'),
        html,
      );
    });

    test('converts Markdown headings, paragraphs, and lists to HTML', () {
      const text = '''**Description**
Premium **wardrobe** design.

**Material Specification**
- Plywood carcass
- Aluminum trim''';

      expect(
        adaptiveInspirationDescriptionHtml(text: text),
        '<h3>Description</h3>'
        '<p>Premium <strong>wardrobe</strong> design.</p>'
        '<h3>Material Specification</h3>'
        '<ul><li>Plywood carcass</li><li>Aluminum trim</li></ul>',
      );
    });

    test('escapes unsafe plain text before creating HTML', () {
      expect(
        adaptiveInspirationDescriptionHtml(
          text: 'Use 5 < 10 & "premium" materials.',
        ),
        '<p>Use 5 &lt; 10 &amp; &quot;premium&quot; materials.</p>',
      );
    });

    test('adapts a non-HTML value supplied in the HTML field', () {
      expect(
        adaptiveInspirationDescriptionHtml(
          html: '# Recommendation\nUse moisture-resistant board.',
        ),
        '<h3>Recommendation</h3>'
        '<p>Use moisture-resistant board.</p>',
      );
    });

    test('repairs legacy headings and escaped HTML', () {
      expect(
        adaptiveInspirationDescriptionHtml(
          html:
              '&lt;h&gt;Description&lt;/h&gt;'
              '<p>Body copy.</p><p>**Recommendation**</p>',
        ),
        '<h3>Description</h3><p>Body copy.</p>'
        '<h3>Recommendation</h3>',
      );
    });
  });
}
