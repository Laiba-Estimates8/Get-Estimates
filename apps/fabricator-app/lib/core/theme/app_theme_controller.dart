import 'package:app/core/services/local_storage_service.dart';
import 'package:flutter/material.dart';

class AppThemeController {
  AppThemeController._();

  static final AppThemeController instance = AppThemeController._();

  final ValueNotifier<ThemeMode> themeModeNotifier = ValueNotifier(
    ThemeMode.light,
  );

  Future<void> ensureInitialized() async {
    await LocalStorageService.instance.ensureInitialized();
    themeModeNotifier.value = LocalStorageService.instance.themeMode;
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (themeModeNotifier.value == mode) return;
    themeModeNotifier.value = mode;
    await LocalStorageService.instance.setThemeMode(mode);
  }
}
