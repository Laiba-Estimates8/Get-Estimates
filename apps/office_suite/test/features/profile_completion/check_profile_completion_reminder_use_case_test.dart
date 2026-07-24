import 'package:flutter_test/flutter_test.dart';
import 'package:office_suite/features/profile_completion/domain/entities/profile_completion_status.dart';
import 'package:office_suite/features/profile_completion/domain/repositories/profile_completion_repository.dart';
import 'package:office_suite/features/profile_completion/domain/usecases/check_profile_completion_reminder_use_case.dart';

void main() {
  final now = DateTime(2026, 7, 24, 10);

  test('does not remind an employee who is not checked in', () async {
    final repository = _FakeRepository(activeShift: null);
    final result = await CheckProfileCompletionReminderUseCase(repository)(
      userId: 'employee-1',
      fallbackRole: 'mag',
      now: now,
    );
    expect(result, isNull);
  });

  test('waits until 15 minutes after check-in', () async {
    final repository = _FakeRepository(
      activeShift: ActiveShiftStatus(checkIn: DateTime(2026, 7, 24, 9, 50)),
    );
    final result = await CheckProfileCompletionReminderUseCase(repository)(
      userId: 'employee-1',
      fallbackRole: 'mag',
      now: now,
    );
    expect(result, isNull);
  });

  test('returns incomplete profile after 15 minutes', () async {
    final repository = _FakeRepository(
      activeShift: ActiveShiftStatus(checkIn: DateTime(2026, 7, 24, 9, 45)),
    );
    final result = await CheckProfileCompletionReminderUseCase(repository)(
      userId: 'employee-1',
      fallbackRole: 'mag',
      now: now,
    );
    expect(result?.missingFields, ['Phone number', 'CNIC']);
  });

  test('does not remind when employee profile is complete', () async {
    final repository = _FakeRepository(
      activeShift: ActiveShiftStatus(checkIn: DateTime(2026, 7, 24, 9)),
      profile: const ProfileCompletionStatus(
        userId: 'employee-1',
        name: 'Employee',
        role: 'mag',
        employeeId: 'EMP-1',
        missingFields: [],
      ),
    );
    final result = await CheckProfileCompletionReminderUseCase(repository)(
      userId: 'employee-1',
      fallbackRole: 'mag',
      now: now,
    );
    expect(result, isNull);
  });
}

class _FakeRepository implements ProfileCompletionRepository {
  _FakeRepository({
    required this.activeShift,
    this.profile = const ProfileCompletionStatus(
      userId: 'employee-1',
      name: 'Employee',
      role: 'mag',
      employeeId: 'EMP-1',
      missingFields: ['Phone number', 'CNIC'],
    ),
  });

  final ActiveShiftStatus? activeShift;
  final ProfileCompletionStatus profile;

  @override
  Future<ActiveShiftStatus?> loadActiveShift(String userId) async =>
      activeShift;

  @override
  Future<ProfileCompletionStatus> loadProfileStatus({
    required String userId,
    required String fallbackRole,
  }) async => profile;
}
