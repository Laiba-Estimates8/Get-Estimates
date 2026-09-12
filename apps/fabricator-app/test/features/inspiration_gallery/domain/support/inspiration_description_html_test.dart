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
    test('repairs legacy and escaped headings', () {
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

    test('converts Markdown headings and lists', () {
      expect(
        adaptiveInspirationDescriptionHtml(
          text: '**Features**\n- Safety Grill\n- CNC Design',
        ),
        '<h3>Features</h3>'
        '<ul><li>Safety Grill</li><li>CNC Design</li></ul>',
      );
    });
  });
}
