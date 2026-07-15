import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:get_estimates_stories/get_estimates_stories.dart';
import 'package:get_it/get_it.dart';

void registerStoryDependencies(GetIt getIt) {
  if (!getIt.isRegistered<StoriesRepository>()) {
    getIt.registerLazySingleton<StoriesRepository>(
      () => FirebaseStoriesRepository(
        auth: getIt<FirebaseAuth>(),
        firestore: getIt<FirebaseFirestore>(),
        storage: getIt<FirebaseStorage>(),
      ),
    );
  }
}
