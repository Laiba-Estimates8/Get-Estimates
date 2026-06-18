import 'package:app/app/router/app_router.dart';
import 'package:app/core/l10n/app_locale_controller.dart';
import 'package:app/core/l10n/app_localizations.dart';
import 'package:app/core/theme/app_theme.dart';
import 'package:app/core/theme/app_theme_controller.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

class _NoStretchScrollBehavior extends MaterialScrollBehavior {
  const _NoStretchScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const ClampingScrollPhysics();
  }

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child;
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale?>(
      valueListenable: AppLocaleController.instance.localeNotifier,
      builder: (context, selectedLocale, child) {
        return ValueListenableBuilder<ThemeMode>(
          valueListenable: AppThemeController.instance.themeModeNotifier,
          builder: (context, themeMode, child) {
            return StreamBuilder<User?>(
              stream: FirebaseAuth.instance.authStateChanges(),
              builder: (context, snapshot) {
                final hasSession = snapshot.data != null;
                return MaterialApp(
                  key: ValueKey('app-${hasSession ? snapshot.data?.uid : 'guest'}'),
                  debugShowCheckedModeBanner: false,
                  locale: selectedLocale,
                  themeMode: themeMode,
                  scrollBehavior: const _NoStretchScrollBehavior(),
                  onGenerateTitle: (context) =>
                      AppLocalizations.of(context).appTitle,
                  theme: AppTheme.lightTheme,
                  darkTheme: AppTheme.darkTheme,
                  localizationsDelegates: const [
                    AppLocalizationsDelegate(),
                    GlobalMaterialLocalizations.delegate,
                    GlobalWidgetsLocalizations.delegate,
                    GlobalCupertinoLocalizations.delegate,
                  ],
                  supportedLocales: AppLocalizations.supportedLocales,
                  initialRoute: hasSession
                      ? AppRouter.fabricatorInterface
                      : AppRouter.splash,
                  onGenerateRoute: AppRouter.onGenerateRoute,
                );
              },
            );
          },
        );
      },
    );
  }
}
