import 'package:app/core/storage/local_storage_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'migrates an existing completed installation as account history',
    () async {
      SharedPreferences.setMockInitialValues({
        'hasSeenOnboarding': true,
        'selectedAuthRole': 'architect',
      });

      final storage = LocalStorageService.instance;
      await storage.ensureInitialized();

      expect(storage.hasAuthenticatedAccount, isTrue);
    },
  );
}
