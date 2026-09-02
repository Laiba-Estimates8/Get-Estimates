import 'package:app/core/localization/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('professional onboarding copy applies to both supported roles', () {
    final localizations = AppLocalizations(const Locale('en'));

    expect(localizations.pageTwoTitle, contains('Projects'));
    expect(localizations.pageTwoDescription, contains('fabrication'));
    expect(localizations.pageTwoDescription, contains('design'));
    expect(localizations.pageTwoDescription, isNot(contains('your home')));
  });
}
