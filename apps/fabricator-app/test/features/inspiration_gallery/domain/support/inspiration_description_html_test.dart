import 'package:app/features/inspiration_gallery/domain/support/inspiration_description_html.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
