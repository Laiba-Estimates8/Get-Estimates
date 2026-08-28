import 'package:firebase_auth/firebase_auth.dart';

import 'domain/entities/fabricator_verification_record.dart';
import 'data/datasources/fabricator_verification_remote_data_source.dart';
import 'data/repositories/firestore_fabricator_verification_repository.dart';
import 'domain/entities/reviewer_context.dart';
import 'domain/usecases/approve_fabricator_usecase.dart';
import 'domain/usecases/delete_fabricator_usecase.dart';
import 'domain/usecases/get_fabricator_verification_detail_usecase.dart';
import 'domain/usecases/reject_fabricator_usecase.dart';
import 'domain/usecases/watch_fabricator_verifications_usecase.dart';
import 'presentation/cubit/fabricator_verification_detail_cubit.dart';
import 'presentation/cubit/fabricator_verification_list_cubit.dart';

class FabricatorVerificationFeature {
  FabricatorVerificationFeature._();

  static final _remoteDataSource = FabricatorVerificationRemoteDataSource();
  static final _repository = FirestoreFabricatorVerificationRepository(
    _remoteDataSource,
  );
  static final _watchUseCase = WatchFabricatorVerificationsUseCase(_repository);
  static final _getDetailUseCase = GetFabricatorVerificationDetailUseCase(
    _repository,
  );
  static final _approveUseCase = ApproveFabricatorUseCase(_repository);
  static final _rejectUseCase = RejectFabricatorUseCase(_repository);
  static final _deleteUseCase = DeleteFabricatorUseCase(_repository);

  static FabricatorVerificationListCubit createListCubit() {
    return FabricatorVerificationListCubit(
      watchUseCase: _watchUseCase,
      approveUseCase: _approveUseCase,
      rejectUseCase: _rejectUseCase,
      deleteUseCase: _deleteUseCase,
    )..subscribe();
  }

  static FabricatorVerificationDetailCubit createDetailCubit() {
    return FabricatorVerificationDetailCubit(
      getDetailUseCase: _getDetailUseCase,
      approveUseCase: _approveUseCase,
      rejectUseCase: _rejectUseCase,
    );
  }

  static Stream<List<FabricatorVerificationRecord>> watchRecords() {
    return _watchUseCase();
  }

  static ReviewerContext currentReviewerContext({String role = 'office'}) {
    final user = FirebaseAuth.instance.currentUser;
    final name = (user?.displayName?.trim().isNotEmpty ?? false)
        ? user!.displayName!.trim()
        : (user?.email?.trim().isNotEmpty ?? false)
        ? user!.email!.trim()
        : 'Office Reviewer';
    return ReviewerContext(
      uid: user?.uid ?? '',
      name: name,
      role: role.trim().toLowerCase(),
    );
  }
}
