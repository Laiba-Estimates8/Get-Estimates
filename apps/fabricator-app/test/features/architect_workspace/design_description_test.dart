import 'package:app/features/inspiration_gallery/domain/support/inspiration_description_html.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('library descriptions hide markup, attributes and unsafe content', () {
    expect(
      inspirationDescriptionPlainText(
        '<h2 style="color:red">Design</h2><p onclick="bad()">Details &amp; notes</p><script>bad()</script>',
      ),
      'Design\nDetails & notes',
    );
    expect(
      inspirationDescriptionPlainText(
        '&lt;p class="x"&gt;New upload&lt;/p&gt;',
      ),
      'New upload',
    );
    expect(inspirationDescriptionPlainText('Ordinary text'), 'Ordinary text');
  });
}
