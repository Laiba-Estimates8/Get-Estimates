import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../domain/employee_password_repository.dart';

/// Online-only: credentials are never persisted, cached, queued, or logged.
class FirebaseEmployeePasswordRepository implements EmployeePasswordRepository {
  FirebaseEmployeePasswordRepository({
    FirebaseAuth? auth,
    FirebaseFunctions? functions,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _functions =
           functions ?? FirebaseFunctions.instanceFor(region: 'us-central1');
  final FirebaseAuth _auth;
  final FirebaseFunctions _functions;

  @override
  Future<PasswordChangeResult> changePassword({
    required String targetUid,
    required String administratorPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) {
      throw const PasswordChangeFailure('Sign in again to continue.');
    }
    if (!user.providerData.any(
      (provider) => provider.providerId == 'password',
    )) {
      throw const PasswordChangeFailure(
        'Use an administrator account with an email/password login.',
      );
    }
    try {
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(
          email: user.email!,
          password: administratorPassword,
        ),
      );
      await user.getIdToken(true);
      final response = await _functions
          .httpsCallable('changeOfficeEmployeePassword')
          .call<Object?>({'targetUid': targetUid, 'newPassword': newPassword});
      final data = response.data;
      if (data is! Map || data['status'] != 'changed') {
        throw const PasswordChangeFailure(
          'The server did not confirm the change. Check with your administrator before retrying.',
        );
      }
      return PasswordChangeResult(
        sessionsRevoked: data['sessionsRevoked'] == true,
        auditRecorded: data['auditRecorded'] == true,
      );
    } on FirebaseAuthException catch (error) {
      throw PasswordChangeFailure(switch (error.code) {
        'wrong-password' || 'invalid-credential' =>
          'Your current administrator password is incorrect.',
        'too-many-requests' =>
          'Too many attempts. Wait a few minutes before trying again.',
        'network-request-failed' =>
          'An internet connection is required. Reconnect and try again.',
        _ => 'Your sign-in could not be verified. Sign in again and retry.',
      });
    } on FirebaseFunctionsException catch (error) {
      throw PasswordChangeFailure(switch (error.code) {
        'permission-denied' =>
          'Only active Super Admin, CTO, and Admin accounts can change passwords for active Office Suite staff.',
        'unauthenticated' =>
          'Your verification expired. Enter your current password and try again.',
        'failed-precondition' =>
          'The employee needs an active email/password account.',
        'not-found' || 'unimplemented' =>
          'Password changes are not available on the server yet. Contact your administrator.',
        'invalid-argument' =>
          'Use 8–128 characters with uppercase, lowercase, a number, and a special character.',
        // A lost response does not establish that the mutation failed.
        _ =>
          'The change could not be confirmed. Check with your administrator before retrying.',
      });
    }
  }
}
