import 'package:app/app/router/app_router.dart';
import 'package:app/features/app_measurement/presentation/widgets/meta_measurement_preferences.dart';
import 'package:app/features/launch_promotion/presentation/widgets/launch_promotion_host.dart';
import 'package:app/core/l10n/app_locale_controller.dart';
import 'package:app/core/l10n/app_localizations.dart';
import 'package:app/core/theme/app_theme.dart';
import 'package:app/core/theme/app_theme_controller.dart';
import 'package:app/shared/presentation/bloc_observer/homeowner_app_bloc_observer.dart';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

/// When non-empty, overrides the homeowner router initial location (dev/testing only).
/// Default is always [AppRouter.splash] so emulator matches real cold start.
/// Examples:
/// - `--dart-define=INITIAL_ROUTE=/role/home-owner` (jump to dashboard)
/// - `--dart-define=INITIAL_ROUTE=/onboarding-2`
const String _kInitialRouteFromEnv = String.fromEnvironment('INITIAL_ROUTE');

final GoRouter _homeownerRouter = AppRouter.buildRouter(
  initialLocation: _kInitialRouteFromEnv.isNotEmpty
      ? _kInitialRouteFromEnv
      : AppRouter.splash,
);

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

  static bool _observerInstalled = false;

  static void _ensureBlocObserverInstalled() {
    if (_observerInstalled && Bloc.observer is HomeownerAppBlocObserver) {
      return;
    }
    if (Bloc.observer is! HomeownerAppBlocObserver) {
      Bloc.observer = HomeownerAppBlocObserver();
    }
    _observerInstalled = true;
  }

  @override
  Widget build(BuildContext context) {
    _ensureBlocObserverInstalled();
    return ValueListenableBuilder<Locale?>(
      valueListenable: AppLocaleController.instance.localeNotifier,
      builder: (context, selectedLocale, child) {
        return ValueListenableBuilder<ThemeMode>(
          valueListenable: AppThemeController.instance.themeModeNotifier,
          builder: (context, themeMode, child) {
            return MaterialApp.router(
              debugShowCheckedModeBanner: false,
              locale: selectedLocale,
              themeMode: themeMode,
              scrollBehavior: const _NoStretchScrollBehavior(),
              onGenerateTitle: (context) =>
                  AppLocalizations.of(context).appTitle,
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              builder: (context, child) {
                Widget widget = LaunchPromotionHost(
                  router: _homeownerRouter,
                  homePath: AppRouter.homeOwnerInterface,
                  explorePath: AppRouter.homeOwnerInspirationGallery,
                  beforePromotion: (context) => showMetaMeasurementPreferences(
                    context,
                    onlyIfUndecided: true,
                  ),
                  child: child ?? const SizedBox.shrink(),
                );
                if (kIsWeb) {
                  return widget;
                }
                if (defaultTargetPlatform == TargetPlatform.iOS) {
                  return MediaQuery.removePadding(
                    context: context,
                    removeTop: true,
                    child: widget,
                  );
                }
                if (defaultTargetPlatform == TargetPlatform.android) {
                  widget = MediaQuery.removePadding(
                    context: context,
                    removeBottom: true,
                    child: widget,
                  );
                }
                return widget;
              },
              localizationsDelegates: const [
                AppLocalizationsDelegate(),
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: _homeownerRouter,
            );
          },
        );
      },
    );
  }
}
