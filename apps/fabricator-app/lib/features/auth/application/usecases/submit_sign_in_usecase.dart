import 'package:app/core/errors/failures.dart';
import 'package:app/core/result/result.dart';
import 'package:app/features/auth/application/models/auth_navigation_result.dart';
import 'package:app/features/auth/domain/usecases/resolve_post_auth_route_usecase.dart';
import 'package:app/features/auth/domain/usecases/set_auth_logged_in_usecase.dart';
import 'package:app/features/auth/domain/usecases/sign_in_with_phone_password_usecase.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SubmitSignInUseCase {
  SubmitSignInUseCase(
    this._signInWithPhonePassword,
    this._setAuthLoggedIn,
    this._resolvePostAuthRoute,
  );

  final SignInWithPhonePasswordUseCase _signInWithPhonePassword;
  final SetAuthLoggedInUseCase _setAuthLoggedIn;
  final ResolvePostAuthRouteUseCase _resolvePostAuthRoute;

  Future<Result<AuthNavigationResult>> call({
    required String tenDigitLocalPhone,
    required String password,
  }) async {
    try {
      await _signInWithPhonePassword(
        tenDigitLocalPhone: tenDigitLocalPhone,
        password: password,
      );
      await _setAuthLoggedIn(true);
      final route = await _resolvePostAuthRoute();
      return Success(AuthNavigationResult(routeName: route));
    } on FirebaseAuthException catch (error) {
      return ResultFailure<AuthNavigationResult>(
        AuthFailure(_friendlyAuthError(error)),
      );
    } catch (_) {
      return const ResultFailure<AuthNavigationResult>(
        AuthFailure('Could not sign in right now. Please try again.'),
      );
    }
  }

  String _friendlyAuthError(FirebaseAuthException error) {
    switch (error.code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'invalid-email':
      case 'user-not-found':
        return 'Incorrect phone number or password.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again shortly.';
      case 'network-request-failed':
        return 'Network error. Please check your connection and retry.';
      default:
        return error.message?.trim().isNotEmpty == true
            ? error.message!.trim()
            : 'Could not sign in right now. Please try again.';
    }
  }
}
