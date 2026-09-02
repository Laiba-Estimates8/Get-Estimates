import 'package:flutter/widgets.dart';

class AppLocalizations {
  AppLocalizations(this.locale);

  final Locale locale;

  static const supportedLocales = <Locale>[Locale('en')];

  static const _localizedValues = <String, Map<String, String>>{
    'en': {
      'appTitle': 'Get Estimates',
      'skip': 'Skip',
      'next': 'Next',
      'goBack': 'Go Back',
      'getStarted': 'Get Started!',
<<<<<<< HEAD
      'pageTwoTitle': 'Smart Designs, Instant\nPrices',
      'pageTwoDescription':
          'Browse our inspiration gallery to find the perfect fit for your home. Compare styles and get transparent cost estimates instantly.',
=======
      'pageTwoTitle': 'Explore Ideas, Win\nProjects',
      'pageTwoDescription':
          'Browse real designs, compare materials and styles, and turn inspiration into fabrication or design opportunities.',
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
      'pageThreeTitle': 'One Platform, Infinite\nConnections',
      'pageThreeDescription':
          'Bridging the gap between design and delivery. A single marketplace where architects, builders, and fabricators collaborate to bring your vision to life at the right price.',
    },
  };

  String _text(String key) {
    final languageCode = _localizedValues.containsKey(locale.languageCode)
        ? locale.languageCode
        : 'en';
    final localizedMap = _localizedValues[languageCode];
    final englishMap = _localizedValues['en'];
    if (localizedMap == null || englishMap == null) return key;
    return localizedMap[key] ?? englishMap[key] ?? key;
  }

  String get appTitle => _text('appTitle');
  String get skip => _text('skip');
  String get next => _text('next');
  String get goBack => _text('goBack');
  String get getStarted => _text('getStarted');
  String get pageTwoTitle => _text('pageTwoTitle');
  String get pageTwoDescription => _text('pageTwoDescription');
  String get pageThreeTitle => _text('pageThreeTitle');
  String get pageThreeDescription => _text('pageThreeDescription');

  static AppLocalizations of(BuildContext context) {
    final localizations = Localizations.of<AppLocalizations>(
      context,
      AppLocalizations,
    );
    assert(localizations != null, 'AppLocalizations not found in context');
    return localizations!;
  }
}

class AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => AppLocalizations.supportedLocales.any(
    (supported) => supported.languageCode == locale.languageCode,
  );

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalizations> old) =>
      false;
}
