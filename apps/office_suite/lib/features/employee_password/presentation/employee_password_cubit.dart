import 'package:flutter_bloc/flutter_bloc.dart';
import '../domain/change_employee_password.dart';
import '../domain/employee_password_repository.dart';

class EmployeePasswordState {
  const EmployeePasswordState({this.busy = false, this.error, this.result});
  final bool busy;
  final String? error;
  final PasswordChangeResult? result;
}

class EmployeePasswordCubit extends Cubit<EmployeePasswordState> {
  EmployeePasswordCubit(this._change) : super(const EmployeePasswordState());
  final ChangeEmployeePassword _change;

  Future<void> submit({
    required String targetUid,
    required String administratorPassword,
    required String newPassword,
    required String confirmation,
  }) async {
    if (state.busy || state.result != null) return;
    emit(const EmployeePasswordState(busy: true));
    try {
      final result = await _change(
        targetUid: targetUid,
        administratorPassword: administratorPassword,
        newPassword: newPassword,
        confirmation: confirmation,
      );
      if (!isClosed) emit(EmployeePasswordState(result: result));
    } on PasswordChangeFailure catch (failure) {
      if (!isClosed) emit(EmployeePasswordState(error: failure.message));
    } catch (_) {
      if (!isClosed) {
        emit(
          const EmployeePasswordState(
            error:
                'The change could not be confirmed. Check with your administrator before retrying.',
          ),
        );
      }
    }
  }
}
