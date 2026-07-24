import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:office_suite/features/profile_completion/domain/entities/profile_completion_status.dart';
import 'package:office_suite/features/profile_completion/domain/usecases/check_profile_completion_reminder_use_case.dart';

sealed class ProfileCompletionReminderState {
  const ProfileCompletionReminderState();
}

class ProfileCompletionReminderIdle extends ProfileCompletionReminderState {
  const ProfileCompletionReminderIdle();
}

class ProfileCompletionReminderDue extends ProfileCompletionReminderState {
  const ProfileCompletionReminderDue(this.status);

  final ProfileCompletionStatus status;
}

class ProfileCompletionReminderCubit
    extends Cubit<ProfileCompletionReminderState> {
  ProfileCompletionReminderCubit({
    required CheckProfileCompletionReminderUseCase useCase,
    required String userId,
    required String role,
    this.interval = const Duration(minutes: 15),
  }) : _useCase = useCase,
       _userId = userId,
       _role = role,
       super(const ProfileCompletionReminderIdle());

  final CheckProfileCompletionReminderUseCase _useCase;
  final String _userId;
  final String _role;
  final Duration interval;
  Timer? _timer;
  bool _checking = false;

  Future<void> start() async {
    await _check();
    _timer ??= Timer.periodic(interval, (_) => _check());
  }

  void acknowledge() {
    emit(const ProfileCompletionReminderIdle());
  }

  Future<void> _check() async {
    if (_checking || isClosed) return;
    _checking = true;
    try {
      final status = await _useCase(userId: _userId, fallbackRole: _role);
      if (!isClosed && status != null) {
        emit(ProfileCompletionReminderDue(status));
      }
    } catch (_) {
      // Reminder failures must never interrupt attendance or dashboard use.
    } finally {
      _checking = false;
    }
  }

  @override
  Future<void> close() async {
    _timer?.cancel();
    await super.close();
  }
}
