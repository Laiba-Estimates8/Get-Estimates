import 'package:office_suite/features/profile_completion/domain/entities/profile_completion_status.dart';

class ActiveShiftStatus {
  const ActiveShiftStatus({required this.checkIn});

  final DateTime checkIn;
}

abstract class ProfileCompletionRepository {
  Future<ActiveShiftStatus?> loadActiveShift(String userId);

  Future<ProfileCompletionStatus> loadProfileStatus({
    required String userId,
    required String fallbackRole,
  });
}
