import 'package:app/core/storage/local_storage_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get_it/get_it.dart';

void registerCoreDependencies(GetIt getIt) {
  if (!getIt.isRegistered<LocalStorageService>()) {
    getIt.registerLazySingleton<LocalStorageService>(
      () => LocalStorageService.instance,
    );
  }
  if (!getIt.isRegistered<FirebaseAuth>()) {
    getIt.registerLazySingleton<FirebaseAuth>(() => FirebaseAuth.instance);
  }
  if (!getIt.isRegistered<FirebaseFirestore>()) {
    getIt.registerLazySingleton<FirebaseFirestore>(
      () => FirebaseFirestore.instance,
    );
  }
}

