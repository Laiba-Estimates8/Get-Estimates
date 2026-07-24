import 'package:office_suite/features/profile_completion/domain/entities/profile_completion_status.dart';
import 'package:office_suite/features/profile_completion/domain/repositories/profile_completion_repository.dart';

class CheckProfileCompletionReminderUseCase {
  const CheckProfileCompletionReminderUseCase(this._repository);

  final ProfileCompletionRepository _repository;

  Future<ProfileCompletionStatus?> call({
    required String userId,
    required String fallbackRole,
    DateTime? now,
  }) async {
    final shift = await _repository.loadActiveShift(userId);
    if (shift == null) return null;

    final currentTime = now ?? DateTime.now();
    if (currentTime.difference(shift.checkIn) < const Duration(minutes: 15)) {
      return null;
    }

    final status = await _repository.loadProfileStatus(
      userId: userId,
      fallbackRole: fallbackRole,
    );
    return status.isComplete ? null : status;
  }
}
