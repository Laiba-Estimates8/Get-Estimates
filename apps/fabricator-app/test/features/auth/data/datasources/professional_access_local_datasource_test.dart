import 'package:app/features/auth/data/datasources/professional_access_local_datasource.dart';
import 'package:app/features/auth/data/models/professional_access_model.dart';
import 'package:app/features/auth/domain/entities/professional_access.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'designer.professionalAccess.v1': 'unsafe legacy cache',
    });
  });

  test('isolates access snapshots by UID and role', () async {
    final source = ProfessionalAccessLocalDataSource();
    await source.save(
      role: ProfessionalRole.designer,
      model: _model(uid: 'account-a', name: 'Account A'),
    );
    await source.save(
      role: ProfessionalRole.designer,
      model: _model(uid: 'account-b', name: 'Account B'),
    );

    final accountA = await source.load(
      uid: 'account-a',
      role: ProfessionalRole.designer,
    );
    final accountB = await source.load(
      uid: 'account-b',
      role: ProfessionalRole.designer,
    );
    final wrongRole = await source.load(
      uid: 'account-a',
      role: ProfessionalRole.fabricator,
    );

    expect(accountA?.fullName, 'Account A');
    expect(accountB?.fullName, 'Account B');
    expect(accountA?.source, ProfessionalAccessSource.cache);
    expect(wrongRole, isNull);
  });

  test('discards the unsafe legacy unscoped cache', () async {
    final source = ProfessionalAccessLocalDataSource();

    await source.clearLegacy();

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.containsKey('designer.professionalAccess.v1'), isFalse);
  });
}

ProfessionalAccessModel _model({required String uid, required String name}) {
  return ProfessionalAccessModel(
    uid: uid,
    isAuthenticated: true,
    hasDesignerRole: true,
    fullName: name,
    city: 'Lahore',
    verificationStatus: ProfessionalVerificationStatus.approved,
    availableRoles: const {ProfessionalRole.designer},
    primaryRole: ProfessionalRole.designer,
  );
}
