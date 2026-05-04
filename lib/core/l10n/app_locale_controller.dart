import 'package:flutter/widgets.dart';

class AppLocaleController {
  AppLocaleController._();

  static final AppLocaleController instance = AppLocaleController._();

  final ValueNotifier<Locale?> localeNotifier = ValueNotifier<Locale?>(null);

  void setLocale(Locale locale) {
    if (localeNotifier.value == locale) return;
    localeNotifier.value = locale;
  }
}
