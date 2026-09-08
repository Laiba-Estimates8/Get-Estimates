import 'data/firebase_employee_password_repository.dart';
import 'domain/change_employee_password.dart';
import 'presentation/employee_password_cubit.dart';

EmployeePasswordCubit createEmployeePasswordCubit() => EmployeePasswordCubit(
  ChangeEmployeePassword(FirebaseEmployeePasswordRepository()),
);
