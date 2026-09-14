import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:office_suite/features/employee_password/domain/change_employee_password.dart';
import 'package:office_suite/features/employee_password/domain/employee_password_repository.dart';
import 'package:office_suite/features/employee_password/presentation/employee_password_cubit.dart';
import 'package:office_suite/features/employee_password/presentation/change_employee_password_dialog.dart';

class FakePasswords implements EmployeePasswordRepository {
  int calls = 0;
  String? received;
  Completer<PasswordChangeResult>? pending;
  @override
  Future<PasswordChangeResult> changePassword({
    required String targetUid,
    required String administratorPassword,
    required String newPassword,
  }) async {
    calls++;
    received = newPassword;
    return pending == null
        ? const PasswordChangeResult(sessionsRevoked: true, auditRecorded: true)
        : pending!.future;
  }
}

void main() {
  test('requires eight characters and a non-whitespace special character', () {
    expect(validateEmployeePassword('Abcd123!'), isNull);
    for (final value in [
      'Abc123!',
      'Abcd1234',
      'Abcd123 ',
      'abcd123!',
      'ABCD123!',
      'Abcdefg!',
    ]) {
      expect(validateEmployeePassword(value), isNotNull);
    }
  });
  test('only owner-approved management roles expose password management', () {
    expect(canManageEmployeePasswords('super_admin'), isTrue);
    expect(canManageEmployeePasswords('CTO'), isTrue);
    expect(canManageEmployeePasswords('admin'), isTrue);
    for (final role in ['HR', 'operationsmanager', 'mag', '', 'homeowner']) {
      expect(canManageEmployeePasswords(role), isFalse);
    }
  });
  test(
    'validation rejects mismatch and preserves intentional spaces',
    () async {
      final repository = FakePasswords();
      final change = ChangeEmployeePassword(repository);
      expect(
        () => change(
          targetUid: 'staff',
          administratorPassword: 'old',
          newPassword: 'ValidPassword123!',
          confirmation: 'different',
        ),
        throwsA(isA<PasswordChangeFailure>()),
      );
      expect(repository.calls, 0);
      await change(
        targetUid: 'staff',
        administratorPassword: 'old',
        newPassword: '  ValidPassword123!  ',
        confirmation: '  ValidPassword123!  ',
      );
      expect(repository.received, '  ValidPassword123!  ');
    },
  );
  test('duplicate submit is ignored while a change is pending', () async {
    final repository = FakePasswords()
      ..pending = Completer<PasswordChangeResult>();
    final cubit = EmployeePasswordCubit(ChangeEmployeePassword(repository));
    final first = cubit.submit(
      targetUid: 'staff',
      administratorPassword: 'old',
      newPassword: 'ValidPassword123!',
      confirmation: 'ValidPassword123!',
    );
    await cubit.submit(
      targetUid: 'staff',
      administratorPassword: 'old',
      newPassword: 'ValidPassword123!',
      confirmation: 'ValidPassword123!',
    );
    expect(repository.calls, 1);
    expect(cubit.state.busy, isTrue);
    repository.pending!.complete(
      const PasswordChangeResult(sessionsRevoked: false, auditRecorded: true),
    );
    await first;
    expect(cubit.state.result!.sessionsRevoked, isFalse);
    await cubit.close();
  });
  testWidgets(
    'dialog names target and blocks invalid credentials before repository access',
    (tester) async {
      final repository = FakePasswords();
      final cubit = EmployeePasswordCubit(ChangeEmployeePassword(repository));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BlocProvider.value(
              value: cubit,
              child: const ChangeEmployeePasswordDialog(
                targetUid: 'staff',
                employeeName: 'Example Employee',
                employeeId: 'HR202600123',
              ),
            ),
          ),
        ),
      );
      expect(find.text('User ID: HR202600123'), findsOneWidget);
      expect(find.text('Show'), findsNWidgets(3));
      var fields = tester
          .widgetList<TextField>(find.byType(TextField))
          .toList();
      expect(fields.every((field) => field.obscureText), isTrue);
      await tester.tap(find.byTooltip('Show administrator password'));
      await tester.pump();
      fields = tester.widgetList<TextField>(find.byType(TextField)).toList();
      expect(fields.map((field) => field.obscureText).toList(), [
        false,
        true,
        true,
      ]);
      await tester.tap(find.byTooltip('Show password'));
      await tester.pump();
      await tester.ensureVisible(find.byTooltip('Show password confirmation'));
      await tester.tap(find.byTooltip('Show password confirmation'));
      await tester.pump();
      fields = tester.widgetList<TextField>(find.byType(TextField)).toList();
      expect(fields.every((field) => !field.obscureText), isTrue);
      await tester.tap(find.byTooltip('Hide password'));
      await tester.pump();
      expect(
        tester
            .widgetList<TextField>(find.byType(TextField))
            .toList()[1]
            .obscureText,
        isTrue,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Change password'));
      await tester.pump();
      expect(find.text('Enter your current password.'), findsOneWidget);
      expect(repository.calls, 0);
      await tester.pumpWidget(const SizedBox());
      await cubit.close();
    },
  );
}
