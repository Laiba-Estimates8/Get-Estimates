import 'package:app/features/architect_workspace/data/designer_library_repository.dart';
import 'package:app/features/architect_workspace/domain/designer_library.dart';
import 'package:app/features/architect_workspace/presentation/cubit/designer_library_cubit.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:app/features/inspiration_gallery/data/datasources/inspiration_gallery_local_datasource.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:app/features/architect_workspace/data/architect_inquiry.dart';
import 'package:app/features/architect_workspace/presentation/cubit/designer_leads_cubit.dart';

void registerDesignerWorkspaceDependencies(GetIt getIt) {
  getIt.registerFactory<DesignerLeadsCubit>(
    () => DesignerLeadsCubit(
      WatchDesignerInquiries(ArchitectInquiryRepository.instance),
    ),
  );
  getIt.registerLazySingleton<DesignerLibraryRepository>(
    () => FirestoreDesignerLibraryRepository(
      getIt<FirebaseAuth>(),
      getIt<FirebaseFirestore>(),
      getIt<FirebaseStorage>(),
      onPublicationDeleted: (id) =>
          getIt<InspirationGalleryLocalDataSource>().removePublishedDesign(id),
    ),
  );
  getIt.registerFactory<DesignerLibraryCubit>(
    () => DesignerLibraryCubit(
      WatchDesignerLibrary(getIt<DesignerLibraryRepository>()),
    ),
  );
}
