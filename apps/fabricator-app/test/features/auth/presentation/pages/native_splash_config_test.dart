import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('native launch screens do not render the legacy centered logo', () {
    final iosLaunchScreen = File(
      'ios/Runner/Base.lproj/LaunchScreen.storyboard',
    ).readAsStringSync();
    final androidLaunchScreen = File(
      'android/app/src/main/res/drawable/launch_background.xml',
    ).readAsStringSync();
    final androidV21LaunchScreen = File(
      'android/app/src/main/res/drawable-v21/launch_background.xml',
    ).readAsStringSync();
    final splashConfig = File('pubspec.yaml').readAsStringSync();

    expect(iosLaunchScreen, isNot(contains('LaunchImage')));
    expect(iosLaunchScreen, isNot(contains('Designs to Estimates')));
    expect(androidLaunchScreen, isNot(contains('@drawable/splash')));
    expect(androidV21LaunchScreen, isNot(contains('@drawable/splash')));
    expect(
      splashConfig,
      isNot(contains('image: assets/images/ls_page_3_logo.png')),
    );
  });
}
