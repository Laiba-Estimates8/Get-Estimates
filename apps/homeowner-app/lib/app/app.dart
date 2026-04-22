import 'package:app/app/app_navigator.dart';
import 'package:app/app/router/app_router.dart';
import 'package:app/core/l10n/app_locale_controller.dart';
import 'package:app/core/l10n/app_localizations.dart';
import 'package:app/core/theme/app_theme.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

/// When non-empty, overrides [MaterialApp.initialRoute] (dev/testing only).
/// Default is always [AppRouter.splash] so emulator matches real cold start.
/// Examples:
/// - `--dart-define=INITIAL_ROUTE=/role/home-owner` (jump to dashboard)
/// - `--dart-define=INITIAL_ROUTE=/onboarding-2`
const String _kInitialRouteFromEnv = String.fromEnvironment('INITIAL_ROUTE');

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
        return MaterialApp(
          navigatorKey: AppNavigator.key,
          debugShowCheckedModeBanner: false,
          locale: selectedLocale,
          scrollBehavior: const _NoStretchScrollBehavior(),
          onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
          theme: AppTheme.lightTheme,
          builder: (context, child) {
            final widget = child ?? const SizedBox.shrink();
            // iOS: default MediaQuery.padding.top reserves space below the status bar
            // but nothing paints there, which reads as a black/empty band. Removing
            // top padding lets full-bleed heroes/gradients draw edge-to-edge; use
            // MediaQuery.viewPaddingOf(context).top when positioning controls.
            if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) {
              return widget;
            }
            return MediaQuery.removePadding(
              context: context,
              removeTop: true,
              child: widget,
            );
          },
          localizationsDelegates: const [
            AppLocalizationsDelegate(),
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          initialRoute: _kInitialRouteFromEnv.isNotEmpty
              ? _kInitialRouteFromEnv
              : AppRouter.splash,
          onGenerateRoute: AppRouter.onGenerateRoute,
        );
      },
    );
  }
}
