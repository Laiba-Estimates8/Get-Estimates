import 'package:flutter_test/flutter_test.dart';
import 'package:office_suite/features/user_management/domain/user_management_policy.dart';

void main() {
  test('only CTO admin and super admin can manage staff', () {
    for (final role in [
      'CTO',
      'Admin',
      'superadmin',
      'super_admin',
      'Super Admin',
      'super-admin',
    ]) {
      expect(canManageOfficeUsers([role]), isTrue);
      expect(canManageOfficeUsers(['hr', role]), isTrue);
    }
    for (final role in [
      'hr',
      'operationsmanager',
      'support',
      'mag',
      'magmanager',
      'salesmanager',
      'fse',
      'qc',
      'vettingofficer',
      'cx',
      'financeaccounts',
      'technologydevelopment',
      'fabricator',
      'architect',
      'homeowner',
      '',
    ]) {
      expect(canManageOfficeUsers([role]), isFalse, reason: role);
    }
  });
  test('account state and real role assignments are required', () {
    expect(canManageOfficeUserDocument(null), isFalse);
    expect(
      canManageOfficeUserDocument({'email': 'staff@getestimates.pk'}),
      isFalse,
    );
    expect(
      canManageOfficeUserDocument({
        'role': 'hr',
        'roles': ['CTO'],
      }),
      isTrue,
    );
    expect(
      canManageOfficeUserDocument({'role': 'admin', 'isActive': false}),
      isFalse,
    );
    for (final state in [
      'disabled',
      'inactive',
      'suspended',
      'blocked',
      'deleted',
      'pending_deletion',
    ]) {
      expect(
        canManageOfficeUserDocument({'role': 'admin', 'accountStatus': state}),
        isFalse,
      );
    }
  });
}
